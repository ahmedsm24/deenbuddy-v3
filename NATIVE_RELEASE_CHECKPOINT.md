# Deen Buddy native release checkpoint

## Install and verify

Open the included DeenBuddy.xcodeproj, select your signing team and run on a connected iPhone. This checkpoint targets iOS 17 and preserves the original bundle identifier and CP1 rollback bundle. The earlier iPhone 15 Pro Max result belongs to an earlier revision.

```sh
swift test --package-path Packages/DeenBuddyKit
xcrun simctl list devices available
xcodebuild -project DeenBuddy.xcodeproj -scheme DeenBuddy -destination 'platform=iOS Simulator,id=<UDID>' test
cd TogetherBackend
npm ci
npm test
```

## Changes

- Notifications has separate, off-by-default switches for Makkah adhan and pre-iqamah reminders. Set each mosque offset in minutes after the calculated prayer time. The alert is scheduled 10 minutes before that time, even when the resulting alert is before the adhan. Set a prayer location first. Open the app every few days to renew the rolling six-day schedule. iOS controls whether notification sound can play. The bundled sound is a licensed, edited 28-second Makkah recording, with source and credit in Third Party Notices.
- Quran Listen links to the publisher’s selected Sherif Mostafa recitations. These open in a browser and require a connection. This release includes no Sherif Mostafa audio or timecodes. The two existing verse-level streams and independent Quran reading, listening and bookmark storage remain available.
- The offline model adds a repetition penalty strips a generic closing when the model also produced a specific reply, and retries rejected or repeated output once. The retry uses a modified prompt. The app surfaces repeated failure and keeps the message available for retry. Model questions and memories stay local. The knowledge corpus remains Quran-only.
- Home rotates a small selection of verified Pickthall passages inside the existing encouragement card. The AI shortcut and first-launch flow were present in the recovered source.
- Together provides an in-app invitation to join after an accepted, explicitly shared practice check-in and optional coffee, dinner and walk proposal ideas. The partner must accept a proposal. This does not read private prayer logs or generate remote push alerts.

## Device checks and delivery status

Test the adhan alert with the app in the background and the phone locked. Set a known mosque offset and check the expected delivery time, then switch alerts off and confirm pending alerts are removed. Open Quran Listen and test the Sherif Mostafa publisher link.

Test the AI in airplane mode with Wi-Fi off. Try “Hi”, “Feeling down”, “Quran 94:5” and follow-ups. In Debug, check for generated tokens and a displayed response. Repeat on a standard 4 GB iPhone 13 and measure latency, memory and temperature. Validate dedication and walkthrough on a fresh install, normal relaunch, and reset.

Live Together pairing requires an authorized backend and a two-device run. The Worker was tested locally. Background partner push alerts and the separate Safari gift build remain pending. No service was deployed.

## Verification evidence

From the extracted checkpoint, 131 Swift package regression tests and 14 local Worker tests passed. A separate Linux run of the native bridge passed the real bundled-model integration test with sockets denied. Swift source parsing, project property-list parsing, C++ syntax checks, CP1 bundle verification, and archive integrity checks also passed. The Linux model test provides no iPhone latency or memory measurements. See `docs/evidence/adhan-companion-update/`.

## Offline recitation imports

On the iPhone, open **Quran → Listen → Find Sherif Mostafa MP3s**. Download a whole-surah recording to Files. Back in Deen Buddy, select its surah in **Surah to import**, then tap **Import MP3 from Files**. Imported MP3s appear under the **Imported MP3s** reciter and play from the app’s local copy without network access. Each file must be playable audio and at most 100 MB. The app trusts the surah you choose and does not attempt to identify the recording. Whole-surah imports have no ayah timestamps.

Imported files are shown in Privacy inventory and excluded from iCloud backup and from the payload of the JSON export. Remove each copy in Quran Listen or erase app data to delete all app copies. The original files in Files remain available. No publisher recordings are bundled. The built-in EveryAyah streams and publisher link remain optional internet features.

iPhone acceptance check: import a downloaded MP3, enable Airplane Mode and turn Wi-Fi off, then play and pause it in Listen. Force-quit, reopen, and confirm Continue Listening resumes. Check lock-screen playback, verify a missing or malformed recording gives an error, and remove the import. A physical iPhone run is pending.

This revision passed 133 Swift package regression tests from the extracted source. The existing offline AI inference evidence is from the preceding checkpoint. The iOS Files picker and AVPlayer still require a device run.
