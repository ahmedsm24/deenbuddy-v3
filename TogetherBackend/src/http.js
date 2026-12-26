// TogetherBackend/src/http.js
export class ApiError extends Error {
  constructor(status, code) {
    super(code);
    this.status = status;
    this.code = code;
  }
}

export function json(value, status = 200) {
  return Response.json(value, {
    status,
    headers: { "cache-control": "no-store", "x-content-type-options": "nosniff" }
  });
}

export async function body(request, fields) {
  if (!/^application\/json(?:\s*;|$)/i.test(request.headers.get("content-type") ?? "")) {
    throw new ApiError(415, "json_required");
  }

  const reader = request.body?.getReader();
  if (!reader) throw new ApiError(400, "invalid_body");
  const decoder = new TextDecoder("utf-8", { fatal: true });
  let size = 0;
  let text = "";
  let value;
  try {
    for (;;) {
      const { done, value: chunk } = await reader.read();
      if (done) break;
      size += chunk.byteLength;
      if (size > 12_288) {
        await reader.cancel();
        throw new ApiError(413, "body_too_large");
      }
      text += decoder.decode(chunk, { stream: true });
    }
    value = JSON.parse(text + decoder.decode());
  } catch (error) {
    if (error instanceof ApiError) throw error;
    throw new ApiError(400, "invalid_body");
  } finally {
    reader.releaseLock();
  }
  if (!value || typeof value !== "object" || Array.isArray(value)
      || Object.keys(value).length !== fields.length
      || !fields.every(field => Object.hasOwn(value, field))) {
    throw new ApiError(400, "invalid_fields");
  }
  return value;
}

export function encode(bytes) {
  return btoa(String.fromCharCode(...bytes)).replaceAll("+", "-").replaceAll("/", "_").replace(/=+$/, "");
}

export function decode(value, min, max = min) {
  if (typeof value !== "string" || value.length > Math.ceil(max * 4 / 3)
      || !/^[A-Za-z0-9_-]+$/.test(value)) {
    throw new ApiError(400, "invalid_encoding");
  }
  let bytes;
  try {
    bytes = Uint8Array.from(atob(value.replaceAll("-", "+").replaceAll("_", "/")), c => c.charCodeAt(0));
  } catch {
    throw new ApiError(400, "invalid_encoding");
  }
  if (bytes.length < min || bytes.length > max || encode(bytes) !== value) {
    throw new ApiError(400, "invalid_encoding");
  }
  return bytes;
}

export function randomToken() {
  return encode(crypto.getRandomValues(new Uint8Array(32)));
}

export async function digest(value) {
  return encode(new Uint8Array(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(value))));
}

export async function rateLimit(db, scope, now, limit) {
  const bucket = Math.floor(now / 60);
  const row = await db.prepare(`
    INSERT INTO rate_limits (scope, bucket, hits) VALUES (?, ?, 1)
    ON CONFLICT (scope, bucket) DO UPDATE SET hits = hits + 1 WHERE hits < ?
    RETURNING hits
  `).bind(scope, bucket, limit).first();
  if (!row) throw new ApiError(429, "rate_limited");
}

export function revision(value) {
  if (!Number.isSafeInteger(value) || value < 1) throw new ApiError(400, "invalid_revision");
  return value;
}

export const uuidPattern = /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/;
