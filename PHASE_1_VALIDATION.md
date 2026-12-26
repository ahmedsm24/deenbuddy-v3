# Deen Buddy V3 Phase 1

This source continues the native CP1 baseline at `5ab623d587965ef15e0fc929650f5e9e4a6922b2`.

## Included changes

- Native Home, Quran, Together, Moments, and More tabs. Prayer and Duas remain accessible from Home and More. Personal Studio saves Warm Ivory or Night Sanctuary and keeps all five existing experience definitions. Deen Buddy, Sanctuary, and Focus have distinct Home presentation choices.
- The native gift copy and completion rule are preserved. The shell replaces the intro without an overlapping animated layer. The intro’s own Reduce Motion handling remains in place.
- A persistent storage failure has a retry path. Existing gift completion files are untouched during erase. An unsaved completion must be written before erase can remove other data.
- Shared network projections accept only individual completion, pause, and template encouragement events. They exclude local time, time zone, and actor fields. A future authenticated transport must supply identity and consent.
- Local OFL copies of Playfair Display, DM Sans, and Noto Naskh Arabic are in `DeenBuddy/Resources/Fonts` with their license notices. Figma artwork derivatives are JPEGs sized for use in the iPhone shell. The original native birthday artwork remains in its slot. The updated Together illustration uses the cleaned heart panel from the Figma export. The icon is a 1024 px opaque adaptation of the sunrise artwork.
- Quran, Prayer, Duas, Dhikr, Journal, Qibla, AI, and connected Together remain clearly labeled where their functionality has yet to land.

## Reproduce on macOS

Run from the extracted source root. Install XcodeGen if needed and select the Xcode version you intend to validate. Use a simulator UUID from the device listing and a new result-bundle path for each test run.

```sh
xcodebuild -version
xcodegen --version
xcrun simctl list devices available
swift test --package-path Packages/DeenBuddyKit
xcodegen generate --spec project.yml
mkdir -p build
xcodebuild -project DeenBuddy.xcodeproj -scheme DeenBuddy \
  -configuration Debug -destination 'platform=iOS Simulator,id=<SIMULATOR_UDID>' \
  -resultBundlePath build/Phase1.xcresult test
xcodebuild -project DeenBuddy.xcodeproj -scheme DeenBuddy \
  -configuration Release -destination 'generic/platform=iOS Simulator' build
```

Run the phase-specific UI test `testFiveTabsAndPersistedPersonalStudioChoices` and the gift-to-Settings test as part of the full scheme. Inspect the simulator for Home art focal points and font registration. Check both themes and the largest text size. Verify VoiceOver, Reduce Motion, locked-device storage, and the signed app icon on a physical iPhone. Historical CP1 screenshots under `docs/evidence/checkpoint-1` depict the older shell.

## Rollback

The original Git bundle is included in `Rollback` and has SHA-256 `5d5f6cb68bbaf1cdbe02b19996590bbdccb74f45d3d9a8d7caf742b20726816e`.

```sh
git clone --branch cursor/checkpoint-1-native-foundation-7d18 \
  Rollback/deen-buddy-cp1.bundle deen-buddy-cp1
git -C deen-buddy-cp1 rev-parse HEAD
```
