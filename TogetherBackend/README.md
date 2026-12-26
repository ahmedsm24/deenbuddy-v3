# Deen Buddy Together · local Worker checkpoint

The Worker and D1 migration can run locally with synthetic identities. The Worker is disabled by default. The included Wrangler file points to a placeholder database ID and exposes no public route. The native app opens its live Together screen when an HTTPS endpoint is configured. It opens the disconnected preview by default.

## Reproduce

Use Node 22 or newer. The tests run the actual Worker entry point with a local workerd and D1. The Apple key and token endpoints are intercepted in the test process and use a synthetic signing key.

```sh
cd TogetherBackend
npm ci --ignore-scripts
npm test
```

For the unchanged iPhone source, use the commands in `PHASE_2_VALIDATION.md`. The original CP1 bundle is included in `Rollback`.

## API

All mutation JSON objects have an exact field allowlist. Except for challenge creation and Apple exchange, requests require the opaque session token in the Authorization bearer header. Identifiers use lowercase UUIDs. Tokens, public keys, fingerprints, and sealed bytes use unpadded base64url.

| Method and path | Request and effect |
|---|---|
| POST `/v1/auth/challenge` | Returns a five-minute, single-use nonce. Set it on the native Apple authorization request unchanged. |
| POST `/v1/auth/apple` | Send `nonce`, `identityToken`, and `authorizationCode`. Verifies Apple signature, issuer, audience, time and nonce, consumes the challenge, exchanges the code, and verifies the returned subject. Issues a 24-hour app session. |
| DELETE `/v1/session` | Revokes the calling session. |
| GET `/v1/pair` | Reads the account's current live or pending pair. |
| POST `/v1/invites` | Send `publicKey`, an uncompressed 65-byte P-256 X9.63 point. Returns the single-use invitation and its owner-visible pair. |
| POST `/v1/invites/accept` | Send `invitation` and the second device's `publicKey`. Reserves the second seat and starts verification. |
| GET `/v1/pairs/{id}` | Pair status, including current revision, public peer keys and consent state. |
| POST `/v1/pairs/{id}/verify` | Send `fingerprint` and `revision` after verifying peer keys through an independent channel. Both members must confirm. |
| PUT `/v1/pairs/{id}/consent` | Send `categories` and `revision`. Categories are habits, challenges, and encouragement. Both participants must opt in for a category to relay. |
| POST `/v1/pairs/{id}/sync` | Send `eventId`, `category`, `revision`, `anchor`, and `sealed`. The actor comes from the session. Same event, ciphertext and active revision is an idempotent retry. |
| GET `/v1/pairs/{id}/sync?revision=N&after=C` | Returns an ordered page, current revision, cursor and reset flag. Omit parameters for the first snapshot. Replace the local cache when reset is true. |
| POST `/v1/pairs/{id}/erase` | Send `revision`. Purges the caller's own shared events and advances the revision. |
| DELETE `/v1/pairs/{id}` | Either member can disconnect. Clears ciphertext, keys, and consent, and releases both pairing slots. The pair status briefly retains a revocation tombstone. |

The nonce, invitation, session token and Apple subject are stored only as digests. Raw Apple grant tokens and app session tokens are never stored in D1. The Worker logs a fixed failure event without request data. Auth requests are limited by keyed IP digest and pairing requests by opaque account identifier. D1 reads use the primary. Pair and category checks are part of the same SQL operations that read or write events. On a revision conflict, refresh consent and pair state before retrying. On a revoked or missing pair, delete the local shared cache, peer keys and stale outbox entries. The local retention defaults are 10 minutes for invitations, 24 hours for pending peer verification, 30 days for check-ins and encouragement, until consent withdrawal or erase for proposal and acceptance anchors, and seven days for revocation tombstones. Scheduled cleanup uses these thresholds. Another participant may retain copies already received.

## Client protocol and release boundary

Calculate the peer fingerprint as SHA-256 over the UTF-8 compact JSON array `["deenbuddy-peer-v1", pairId, ownerId, peerId, ownerPublicKey, peerPublicKey]`. Base64url-encode the result. Pin both device public keys and compare the fingerprint using an independent trusted channel. Comparing the relay's displayed value to itself does not establish identity.

The interoperability test derives a directional AES-256-GCM key from the raw P-256 ECDH result using HKDF-SHA-256. The salt is SHA-256 of the UTF-8 base64url fingerprint string. HKDF info is UTF-8 compact JSON `["deenbuddy-author-v1",pairId,authorId]`. Associated data is UTF-8 compact JSON `["deenbuddy-event-v1",pairId,authorId,category,eventId,revision,anchor]`. The encoded packet is a 12-byte random nonce followed by the ciphertext and 16-byte tag. Keep separate directional keys. The relay checks envelope shape and authorization but cannot authenticate ciphertext or determine what a client encrypted. The test exercises two independently known keys and checks associated-data tamper rejection.

The native client implements Sign in with Apple, Keychain-backed peer identity, an allowlisted encrypted outbox, and the shared activity UI. Account deletion and Apple grant revocation, real Apple integration, deployment retention and backup policies, and two-device verification are release gates. The current Worker is not provisioned, and the transport test does not establish end-to-end encryption for the app.

References: [Apple identity verification](https://developer.apple.com/documentation/signinwithapple/verifying-a-user), [Apple grant revocation](https://developer.apple.com/documentation/technotes/tn3194-handling-account-deletions-and-revoking-tokens-for-sign-in-with-apple), [Cloudflare D1 primary reads](https://developers.cloudflare.com/d1/best-practices/read-replication/).

## Invitation review and decline

`POST /v1/invites/decline` accepts only `invitation` and requires an authenticated recipient possessing that token. It atomically deletes only the matching live, unredeemed invitation. The invitation owner cancels using the existing pair revocation endpoint. Decline and accept cannot both claim the same pending row. The existing migration supports this operation without a schema change.

See [final app validation](../FINAL_COMPLETE_VALIDATION.md) for Universal Links configuration, debug/manual fallback, and the two-device acceptance flow. The repository includes an association-file template with a placeholder team ID.
