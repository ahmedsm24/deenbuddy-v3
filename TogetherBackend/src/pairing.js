// TogetherBackend/src/pairing.js
import { ApiError, body, decode, digest, json, randomToken, revision } from "./http.js";

export const categories = new Map([["habits", 1], ["challenges", 2], ["encouragement", 4]]);
export const categoryName = new Map([...categories].map(([name, bit]) => [bit, name]));
const inviteLifetime = 10 * 60;
const verifyLifetime = 24 * 60 * 60;

async function validatePublicKey(value) {
  const key = decode(value, 65);
  if (key[0] !== 4) throw new ApiError(400, "invalid_public_key");
  try {
    await crypto.subtle.importKey("raw", key, { name: "ECDH", namedCurve: "P-256" }, false, []);
  } catch {
    throw new ApiError(400, "invalid_public_key");
  }
}

async function fingerprint(pair) {
  if (!pair.peer_key) return null;
  return digest(JSON.stringify([
    "deenbuddy-peer-v1", pair.id, pair.owner_id, pair.peer_id, pair.owner_key, pair.peer_key
  ]));
}

function names(mask) {
  return [...categories].filter(([, bit]) => (mask & bit) !== 0).map(([name]) => name);
}

async function describe(pair, actor) {
  const owner = pair.owner_id === actor.id;
  return {
    id: pair.id,
    state: pair.state,
    revision: pair.revision,
    ownerId: pair.owner_id,
    peerId: pair.peer_id,
    ownerKey: pair.owner_key,
    peerKey: pair.peer_key,
    fingerprint: await fingerprint(pair),
    verified: Boolean(owner ? pair.owner_verified : pair.peer_verified),
    myConsent: names(owner ? pair.owner_consent : pair.peer_consent),
    effectiveConsent: names(pair.owner_consent & pair.peer_consent),
    expiresAt: pair.state === "invited" || pair.state === "verifying" ? pair.expires_at : null
  };
}

async function deleteExpiredPairs(db, now) {
  await db.prepare("DELETE FROM pairs WHERE state IN ('invited','verifying') AND expires_at <= ?").bind(now).run();
}

export async function currentPair(db, actor, now) {
  const row = await db.prepare(`
    SELECT p.* FROM pair_memberships m JOIN pairs p ON p.id = m.pair_id
    WHERE m.account_id = ? AND m.account_id IN (p.owner_id, p.peer_id) AND (p.state = 'active' OR p.expires_at > ?)
  `).bind(actor.id, now).first();
  return json({ pair: row ? await describe(row, actor) : null });
}

export async function findPair(db, actor, id, now) {
  const pair = await db.prepare(`
    SELECT * FROM pairs WHERE id = ? AND ? IN (owner_id, peer_id)
      AND (state IN ('active','revoked') OR expires_at > ?)
  `).bind(id, actor.id, now).first();
  if (!pair) throw new ApiError(404, "pair_not_found");
  return pair;
}

export async function pairStatus(db, actor, id, now) {
  return json({ pair: await describe(await findPair(db, actor, id, now), actor) });
}

export async function invite(request, db, actor, now) {
  const { publicKey } = await body(request, ["publicKey"]);
  await validatePublicKey(publicKey);
  await deleteExpiredPairs(db, now);
  const token = randomToken();
  const pair = await db.prepare(`
    INSERT INTO pairs (id, owner_id, owner_key, state, invite_digest, expires_at)
    SELECT ?, ?, ?, 'invited', ?, ?
    WHERE NOT EXISTS (SELECT 1 FROM pair_memberships WHERE account_id = ?)
    RETURNING *
  `).bind(crypto.randomUUID(), actor.id, publicKey, await digest(token), now + inviteLifetime, actor.id).first();
  if (!pair) throw new ApiError(409, "already_paired");
  return json({ invitation: token, pair: await describe(pair, actor) }, 201);
}

export async function accept(request, db, actor, now) {
  const { invitation, publicKey } = await body(request, ["invitation", "publicKey"]);
  decode(invitation, 32);
  await validatePublicKey(publicKey);
  await deleteExpiredPairs(db, now);
  const pair = await db.prepare(`
    UPDATE pairs SET peer_id = ?, peer_key = ?, state = 'verifying',
      invite_digest = NULL, revision = revision + 1, expires_at = ?
    WHERE invite_digest = ? AND state = 'invited' AND expires_at > ?
      AND owner_id <> ? AND owner_key <> ?
      AND NOT EXISTS (SELECT 1 FROM pair_memberships WHERE account_id = ?)
    RETURNING *
  `).bind(actor.id, publicKey, now + verifyLifetime, await digest(invitation), now, actor.id, publicKey, actor.id).first();
  if (!pair) throw new ApiError(409, "invitation_unavailable");
  return json({ pair: await describe(pair, actor) });
}

export async function decline(request, db, actor, now) {
  const { invitation } = await body(request, ["invitation"]);
  decode(invitation, 32);
  // The authenticated recipient must possess the single-use capability.
  // A decline and a concurrent accept cannot both win.
  const result = await db.prepare(`
    DELETE FROM pairs
    WHERE invite_digest = ? AND state = 'invited' AND expires_at > ? AND owner_id <> ?
  `).bind(await digest(invitation), now, actor.id).run();
  if (!result.meta.changes) throw new ApiError(409, "invitation_unavailable");
  return json({ state: "declined" });
}

export async function verifyPeer(request, db, actor, id, now) {
  const input = await body(request, ["fingerprint", "revision"]);
  decode(input.fingerprint, 32);
  const expected = revision(input.revision);
  const pair = await findPair(db, actor, id, now);
  if (pair.state !== "verifying" || pair.revision !== expected || await fingerprint(pair) !== input.fingerprint) {
    throw new ApiError(409, "verification_conflict");
  }
  const owner = pair.owner_id === actor.id;
  // These identifiers come from the authenticated role, never from the request body.
  const mine = owner ? "owner_verified" : "peer_verified";
  const theirs = owner ? "peer_verified" : "owner_verified";
  if (pair[mine]) return json({ pair: await describe(pair, actor) });
  const next = await db.prepare(`
    UPDATE pairs SET ${mine} = 1, state = CASE WHEN ${theirs} = 1 THEN 'active' ELSE state END,
      revision = revision + 1
    WHERE id = ? AND revision = ? AND state = 'verifying' AND expires_at > ?
      AND ? IN (owner_id, peer_id)
    RETURNING *
  `).bind(id, expected, now, actor.id).first();
  if (!next) throw new ApiError(409, "verification_conflict");
  return json({ pair: await describe(next, actor) });
}

export async function consent(request, db, actor, id, now) {
  const input = await body(request, ["categories", "revision"]);
  const expected = revision(input.revision);
  if (!Array.isArray(input.categories) || input.categories.length > categories.size
      || new Set(input.categories).size !== input.categories.length
      || !input.categories.every(name => categories.has(name))) {
    throw new ApiError(400, "invalid_consent");
  }
  const mask = input.categories.reduce((value, name) => value | categories.get(name), 0);
  const pair = await findPair(db, actor, id, now);
  if (pair.state !== "active" || pair.revision !== expected) throw new ApiError(409, "consent_conflict");
  const column = pair.owner_id === actor.id ? "owner_consent" : "peer_consent";
  if (pair[column] === mask) return json({ pair: await describe(pair, actor) });
  const next = await db.prepare(`
    UPDATE pairs SET ${column} = ?, revision = revision + 1
    WHERE id = ? AND revision = ? AND state = 'active' AND ? IN (owner_id, peer_id)
    RETURNING *
  `).bind(mask, id, expected, actor.id).first();
  if (!next) throw new ApiError(409, "consent_conflict");
  return json({ pair: await describe(next, actor) });
}

export async function eraseShared(request, db, actor, id, now) {
  const input = await body(request, ["revision"]);
  const expected = revision(input.revision);
  await findPair(db, actor, id, now);
  const eligible = "id = ? AND revision = ? AND state = 'active' AND ? IN (owner_id, peer_id)";
  const [, result] = await db.batch([
    db.prepare(`
      DELETE FROM shared_events WHERE pair_id = ? AND author_id = ?
        AND EXISTS (SELECT 1 FROM pairs WHERE ${eligible})
    `).bind(id, actor.id, id, expected, actor.id),
    db.prepare(`UPDATE pairs SET revision = revision + 1 WHERE ${eligible} RETURNING *`)
      .bind(id, expected, actor.id)
  ]);
  if (!result.results.length) throw new ApiError(409, "erase_conflict");
  return json({ pair: await describe(result.results[0], actor) });
}

export async function revoke(db, actor, id, now) {
  const pair = await findPair(db, actor, id, now);
  if (pair.state !== "revoked") {
    await db.prepare(`
      UPDATE pairs SET state = 'revoked', revoked_at = ?, invite_digest = NULL,
        owner_key = NULL, peer_key = NULL, owner_verified = 0, peer_verified = 0,
        owner_consent = 0, peer_consent = 0, revision = revision + 1
      WHERE id = ? AND state <> 'revoked' AND ? IN (owner_id, peer_id)
    `).bind(now, id, actor.id).run();
  }
  return json({ state: "revoked" });
}

export async function maintain(db, now) {
  const eventCutoff = now - 30 * 24 * 60 * 60;
  await deleteExpiredPairs(db, now);
  await db.batch([
    db.prepare("DELETE FROM auth_challenges WHERE expires_at <= ?").bind(now),
    db.prepare("DELETE FROM sessions WHERE expires_at <= ?").bind(now),
    db.prepare("DELETE FROM rate_limits WHERE bucket < ?").bind(Math.floor(now / 60) - 120),
    db.prepare("DELETE FROM pairs WHERE state = 'revoked' AND revoked_at <= ?").bind(now - 7 * 24 * 60 * 60),
    db.prepare(`
      UPDATE pairs SET revision = revision + 1 WHERE id IN
        (SELECT DISTINCT pair_id FROM shared_events WHERE anchor = 0 AND created_at <= ?)
    `).bind(eventCutoff),
    db.prepare("DELETE FROM shared_events WHERE anchor = 0 AND created_at <= ?").bind(eventCutoff)
  ]);
}
