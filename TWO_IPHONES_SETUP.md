# Deen Buddy on two iPhones

## What the free route supports

Use a free Apple Account in Xcode as a **Personal Team**. You can register up to three devices per platform and Personal Team provisioning expires after seven days. Rebuild and reinstall on both phones when it expires. This is for personal testing. TestFlight and App Store distribution require Apple Developer Program membership. An exported IPA alone is insufficient for the recipient to install it under this setup. [Apple membership comparison](https://developer.apple.com/support/compare-memberships/).

Together’s device authentication uses a private setup code for the first connection and a separate P-256 signing key in each phone’s Keychain for later connections. This avoids the Sign in with Apple capability. The personal app and AI do not need the Worker. An HTTPS Worker on Cloudflare’s free plan with a D1 database is sufficient for a small two-person trial within its quotas. [Workers limits and pricing](https://developers.cloudflare.com/workers/platform/pricing/) · [D1 pricing](https://developers.cloudflare.com/d1/platform/pricing/).

## 1. Set up the shared relay

The package includes source and configuration. It has not been deployed. From `TogetherBackend`, install the existing dependencies and run `npm test`. Then, when you are ready to provision your own relay:

```sh
npx wrangler@4 login
npx wrangler@4 d1 create deenbuddy-together
cp wrangler.device.example.jsonc wrangler.device.jsonc
```

Paste the printed D1 database ID into your copied config. Keep the Worker on the Free plan. Apply the migration and deploy:

```sh
npx wrangler@4 d1 migrations apply deenbuddy-together --remote -c wrangler.device.jsonc
npx wrangler@4 deploy -c wrangler.device.jsonc
npx wrangler@4 secret put AUTH_RATE_KEY -c wrangler.device.jsonc
npx wrangler@4 secret put DEVICE_ENROLLMENT_KEY -c wrangler.device.jsonc
```

For each secret, generate a separate 64-character lowercase hexadecimal value with `openssl rand -hex 32`. Paste into the corresponding Wrangler prompt. Keep the enrollment value privately so both people can enter it once. Keep the rate-limiting secret on the Worker. Neither secret belongs in the Xcode project, a pairing link, or source control.

## 2. Install the same build on both phones

1. Open the included `DeenBuddy.xcodeproj`. Under the DeenBuddy target’s Build Settings, set `DEEN_BUDDY_TOGETHER_URL` to your Worker’s `https://…workers.dev` origin. Use the same origin on both builds. Keep `DEEN_BUDDY_TOGETHER_AUTH` set to `device`.
2. Under Signing & Capabilities, select your **Personal Team** with automatic signing. Leave Sign in with Apple and Associated Domains disabled for this route. Keep the same team and bundle identifier as an existing install when you want to update it in place.
3. Connect and unlock the first iPhone. Trust the Mac, enable Developer Mode if prompted, select the iPhone in Xcode, and press Run. Repeat for the second phone. If the phones are in different places, the recipient can build on their own Mac with their own Personal Team and the same Worker origin. They do not need your Apple Account password.
4. Before the seven-day profile expires, run the project on each phone again. [Run on a physical device](https://developer.apple.com/documentation/xcode/running-your-app-on-simulated-or-physical-devices).

## 3. Pair and verify encryption

1. On both phones, open **Together** and enter the private setup code under **Continue on this iPhone**. Returning devices can leave the field blank.
2. Phone A chooses **Invite Partner** and shares its short-lived pairing code privately. Phone B pastes it into Together, reviews it, and accepts. A manual pairing code works without Associated Domains.
3. Compare the displayed safety codes directly or over a separate channel you already trust. Confirm on both phones only if they match. Enable just the sharing categories both people want.
4. Verify one shared item arrives, then test disconnect. Confirm a private journal entry and AI conversation stay private.

Each phone keeps a separate P-256 key for deriving the sharing encryption keys. Shared event bodies are sealed with AES-GCM on the sender’s phone and opened on the recipient’s phone. The Worker relays ciphertext and can still see connection metadata such as timing, pairing state and sharing categories. The safety-code comparison authenticates the peer keys. If a phone loses its device keys, that device must enroll and pair again. Keep the setup code and pairing code separate.

## First-run and companion checks

- On a fresh install, the original gift credit appears first. The quick tour comes next. Skip or finish it and relaunch to check it stays dismissed. **Privacy & Data → Erase app data** brings back the tour and preserves the completed gift credit marker. A full app deletion that removes the app container can make the next install a fresh launch.
- From Home, tap the companion card or its bottom tab. Moments is under **More → Moments**. Try a greeting, “What can you do?”, “I’m feeling down”, “I need help with Quran ayats”, and “Give me Quran ayats for anxiety”. The local model is small, and Quran quotations and references come from the verified local corpus. Hadith verification is unavailable in this build.
- A live Worker and a signed two-iPhone run are still needed to verify the deployment. Native Xcode and device checks are distinct from the Linux tests included here.
