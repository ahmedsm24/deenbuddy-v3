// TogetherBackend/src/sync.js
import { ApiError, body, decode, encode, json, revision, uuidPattern } from "./http.js";
import { categories, categoryName } from "./pairing.js";

const pageSize = 50;
const eligibility = "id = ? AND state = 'active' AND revision = ? AND ? IN (owner_id, peer_id) AND ((owner_consent & peer_consent & ?) <> 0)";

export async function push(request, db, actor, id, now) {
  const input = await body(request, ["eventId", "category", "revision", "sealed", "anchor"]);
  if (typeof input.eventId !== "string" || !uuidPattern.test(input.eventId) || !categories.has(input.category)) {
    throw new ApiError(400, "invalid_event");
  }
  if (typeof input.anchor !== "boolean" || (input.anchor && input.category === "encouragement")) {
    throw new ApiError(400, "invalid_event");
  }
  const category = categories.get(input.category);
  const anchor = Number(input.anchor);
  const expected = revision(input.revision);
  const bytes = decode(input.sealed, 29, 4096);
  const nonce = encode(bytes.subarray(0, 12));
  const inserted = await db.prepare(`
    INSERT INTO shared_events (pair_id, event_id, author_id, category, revision, anchor, nonce, sealed, created_at)
    SELECT id, ?, ?, ?, ?, ?, ?, ?, ? FROM pairs WHERE ${eligibility}
      AND (SELECT COUNT(*) FROM shared_events WHERE pair_id = pairs.id) < 2048
    ON CONFLICT DO NOTHING RETURNING seq
  `).bind(input.eventId, actor.id, category, expected, anchor, nonce, input.sealed, now,
    id, expected, actor.id, category).first();
  if (inserted) return json({ cursor: inserted.seq, duplicate: false }, 201);

  const prior = await db.prepare(`
    SELECT seq, author_id, category, revision, sealed, anchor FROM shared_events
    WHERE pair_id = ? AND event_id = ? AND EXISTS (SELECT 1 FROM pairs WHERE ${eligibility})
  `).bind(id, input.eventId, id, expected, actor.id, category).first();
  if (prior?.author_id === actor.id && prior.category === category
      && prior.revision === expected && prior.anchor === anchor && prior.sealed === input.sealed) {
    return json({ cursor: prior.seq, duplicate: true });
  }
  // A single generic result avoids exposing pair existence or another participant’s events.
  throw new ApiError(409, "sync_conflict");
}

function cursorValue(text, fallback, min) {
  if (text === null) return fallback;
  if (!/^(0|[1-9][0-9]{0,15})$/.test(text)) throw new ApiError(400, "invalid_cursor");
  const number = Number(text);
  if (!Number.isSafeInteger(number) || number < min) throw new ApiError(400, "invalid_cursor");
  return number;
}

export async function pull(url, db, actor, id, now) {
  const parameters = url.searchParams;
  if ([...parameters.keys()].some(key => key !== "revision" && key !== "after")
      || parameters.getAll("revision").length > 1 || parameters.getAll("after").length > 1) {
    throw new ApiError(400, "invalid_cursor");
  }
  const known = cursorValue(parameters.get("revision"), 0, 1);
  const after = cursorValue(parameters.get("after"), 0, 0);
  if (after > 0 && known === 0) throw new ApiError(400, "invalid_cursor");
  const result = await db.prepare(`
    SELECT p.state, p.revision AS pair_revision, e.seq, e.event_id, e.author_id,
           e.category, e.revision, e.sealed, e.anchor
    FROM pairs p LEFT JOIN shared_events e ON e.pair_id = p.id AND p.state = 'active'
      AND ((p.owner_consent & p.peer_consent & e.category) <> 0)
      AND e.seq > CASE WHEN p.revision = ? THEN ? ELSE 0 END
    WHERE p.id = ? AND ? IN (p.owner_id, p.peer_id)
      AND (p.state IN ('active','revoked') OR p.expires_at > ?)
    ORDER BY e.seq LIMIT ?
  `).bind(known, after, id, actor.id, now, pageSize + 1).all();
  const first = result.results[0];
  if (!first) throw new ApiError(404, "pair_not_found");
  if (first.state === "revoked") throw new ApiError(410, "pair_revoked");
  if (first.state !== "active") throw new ApiError(409, "pair_not_verified");
  const reset = known !== first.pair_revision;
  const events = result.results.slice(0, pageSize).filter(row => row.seq !== null).map(row => ({
    cursor: row.seq,
    eventId: row.event_id,
    authorId: row.author_id,
    category: categoryName.get(row.category),
    revision: row.revision,
    sealed: row.sealed,
    anchor: row.anchor === 1
  }));
  return json({
    revision: first.pair_revision,
    reset,
    cursor: events.at(-1)?.cursor ?? (reset ? 0 : after),
    hasMore: result.results.length > pageSize,
    events
  });
}
