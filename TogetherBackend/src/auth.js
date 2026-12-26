// TogetherBackend/src/auth.js
import { ApiError, body, decode, digest, encode, json, randomToken, rateLimit } from "./http.js";

const issuer = "https://appleid.apple.com";
const challengeLifetime = 5 * 60;
const sessionLifetime = 24 * 60 * 60;

function authorizationError() {
  return new ApiError(401, "invalid_apple_authorization");
}

async function appleRequest(fetchApple, path, options) {
  try {
    const result = await fetchApple(issuer + path, { ...options, redirect: "manual", signal: AbortSignal.timeout(8_000) });
    if (!result.ok) {
      if (result.status >= 500 || result.status === 429 || path === "/auth/keys") {
        throw new ApiError(503, "apple_unavailable");
      }
      throw authorizationError();
    }
    return await result.json();
  } catch (error) {
    if (error instanceof ApiError) throw error;
    throw new ApiError(503, "apple_unavailable");
  }
}

export function createAppleVerifier(fetchApple) {
  let cached;
  let expires = 0;
  let fetching;

  async function keys(now) {
    if (cached && now < expires) return cached;
    fetching ??= appleRequest(fetchApple, "/auth/keys", { method: "GET" })
      .then(value => {
        if (!Array.isArray(value?.keys) || value.keys.length === 0 || value.keys.length > 30) {
          throw new ApiError(503, "apple_unavailable");
        }
        cached = value.keys;
        expires = now + 300;
        return cached;
      }).finally(() => { fetching = undefined; });
    return fetching;
  }

  return async function verify(token, audience, nonce, now) {
    let header, claims, signature, signingInput;
    try {
      if (typeof token !== "string" || token.length > 6000) throw authorizationError();
      const parts = token.split(".");
      if (parts.length !== 3) throw authorizationError();
      const decoder = new TextDecoder("utf-8", { fatal: true });
      header = JSON.parse(decoder.decode(decode(parts[0], 2, 512)));
      claims = JSON.parse(decoder.decode(decode(parts[1], 2, 4000)));
      signature = decode(parts[2], 256, 512);
      signingInput = new TextEncoder().encode(parts[0] + "." + parts[1]);
      if (header?.alg !== "RS256" || typeof header.kid !== "string" || header.kid.length > 128
          || Object.hasOwn(header, "crit") || claims?.iss !== issuer || claims.aud !== audience
          || typeof claims.sub !== "string" || !/^[A-Za-z0-9._-]{1,255}$/.test(claims.sub)
          || !Number.isSafeInteger(claims.exp) || claims.exp <= now
          || !Number.isSafeInteger(claims.iat) || claims.iat > now + 30 || claims.iat < now - 600
          || claims.exp <= claims.iat || (nonce !== undefined && claims.nonce !== nonce)
          || (claims.nbf !== undefined && (!Number.isSafeInteger(claims.nbf) || claims.nbf > now))) {
        throw authorizationError();
      }
    } catch {
      throw authorizationError();
    }
    const jwk = (await keys(now)).find(key =>
      key.kid === header.kid && key.kty === "RSA" && key.alg === "RS256" && key.use === "sig");
    if (!jwk) throw authorizationError();
    try {
      const key = await crypto.subtle.importKey("jwk", jwk, { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" }, false, ["verify"]);
      const valid = await crypto.subtle.verify("RSASSA-PKCS1-v1_5", key, signature, signingInput);
      if (!valid) throw authorizationError();
    } catch {
      throw authorizationError();
    }
    return claims;
  };
}

async function limitAuthentication(request, env, now) {
  if (!env.AUTH_RATE_KEY || (!env.DEVICE_ENROLLMENT_KEY && !(env.APPLE_CLIENT_ID && env.APPLE_CLIENT_SECRET))) {
    throw new ApiError(503, "authentication_unconfigured");
  }
  const ip = request.headers.get("cf-connecting-ip") ?? "unknown";
  const key = await crypto.subtle.importKey(
    "raw", new TextEncoder().encode(env.AUTH_RATE_KEY), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  const scope = encode(new Uint8Array(await crypto.subtle.sign("HMAC", key, new TextEncoder().encode(ip))));
  await rateLimit(env.DB, "auth:" + scope, now, 12);
}

export async function createChallenge(request, env, now) {
  await limitAuthentication(request, env, now);
  const nonce = randomToken();
  await env.DB.prepare("INSERT INTO auth_challenges VALUES (?, ?)")
    .bind(await digest(nonce), now + challengeLifetime).run();
  return json({ nonce, expiresIn: challengeLifetime }, 201);
}

export async function signIn(request, env, now, verifyApple, fetchApple) {
  await limitAuthentication(request, env, now);
  if (!env.APPLE_CLIENT_ID || !env.APPLE_CLIENT_SECRET) throw new ApiError(503, "apple_auth_unconfigured");
  const { nonce, identityToken, authorizationCode } = await body(request, ["nonce", "identityToken", "authorizationCode"]);
  decode(nonce, 32);
  if (typeof authorizationCode !== "string" || !/^[A-Za-z0-9._-]{1,512}$/.test(authorizationCode)) {
    throw authorizationError();
  }
  const nonceDigest = await digest(nonce);
  const challenge = await env.DB.prepare("SELECT 1 FROM auth_challenges WHERE nonce_digest = ? AND expires_at > ?")
    .bind(nonceDigest, now).first();
  if (!challenge) throw authorizationError();

  const claims = await verifyApple(identityToken, env.APPLE_CLIENT_ID, nonce, now);
  const consumed = await env.DB.prepare("DELETE FROM auth_challenges WHERE nonce_digest = ? AND expires_at > ? RETURNING nonce_digest")
    .bind(nonceDigest, now).first();
  if (!consumed) throw authorizationError();

  const apple = await appleRequest(fetchApple, "/auth/token", {
    method: "POST",
    headers: { "content-type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      client_id: env.APPLE_CLIENT_ID,
      client_secret: env.APPLE_CLIENT_SECRET,
      code: authorizationCode,
      grant_type: "authorization_code"
    })
  });
  const exchanged = await verifyApple(apple?.id_token, env.APPLE_CLIENT_ID, undefined, now);
  if (exchanged.sub !== claims.sub || (exchanged.nonce !== undefined && exchanged.nonce !== nonce)) {
    throw authorizationError();
  }

  const subjectDigest = await digest(JSON.stringify([issuer, env.APPLE_CLIENT_ID, claims.sub]));
  return issueSession(env.DB, subjectDigest, now);
}

export async function signInDevice(request, env, now) {
  if (!/^[a-f0-9]{64}$/.test(env.DEVICE_ENROLLMENT_KEY ?? "")) {
    throw new ApiError(503, "device_auth_unconfigured");
  }
  await limitAuthentication(request, env, now);
  const { nonce, publicKey, signature, enrollment } = await body(request, ["nonce", "publicKey", "signature", "enrollment"]);
  decode(nonce, 32);
  const point = decode(publicKey, 65);
  const proof = decode(signature, 64);
  if (typeof enrollment !== "string" || enrollment.length > 64 || point[0] !== 4) {
    throw new ApiError(400, "invalid_device_credentials");
  }
  const nonceDigest = await digest(nonce);
  const challenge = await env.DB.prepare("SELECT 1 FROM auth_challenges WHERE nonce_digest = ? AND expires_at > ?")
    .bind(nonceDigest, now).first();
  if (!challenge) throw new ApiError(401, "invalid_device_proof");
  try {
    const key = await crypto.subtle.importKey("raw", point, { name: "ECDSA", namedCurve: "P-256" }, false, ["verify"]);
    const message = new TextEncoder().encode("deenbuddy-device-auth-v1\n" + new URL(request.url).origin + "\n" + nonce);
    if (!await crypto.subtle.verify({ name: "ECDSA", hash: "SHA-256" }, key, proof, message)) {
      throw new ApiError(401, "invalid_device_proof");
    }
  } catch {
    throw new ApiError(401, "invalid_device_proof");
  }
  const subjectDigest = await digest(JSON.stringify(["deenbuddy-device-v1", publicKey]));
  const exists = await env.DB.prepare("SELECT 1 FROM accounts WHERE apple_subject_digest = ?").bind(subjectDigest).first();
  if (!exists) {
    const [expected, submitted] = await Promise.all([digest(env.DEVICE_ENROLLMENT_KEY), digest(enrollment)]);
    let difference = 0;
    for (let i = 0; i < expected.length; i++) difference |= expected.charCodeAt(i) ^ submitted.charCodeAt(i);
    if (difference !== 0) throw new ApiError(403, "device_enrollment_required");
  }
  const consumed = await env.DB.prepare("DELETE FROM auth_challenges WHERE nonce_digest = ? AND expires_at > ? RETURNING nonce_digest")
    .bind(nonceDigest, now).first();
  if (!consumed) throw new ApiError(401, "invalid_device_proof");
  return issueSession(env.DB, subjectDigest, now);
}

async function issueSession(db, subjectDigest, now) {
  const token = randomToken();
  const tokenDigest = await digest(token);
  const id = crypto.randomUUID();
  const [, session] = await db.batch([
    db.prepare("INSERT INTO accounts VALUES (?, ?) ON CONFLICT (apple_subject_digest) DO NOTHING").bind(id, subjectDigest),
    db.prepare(`
      INSERT INTO sessions (token_digest, account_id, expires_at)
      SELECT ?, id, ? FROM accounts WHERE apple_subject_digest = ?
      RETURNING account_id
    `).bind(tokenDigest, now + sessionLifetime, subjectDigest)
  ]);
  return json({ token, accountId: session.results[0].account_id, expiresIn: sessionLifetime }, 201);
}

export async function authenticate(request, db, now) {
  const bearer = request.headers.get("authorization");
  if (!bearer || !/^Bearer [A-Za-z0-9_-]{43}$/.test(bearer)) throw new ApiError(401, "authentication_required");
  const tokenDigest = await digest(bearer.slice(7));
  const session = await db.prepare("SELECT account_id FROM sessions WHERE token_digest = ? AND expires_at > ?")
    .bind(tokenDigest, now).first();
  if (!session) throw new ApiError(401, "authentication_required");
  return { id: session.account_id, tokenDigest };
}
