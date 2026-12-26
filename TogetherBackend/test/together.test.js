// TogetherBackend/test/together.test.js
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import { after, before, test } from "node:test";
import { Miniflare } from "miniflare";
import { digest, encode, randomToken } from "../src/http.js";
import { maintain } from "../src/pairing.js";

const audience = "org.example.deenbuddy.test";
const testSecret = "synthetic-test-value";
const deviceEnrollment = "ab".repeat(32);
const issuer = "https://appleid.apple.com";
const grantCodes = new Map();
let mf, db, appleKey;
let exchanges = 0;

const now = () => Math.floor(Date.now() / 1000);

async function appleToken(claims, { alg = "RS256", kid = "test-key" } = {}) {
  const toSegment = value => encode(new TextEncoder().encode(JSON.stringify(value)));
  const message = toSegment({ alg, kid }) + "." + toSegment({
    sub: "synthetic.subject.1", iss: issuer, aud: audience, iat: now(), exp: now() + 300, ...claims
  });
  const bytes = await crypto.subtle.sign("RSASSA-PKCS1-v1_5", appleKey.privateKey, new TextEncoder().encode(message));
  return message + "." + encode(new Uint8Array(bytes));
}

async function migrate(database) {
  const source = await readFile(new URL("../migrations/0001_together.sql", import.meta.url), "utf8");
  await database.batch(source.trim().split(/;\n\n/).map(sql => database.prepare(sql)));
}

before(async () => {
  appleKey = await crypto.subtle.generateKey({
    name: "RSASSA-PKCS1-v1_5", modulusLength: 2048, publicExponent: Uint8Array.of(1, 0, 1), hash: "SHA-256"
  }, true, ["sign", "verify"]);
  const jwk = await crypto.subtle.exportKey("jwk", appleKey.publicKey);
  mf = new Miniflare({
    modules: true,
    modulesRules: [{ type: "ESModule", include: ["**/*.js"] }],
    scriptPath: "src/worker.js",
    compatibilityDate: "2026-07-30",
    d1Databases: { DB: "test-together" },
    bindings: {
      TOGETHER_ENABLED: "true", APPLE_CLIENT_ID: audience, APPLE_CLIENT_SECRET: testSecret,
      AUTH_RATE_KEY: "synthetic-local-key-only", DEVICE_ENROLLMENT_KEY: deviceEnrollment
    },
    async outboundService(request) {
      const url = new URL(request.url);
      if (url.origin !== issuer) return Response.json({}, { status: 403 });
      if (url.pathname === "/auth/keys") {
        return Response.json({ keys: [{ ...jwk, kid: "test-key", use: "sig", alg: "RS256" }] });
      }
      if (url.pathname === "/auth/token") {
        exchanges++;
        const input = new URLSearchParams(await request.text());
        assert.equal(input.get("client_id"), audience);
        assert.equal(input.get("client_secret"), testSecret);
        assert.equal(input.get("grant_type"), "authorization_code");
        const token = grantCodes.get(input.get("code"));
        grantCodes.delete(input.get("code"));
        if (token) return Response.json({ id_token: token });
      }
      return Response.json({}, { status: 400 });
    }
  });
  db = await mf.getD1Database("DB");
  await migrate(db);
});

after(async () => { await mf?.dispose(); });

async function call(method, path, actor, input, ip = "203.0.113.22") {
  const headers = { "cf-connecting-ip": ip };
  if (actor) headers.authorization = "Bearer " + actor.token;
  if (input !== undefined) headers["content-type"] = "application/json";
  const response = await mf.dispatchFetch("http://localhost" + path, {
    method, headers, ...(input === undefined ? {} : { body: JSON.stringify(input) })
  });
  assert.equal(response.headers.get("cache-control"), "no-store");
  const value = await response.json();
  return { status: response.status, ...value };
}

async function account(expires = now() + 600) {
  const id = crypto.randomUUID();
  const token = randomToken();
  await db.batch([
    db.prepare("INSERT INTO accounts VALUES (?, ?)").bind(id, "test." + id),
    db.prepare("INSERT INTO sessions VALUES (?, ?, ?)").bind(await digest(token), id, expires)
  ]);
  return { id, token };
}

async function publicKey() {
  const pair = await crypto.subtle.generateKey({ name: "ECDH", namedCurve: "P-256" }, true, ["deriveBits"]);
  return encode(new Uint8Array(await crypto.subtle.exportKey("raw", pair.publicKey)));
}

async function invitation(owner) {
  const result = await call("POST", "/v1/invites", owner, { publicKey: await publicKey() });
  assert.equal(result.status, 201, JSON.stringify(result));
  return result;
}

function pairPath(id, action = "") {
  return "/v1/pairs/" + id + (action ? "/" + action : "");
}

async function activePair() {
  const owner = await account();
  const peer = await account();
  const created = await invitation(owner);
  const accepted = await call("POST", "/v1/invites/accept", peer, { invitation: created.invitation, publicKey: await publicKey() });
  assert.equal(accepted.status, 200);
  const id = accepted.pair.id;
  let result = await call("POST", pairPath(id, "verify"), owner, {
    fingerprint: accepted.pair.fingerprint, revision: accepted.pair.revision
  });
  assert.equal(result.pair.state, "verifying");
  result = await call("POST", pairPath(id, "verify"), peer, {
    fingerprint: result.pair.fingerprint, revision: result.pair.revision
  });
  assert.equal(result.pair.state, "active");
  assert.deepEqual(result.pair.effectiveConsent, []);
  return { owner, peer, id, revision: result.pair.revision };
}

async function share(pair, categories = ["habits"]) {
  const first = await call("PUT", pairPath(pair.id, "consent"), pair.owner, { categories, revision: pair.revision });
  assert.deepEqual(first.pair.effectiveConsent, []);
  const second = await call("PUT", pairPath(pair.id, "consent"), pair.peer, { categories, revision: first.pair.revision });
  assert.deepEqual(second.pair.effectiveConsent, categories);
  return { ...pair, revision: second.pair.revision };
}

async function sealedPayload() {
  const key = await crypto.subtle.generateKey({ name: "AES-GCM", length: 256 }, false, ["encrypt"]);
  const iv = crypto.getRandomValues(new Uint8Array(12));
  const encrypted = new Uint8Array(await crypto.subtle.encrypt({ name: "AES-GCM", iv }, key, Uint8Array.of(1, 2, 3)));
  return encode(Uint8Array.of(...iv, ...encrypted));
}

async function event(pair, category = "habits") {
  return { eventId: crypto.randomUUID(), category, revision: pair.revision, sealed: await sealedPayload(), anchor: false };
}

test("Apple signature, audience, code exchange, one-use nonce, and sign-out are enforced", async () => {
  const challenge = await call("POST", "/v1/auth/challenge");
  assert.equal(challenge.status, 201);
  const authorizationCode = "synthetic-authorization-code";
  const args = { nonce: challenge.nonce, authorizationCode };
  const invalid = [
    await appleToken({ nonce: challenge.nonce, aud: "org.example.other" }),
    await appleToken({ nonce: randomToken() }),
    await appleToken({ nonce: challenge.nonce, exp: now() - 1 }),
    await appleToken({ nonce: challenge.nonce }, { alg: "none" }),
    await appleToken({ nonce: challenge.nonce }, { kid: "untrusted-key" })
  ];
  const signed = await appleToken({ nonce: challenge.nonce });
  const segments = signed.split(".");
  segments[2] = (segments[2][0] === "A" ? "B" : "A") + segments[2].slice(1);
  invalid.push(segments.join("."));
  for (const identityToken of invalid) {
    assert.equal((await call("POST", "/v1/auth/apple", null, { ...args, identityToken })).status, 401);
  }
  assert.equal(exchanges, 0);

  grantCodes.set(authorizationCode, await appleToken({ nonce: challenge.nonce }));
  const attempts = await Promise.all(Array.from({ length: 2 }, () =>
    call("POST", "/v1/auth/apple", null, { ...args, identityToken: signed })));
  assert.deepEqual(attempts.map(result => result.status).sort(), [201, 401]);
  assert.equal(exchanges, 1);
  const session = attempts.find(result => result.status === 201);
  const stored = await db.prepare("SELECT token_digest FROM sessions WHERE account_id = ?").bind(session.accountId).first();
  assert.equal(stored.token_digest, await digest(session.token));
  const identity = await db.prepare("SELECT apple_subject_digest FROM accounts WHERE id = ?").bind(session.accountId).first();
  assert.equal(identity.apple_subject_digest, await digest(JSON.stringify([issuer, audience, "synthetic.subject.1"])));
  assert.equal((await call("GET", "/v1/pair", session)).status, 200);
  assert.equal((await call("DELETE", "/v1/session", session)).status, 200);
  assert.equal((await call("GET", "/v1/pair", session)).status, 401);
});

test("expired sessions and unauthenticated requests fail closed", async () => {
  const expired = await account(now() - 1);
  assert.equal((await call("GET", "/v1/pair")).status, 401);
  assert.equal((await call("GET", "/v1/pair", expired)).status, 401);
});

test("invitations cannot pair the owner, a third user, or an already paired account", async () => {
  const owner = await account();
  const contender = await account();
  const other = await account();
  const invited = await invitation(owner);
  const info = await call("GET", pairPath(invited.pair.id), contender);
  assert.equal(info.status, 404);
  const accept = async actor => call("POST", "/v1/invites/accept", actor, {
    invitation: invited.invitation, publicKey: await publicKey()
  });
  assert.equal((await accept(owner)).status, 409);
  const outcomes = await Promise.all([accept(contender), accept(other)]);
  assert.deepEqual(outcomes.map(value => value.status).sort(), [200, 409]);
  const accepted = outcomes.find(value => value.status === 200);
  const pairedActor = accepted.pair.peerId === contender.id ? contender : other;
  assert.equal((await call("POST", "/v1/invites", pairedActor, { publicKey: await publicKey() })).status, 409);
  const row = await db.prepare("SELECT invite_digest FROM pairs WHERE id = ?").bind(invited.pair.id).first();
  assert.equal(row.invite_digest, null);
  const memberships = await db.prepare("SELECT account_id FROM pair_memberships WHERE pair_id = ?")
    .bind(invited.pair.id).all();
  assert.equal(memberships.results.length, 2);
});

test("expired invitations release the owner's slot", async () => {
  const owner = await account();
  const peer = await account();
  const first = await invitation(owner);
  await db.prepare("UPDATE pairs SET expires_at = ? WHERE id = ?").bind(now() - 1, first.pair.id).run();
  assert.equal((await call("POST", "/v1/invites/accept", peer, {
    invitation: first.invitation, publicKey: await publicKey()
  })).status, 409);
  const next = await invitation(owner);
  assert.notEqual(first.pair.id, next.pair.id);
});

test("fingerprint confirmation and mutual category consent precede relay", async () => {
  const owner = await account();
  const peer = await account();
  const first = await invitation(owner);
  const joined = await call("POST", "/v1/invites/accept", peer, { invitation: first.invitation, publicKey: await publicKey() });
  const pair = { ...joined.pair, owner, peer };
  assert.equal((await call("POST", pairPath(pair.id, "verify"), owner, {
    fingerprint: randomToken(), revision: pair.revision
  })).status, 409);
  assert.equal((await call("GET", pairPath(pair.id, "sync"), peer)).error, "pair_not_verified");
  assert.equal((await call("PUT", pairPath(pair.id, "consent"), peer, {
    categories: ["habits"], revision: pair.revision
  })).status, 409);
  const verified = await call("POST", pairPath(pair.id, "verify"), owner, {
    fingerprint: pair.fingerprint, revision: pair.revision
  });
  assert.equal(verified.pair.state, "verifying");
  const stale = await call("POST", pairPath(pair.id, "verify"), peer, {
    fingerprint: pair.fingerprint, revision: pair.revision
  });
  assert.equal(stale.status, 409);
  const active = await call("POST", pairPath(pair.id, "verify"), peer, {
    fingerprint: pair.fingerprint, revision: verified.pair.revision
  });
  const mine = await call("PUT", pairPath(pair.id, "consent"), owner, { categories: ["habits"], revision: active.pair.revision });
  const onlyOne = { ...pair, revision: mine.pair.revision };
  assert.equal((await call("POST", pairPath(pair.id, "sync"), owner, await event(onlyOne))).status, 409);
  const both = await call("PUT", pairPath(pair.id, "consent"), peer, { categories: ["habits"], revision: mine.pair.revision });
  const shared = { ...pair, revision: both.pair.revision };
  assert.equal((await call("POST", pairPath(pair.id, "sync"), owner, await event(shared))).status, 201);
  assert.equal((await call("POST", pairPath(pair.id, "sync"), owner, await event(shared, "challenges"))).status, 409);
});

test("ciphertext writes are idempotent and actor-bound; plaintext and extra fields are rejected", async () => {
  const pair = await share(await activePair());
  const outsider = await account();
  const path = pairPath(pair.id, "sync");
  const item = await event(pair);
  assert.equal((await call("POST", path, pair.owner, { ...item, authorId: pair.peer.id })).status, 400);
  assert.equal((await call("POST", path, pair.owner, { ...item, sealed: "private journal text" })).status, 400);
  assert.equal((await call("POST", path, outsider, item)).status, 409);
  assert.equal((await call("GET", path, outsider)).status, 404);

  const first = await call("POST", path, pair.owner, item);
  assert.equal(first.status, 201);
  const replay = await call("POST", path, pair.owner, item);
  assert.equal(replay.status, 200);
  assert.equal(replay.duplicate, true);
  assert.equal(first.cursor, replay.cursor);
  assert.equal((await call("POST", path, pair.peer, item)).status, 409);
  assert.equal((await call("POST", path, pair.owner, { ...item, eventId: crypto.randomUUID() })).status, 409);
  const pulled = await call("GET", path, pair.peer);
  assert.equal(pulled.events[0].authorId, pair.owner.id);
  assert.equal(pulled.events[0].sealed, item.sealed);
  assert.deepEqual((await call("GET", path + "?revision=" + pulled.revision + "&after=" + pulled.cursor, pair.peer)).events, []);
});

test("consent withdrawal purges only withdrawn categories and invalidates a stale cursor and write", async () => {
  const pair = await share(await activePair(), ["habits", "challenges"]);
  const path = pairPath(pair.id, "sync");
  const habit = await event(pair);
  const challenge = await event(pair, "challenges");
  assert.equal((await call("POST", path, pair.owner, habit)).status, 201);
  assert.equal((await call("POST", path, pair.peer, challenge)).status, 201);
  const initial = await call("GET", path, pair.owner);
  const withdrawn = await call("PUT", pairPath(pair.id, "consent"), pair.peer, {
    categories: ["challenges"], revision: pair.revision
  });
  assert.equal(withdrawn.status, 200);
  assert.deepEqual(withdrawn.pair.effectiveConsent, ["challenges"]);
  const reset = await call("GET", path + "?revision=" + initial.revision + "&after=" + initial.cursor, pair.owner);
  assert.equal(reset.reset, true);
  assert.deepEqual(reset.events.map(item => item.eventId), [challenge.eventId]);
  assert.equal((await call("POST", path, pair.owner, habit)).status, 409);
  const count = await db.prepare("SELECT COUNT(*) AS n FROM shared_events WHERE pair_id = ? AND category = 1").bind(pair.id).first();
  assert.equal(count.n, 0);
});

test("shared erase removes only the actor's events and revocation purges all server ciphertext", async () => {
  const pair = await share(await activePair());
  const path = pairPath(pair.id, "sync");
  const a = await event(pair);
  const b = await event(pair);
  assert.equal((await call("POST", path, pair.owner, a)).status, 201);
  assert.equal((await call("POST", path, pair.peer, b)).status, 201);
  assert.equal((await call("POST", pairPath(pair.id, "erase"), pair.owner, { revision: pair.revision - 1 })).status, 409);
  assert.equal((await call("GET", path, pair.peer)).events.length, 2);
  const erased = await call("POST", pairPath(pair.id, "erase"), pair.owner, { revision: pair.revision });
  assert.equal(erased.status, 200);
  assert.deepEqual((await call("GET", path, pair.peer)).events.map(item => item.eventId), [b.eventId]);
  assert.equal((await call("DELETE", pairPath(pair.id), pair.peer)).status, 200);
  assert.equal((await call("GET", path, pair.owner)).status, 410);
  assert.equal((await call("POST", path, pair.owner, { ...a, revision: erased.pair.revision })).status, 409);
  const row = await db.prepare("SELECT owner_key, peer_key FROM pairs WHERE id = ?").bind(pair.id).first();
  assert.equal(row.owner_key, null);
  assert.equal(row.peer_key, null);
  const count = await db.prepare("SELECT COUNT(*) AS n FROM shared_events WHERE pair_id = ?").bind(pair.id).first();
  assert.equal(count.n, 0);
  assert.notEqual((await invitation(pair.owner)).pair.id, pair.id);
});

test("expiry maintenance purges check-ins while retaining proposal anchors", async () => {
  const pair = await share(await activePair());
  const path = pairPath(pair.id, "sync");
  const anchor = { ...(await event(pair)), anchor: true };
  assert.equal((await call("POST", path, pair.owner, anchor)).status, 201);
  assert.equal((await call("POST", path, pair.owner, await event(pair))).status, 201);
  await db.prepare("UPDATE shared_events SET created_at = ? WHERE pair_id = ?")
    .bind(now() - 31 * 24 * 60 * 60, pair.id).run();
  await maintain(db, now());
  const reset = await call("GET", path + "?revision=" + pair.revision + "&after=1", pair.peer);
  assert.equal(reset.reset, true);
  assert.deepEqual(reset.events.map(item => item.eventId), [anchor.eventId]);
  assert.equal(reset.events[0].anchor, true);
});

test("per-account request limit blocks an over-limit request", async () => {
  const actor = await account();
  await db.prepare("INSERT INTO rate_limits VALUES (?, ?, ?)").bind("account:" + actor.id, Math.floor(now() / 60), 120).run();
  const result = await call("GET", "/v1/pair", actor);
  assert.equal(result.status, 429);
  assert.equal(result.error, "rate_limited");
});

test("independent peer key agreement authenticates ciphertext across the Worker relay", async () => {
  async function device() {
    const actor = await account();
    const key = await crypto.subtle.generateKey({ name: "ECDH", namedCurve: "P-256" }, false, ["deriveBits"]);
    const publicBytes = new Uint8Array(await crypto.subtle.exportKey("raw", key.publicKey));
    return { actor, key, publicBytes, encoded: encode(publicBytes) };
  }

  const owner = await device();
  const peer = await device();
  const first = await call("POST", "/v1/invites", owner.actor, { publicKey: owner.encoded });
  const accepted = await call("POST", "/v1/invites/accept", peer.actor, {
    invitation: first.invitation, publicKey: peer.encoded
  });
  const id = accepted.pair.id;
  // This reference test uses independently known keys, never keys supplied by the relay.
  const fingerprint = await digest(JSON.stringify(["deenbuddy-peer-v1", id,
    owner.actor.id, peer.actor.id, owner.encoded, peer.encoded]));
  assert.equal(accepted.pair.fingerprint, fingerprint);
  const ownerVerified = await call("POST", pairPath(id, "verify"), owner.actor, {
    fingerprint, revision: accepted.pair.revision
  });
  const bothVerified = await call("POST", pairPath(id, "verify"), peer.actor, {
    fingerprint, revision: ownerVerified.pair.revision
  });
  const pairing = await share({ owner: owner.actor, peer: peer.actor, id, revision: bothVerified.pair.revision });
  const eventId = crypto.randomUUID();
  const text = new TextEncoder();

  async function authorKey(local, remote) {
    const publicKey = await crypto.subtle.importKey("raw", remote.publicBytes,
      { name: "ECDH", namedCurve: "P-256" }, false, []);
    const shared = await crypto.subtle.deriveBits({ name: "ECDH", public: publicKey }, local.key.privateKey, 256);
    const material = await crypto.subtle.importKey("raw", shared, "HKDF", false, ["deriveKey"]);
    const salt = new Uint8Array(await crypto.subtle.digest("SHA-256", text.encode(fingerprint)));
    const info = text.encode(JSON.stringify(["deenbuddy-author-v1", id, owner.actor.id]));
    return crypto.subtle.deriveKey({ name: "HKDF", hash: "SHA-256", salt, info },
      material, { name: "AES-GCM", length: 256 }, false, ["encrypt", "decrypt"]);
  }

  const aad = text.encode(JSON.stringify(["deenbuddy-event-v1", id, owner.actor.id, "habits", eventId, pairing.revision, false]));
  const nonce = crypto.getRandomValues(new Uint8Array(12));
  const plaintext = text.encode(JSON.stringify({ action: "completed", synthetic: true }));
  const ciphertext = new Uint8Array(await crypto.subtle.encrypt({
    name: "AES-GCM", iv: nonce, additionalData: aad
  }, await authorKey(owner, peer), plaintext));
  const sealed = encode(Uint8Array.of(...nonce, ...ciphertext));
  const path = pairPath(id, "sync");
  assert.equal((await call("POST", path, owner.actor, { eventId, category: "habits", revision: pairing.revision, sealed, anchor: false })).status, 201);
  const received = (await call("GET", path, peer.actor)).events[0];
  assert.equal(received.sealed, sealed);
  const receivedBytes = Buffer.from(received.sealed, "base64url");
  const decryptKey = await authorKey(peer, owner);
  const decoded = await crypto.subtle.decrypt({
    name: "AES-GCM", iv: receivedBytes.subarray(0, 12), additionalData: aad
  }, decryptKey, receivedBytes.subarray(12));
  assert.deepEqual(new Uint8Array(decoded), plaintext);
  await assert.rejects(crypto.subtle.decrypt({
    name: "AES-GCM", iv: receivedBytes.subarray(0, 12), additionalData: text.encode("wrong context")
  }, decryptKey, receivedBytes.subarray(12)));
});

test("the Worker is disabled by default before touching auth or storage", async () => {
  const { default: worker } = await import("../src/worker.js");
  const response = await worker.fetch(new Request("https://localhost/v1/auth/challenge", { method: "POST" }), {});
  assert.equal(response.status, 503);
  assert.deepEqual(await response.json(), { error: "together_disabled" });
});

test("recipient decline requires authentication and invalidates an unredeemed invitation", async () => {
  const owner = await account();
  const peer = await account();
  const created = await invitation(owner);
  const path = "/v1/invites/decline";
  const payload = { invitation: created.invitation };
  assert.equal((await call("POST", path, null, payload)).status, 401);
  assert.equal((await call("POST", path, owner, payload)).status, 409);
  assert.equal((await call("POST", path, peer, payload)).state, "declined");
  assert.equal((await call("POST", path, peer, payload)).status, 409);
  assert.equal((await call("POST", "/v1/invites/accept", peer, {
    ...payload, publicKey: await publicKey()
  })).status, 409);
  assert.equal((await call("GET", "/v1/pair", owner)).pair, null);
  assert.equal((await call("GET", "/v1/pair", peer)).pair, null);
});

test("device auth is enrollment-gated, origin-bound, one-use, and keeps a stable identity", async () => {
  const ip = "203.0.113.42";
  const key = await crypto.subtle.generateKey({ name: "ECDSA", namedCurve: "P-256" }, true, ["sign", "verify"]);
  const publicKey = encode(new Uint8Array(await crypto.subtle.exportKey("raw", key.publicKey)));
  async function prove(nonce, enrollment = "", origin = "http://localhost") {
    const data = new TextEncoder().encode("deenbuddy-device-auth-v1\n" + origin + "\n" + nonce);
    const bytes = await crypto.subtle.sign({ name: "ECDSA", hash: "SHA-256" }, key.privateKey, data);
    return { nonce, publicKey, signature: encode(new Uint8Array(bytes)), enrollment };
  }
  const challenge = await call("POST", "/v1/auth/challenge", null, undefined, ip);
  assert.equal(challenge.status, 201);
  const auth = input => call("POST", "/v1/auth/device", null, input, ip);
  assert.equal((await auth(await prove(challenge.nonce))).status, 403);
  assert.equal((await auth(await prove(challenge.nonce, deviceEnrollment, "https://wrong.example"))).status, 401);
  const proof = await prove(challenge.nonce, deviceEnrollment);
  const signed = await auth(proof);
  assert.equal(signed.status, 201);
  assert.equal((await auth(proof)).status, 401);
  const fresh = await call("POST", "/v1/auth/challenge", null, undefined, ip);
  const renewed = await auth(await prove(fresh.nonce));
  assert.equal(renewed.status, 201);
  assert.equal(renewed.accountId, signed.accountId);
  const created = await invitation(renewed);
  assert.equal(created.pair.ownerId, signed.accountId);
  assert.equal((await call("GET", "/v1/pair", signed)).pair.id, created.pair.id);
});
