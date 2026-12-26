# Deen Buddy V3 personal build

This snapshot includes the Phase 1 shell and safety changes and the Phase 2 personal experiences. Together still shows the disconnected preview. The AI destination still shows its availability notice.

## Functional personal features

- Offline Quran with all 114 chapters and 6,236 paired verse records, search, bookmarks, and a user-selected resume position. The Arabic and English source files are bundled verbatim. Attribution and content provenance are in the app and in `Packages/DeenBuddyKit/Sources/DeenBuddyKit/Resources/Quran/ATTRIBUTION.md`.
- Twelve Quranic supplication entries in four categories, with full verse context, Arabic, Pickthall English, verse references, and saved favorites. The broader hadith-based library and verified transliteration remain open. No unverified material is substituted.
- Prayer times use vendored Adhan Swift 1.5.0, seven methods, and two Asr conventions. Use foreground location or enter coordinates and choose a time zone manually. Private prayer check-ins, day excusals, and seven-day progress persist locally. At polar dates for which the calculator cannot produce a solar schedule, the app shows unavailable.
- Qibla provides a true-north bearing using saved or live coordinates. The live arrow is shown only with valid true heading and adequate sensor accuracy. Calibration is delegated to iOS. Simulator and unsupported-device paths can still show a numerical bearing.
- Dhikr offers three targets and persists count and completed sessions. Journal, Moments, and Silver memories support creation, editing, and deletion. They are kept in the private protected store. Silver’s Corner uses the supplied illustration. Photo imports, biometric journal locking, and care-specific reminders are outside this build.
- Privacy & Data displays the managed file inventory, exports after confirmation through the system file picker, and erases app-managed data while retaining the gift marker. Export is a readable JSON copy. Existing device backups and exported copies remain outside app erasure. Permission settings open the iPhone Settings app.
- A daily local reminder uses the chosen local time and asks for notification permission only when enabled. It contains no private activity data.

The Home prayer card needs a saved location before it can show calculated times. The app uses the iPhone time zone unless the user chooses another. Consult a local mosque when its timetable differs. Complete the project's human religious content review before distribution.

## Build and test

The original CP1 bundle is in `Rollback`. The commands in `PHASE_1_VALIDATION.md` also apply. For this build, use a new result-bundle path.

```sh
xcodebuild -version
xcodegen --version
xcrun simctl list devices available
swift test --package-path Packages/DeenBuddyKit
xcodegen generate --spec project.yml
mkdir -p build
xcodebuild -project DeenBuddy.xcodeproj -scheme DeenBuddy \
  -configuration Debug -destination 'platform=iOS Simulator,id=<SIMULATOR_UDID>' \
  -resultBundlePath build/Phase2.xcresult test
xcodebuild -project DeenBuddy.xcodeproj -scheme DeenBuddy \
  -configuration Release -destination 'generic/platform=iOS Simulator' build
```

Linux Swift package evidence is under `docs/evidence/phase-2`. It covers corpus completeness, private persistence, inventory/export rejection of external links, prayer reference cases, Qibla bearings, and Phase 1 regression tests. XcodeGen and Swift syntax parsing can be run on Linux. Xcode application compilation, simulator execution, physical-device permission prompts, notification delivery, compass calibration, file protection, RTL rendering, VoiceOver, and Reduce Motion must be validated on Apple hardware.
