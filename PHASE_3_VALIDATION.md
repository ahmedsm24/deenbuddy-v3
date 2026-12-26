# Deen Buddy V3 · Together checkpoint

The native project targets iOS 17. The device support target is iPhone 13 and later, including standard, Pro, and Pro Max models. The default configuration supports the personal experience without a server or a Together account.

## Open on your iPhone 15 Pro Max

From the extracted source on a Mac with Xcode and XcodeGen:

```sh
xcodegen generate --spec project.yml
open DeenBuddy.xcodeproj
```

1. In Xcode, choose the DeenBuddy target, open Signing & Capabilities, enable automatic signing, and choose your team. If necessary, set a unique bundle identifier. Keep the identifier you used for any earlier install whose local data you want to preserve.
2. Connect and unlock your iPhone. Pair it with the Mac in Xcode, enable Developer Mode if prompted, select the phone as the run destination, and press Run.
3. Leave `DEEN_BUDDY_TOGETHER_URL` blank for an offline build. This preserves the gift presentation and personal features and displays the Together preview.

[Apple device signing and running](https://developer.apple.com/documentation/xcode/running-your-app-on-simulated-or-physical-devices) · [Developer Mode](https://developer.apple.com/documentation/xcode/enabling-developer-mode-on-a-device)

## Test locally

```sh
swift test --package-path Packages/DeenBuddyKit
xcodegen generate --spec project.yml
xcrun simctl list devices available
mkdir -p build
xcodebuild -project DeenBuddy.xcodeproj -scheme DeenBuddy \
  -configuration Debug -destination 'platform=iOS Simulator,id=<SIMULATOR_UDID>' \
  -resultBundlePath build/Phase3.xcresult test
xcodebuild -project DeenBuddy.xcodeproj -scheme DeenBuddy \
  -configuration Release -destination 'generic/platform=iOS Simulator' build
(cd TogetherBackend && npm ci --ignore-scripts && npm test)
```

Use a new result bundle path on repeat runs. Package tests exercise offline sync state and streak projection. On Apple platforms they also exercise the CryptoKit round trip and a fixed Node/OpenSSL wire vector. The Worker tests launch the actual Worker and local D1 and intercept Apple with synthetic keys. No cloud environment or Apple credentials are needed for those tests.

## Configure a live test only after authorization

The Worker defaults to disabled and its database ID is a placeholder. The local D1 schema, auth prerequisites, and exact request contracts are in `TogetherBackend/README.md`. For an authorized live test, configure the Worker and D1, set `DEEN_BUDDY_TOGETHER_URL` to that HTTPS origin, and enable Sign in with Apple for the target with `Config/Together.entitlements`. The Apple client ID must match the signed app identifier. Keep server secrets outside source and never put them in the app.

Test with an iPhone 13-size simulator and on the iPhone 15 Pro Max. With a configured service and two signed devices, test pairing, out-of-band safety codes, consent, offline retries, revoked access, and device replacement. Compass, notifications, VoiceOver, Reduce Motion, and locked-device storage also require hardware verification. Account deletion and Apple token revocation remain distribution gates. AI Companion remains a later milestone.

## Rollback

```sh
git clone --branch cursor/checkpoint-1-native-foundation-7d18 \
  Rollback/deen-buddy-cp1.bundle deen-buddy-cp1
git -C deen-buddy-cp1 rev-parse HEAD
```

Expected CP1 commit `5ab623d587965ef15e0fc929650f5e9e4a6922b2`.
