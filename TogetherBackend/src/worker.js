// TogetherBackend/src/worker.js
import { authenticate, createAppleVerifier, createChallenge, signIn, signInDevice } from "./auth.js";
import { ApiError, json, rateLimit, uuidPattern } from "./http.js";
import { accept, consent, currentPair, decline, eraseShared, invite, maintain, pairStatus, revoke, verifyPeer } from "./pairing.js";
import { pull, push } from "./sync.js";

export function createWorker(fetchApple = (...args) => fetch(...args)) {
  const verifyApple = createAppleVerifier(fetchApple);

  return {
    async fetch(request, env) {
      const url = new URL(request.url);
      const method = request.method;
      const path = url.pathname;
      const now = Math.floor(Date.now() / 1000);
      try {
        // Keep this development build inaccessible until an operator explicitly enables it.
        if (env.TOGETHER_ENABLED !== "true") throw new ApiError(503, "together_disabled");
        if (method === "POST" && path === "/v1/auth/challenge") return await createChallenge(request, env, now);
        if (method === "POST" && path === "/v1/auth/apple") return await signIn(request, env, now, verifyApple, fetchApple);

        if (method === "POST" && path === "/v1/auth/device") return await signInDevice(request, env, now);

        // No D1 Sessions API is used here. Unsessioned reads go to the primary,
        // so a replica cannot return a superseded pairing or consent state.
        const db = env.DB;
        const actor = await authenticate(request, db, now);
        if (method === "DELETE" && path === "/v1/session") {
          await db.prepare("DELETE FROM sessions WHERE token_digest = ?").bind(actor.tokenDigest).run();
          return json({ state: "signed_out" });
        }

        await rateLimit(db, "account:" + actor.id, now, 120);
        if (method === "GET" && path === "/v1/pair") return await currentPair(db, actor, now);
        if (method === "POST" && path === "/v1/invites") return await invite(request, db, actor, now);
        if (method === "POST" && path === "/v1/invites/accept") return await accept(request, db, actor, now);

        if (method === "POST" && path === "/v1/invites/decline") return await decline(request, db, actor, now);

        const [, api, resource, id, action, extra] = path.split("/");
        if (api !== "v1" || resource !== "pairs" || !uuidPattern.test(id ?? "") || extra !== undefined) {
          throw new ApiError(404, "not_found");
        }
        if (method === "GET" && action === undefined) return await pairStatus(db, actor, id, now);
        if (method === "DELETE" && action === undefined) return await revoke(db, actor, id, now);
        if (method === "POST" && action === "verify") return await verifyPeer(request, db, actor, id, now);
        if (method === "PUT" && action === "consent") return await consent(request, db, actor, id, now);
        if (method === "POST" && action === "erase") return await eraseShared(request, db, actor, id, now);
        if (method === "POST" && action === "sync") return await push(request, db, actor, id, now);
        if (method === "GET" && action === "sync") return await pull(url, db, actor, id, now);
        throw new ApiError(404, "not_found");
      } catch (error) {
        if (error instanceof ApiError) return json({ error: error.code }, error.status);
        console.error("together.request_failed");
        return json({ error: "internal_error" }, 500);
      }
    },

    async scheduled(_event, env) {
      if (env.TOGETHER_ENABLED === "true") await maintain(env.DB, Math.floor(Date.now() / 1000));
    }
  };
}

export default createWorker();
