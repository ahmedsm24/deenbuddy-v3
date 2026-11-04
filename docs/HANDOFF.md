# Checkpoint 1 handoff

For the independent Checkpoint 1 review, following the handoff contract in section 17
of the V3 directive. It describes only what exists in this repository and only results
that were actually produced.

**Summary.** The logic layer, the Swift package `DeenBuddyKit`, builds with no
warnings and passes all 95 of its tests on Linux, and eight deliberate mistakes were
each rejected by the compiler or by the intended test. The SwiftUI app and its UI
tests have **never been compiled, run, or screenshotted**: Checkpoint 1 was written on
Linux with no Xcode, no iOS Simulator, and no CI that offers macOS. The artwork pack
and the six-screen reference were not supplied. Checkpoint 1 is therefore not ready
for visual review; the remaining work is listed under "Mac verification tasks".

## Status labels

| Label | Meaning in this document |
|---|---|
| VERIFIED | Executed, with the output recorded in `docs/evidence/checkpoint-1/`. |
| IMPLEMENTED | The code exists but has not been executed where it matters. All SwiftUI code is at most IMPLEMENTED. |
| PARTIAL | Part of the requirement is done; the missing part is named. |
| BLOCKED | Cannot be done without the named input or tool. |
| NOT STARTED | No work done. |

## 1. Repository identity

A new project. Its `main` branch holds a single empty commit,
`d14dce7931cdecaafbbd35f351617938a5e9739a` ("Initialize project"). Identify the source
under review by the commit hashes below rather than by repository name.

## 2. Branch

`cursor/checkpoint-1-native-foundation-7d18`, branched from `main` at `d14dce7`, and
not merged. No pull request exists yet: the project's hosting does not accept pull
requests until it has a permanent repository, so review the branch directly
(`git diff d14dce7 <branch head>`).

## 3. Source version

The implementation commit is **`10924e10e602ec85284847c44cac6c2966dae218`**: the last
commit that changes code, tests, assets, or project files. All evidence below was
produced from it. Later commits on the branch change only documentation and evidence
logs, which this command confirms by printing nothing:

```sh
git diff --stat 10924e1 HEAD -- . ':(exclude)docs' ':(exclude)README.md'
```

## 4. Working-tree status

Clean when handed off (`git status --porcelain` printed nothing after the last
commit). Both evidence logs start from a fresh clone of the implementation commit,
also clean. `DeenBuddy.xcodeproj/` is generated from `project.yml` and ignored by Git,
as are build products and result bundles (`.gitignore`).

## 5. Files changed

87 files, all new (`git diff --stat d14dce7 HEAD`).

| Area | Files | Contents |
|---|---|---|
| Repository root | 3 | `README.md`, `.gitignore`, `project.yml` (XcodeGen spec) |
| `Packages/DeenBuddyKit/` | 43 | `Package.swift`; 28 source files in `App/`, `Data/`, `DesignSystem/`, `Domain/`, and `Navigation/`; 14 test files |
| `DeenBuddy/` (app target) | 33 | 18 Swift files in `App/`, `DesignSystem/`, and `Features/`; `Resources/Info.plist`; 14 asset-catalog `Contents.json` files (nine empty artwork slots, AppIcon, AccentColor, LaunchBackground, and two folder files) |
| `DeenBuddyUITests/` | 1 | UI tests, including the screenshot walkthrough |
| `docs/` | 7 | This file, `ARCHITECTURE.md`, `DATA_MODEL.md`, `UI_SPEC.md`, `DECISION_LOG.md`, and two evidence logs |

Commits, oldest first:

| Commit | Change |
|---|---|
| `2d25337` | The `DeenBuddyKit` package and the first SwiftUI sources |
| `54de7c5` | Home, Together, Settings, and upcoming-feature screens; asset catalog; UI tests; XcodeGen spec |
| `489196a` | Full-size tap targets for Skip, Dismiss, and the prayer strip |
| `dbaec32` | Artwork slot labels compiled out of Release builds |
| `68d1655` | README, documentation, and the first Linux evidence logs |
| `27a1c8b` | Approved decisions: excused days and pauses, the five experiences' shared model, data inventory, export, and erase; the Debug replay of the introduction removed |
| `b970653` | Settings privacy text changed to "No account, no ads, and no analytics" |
| `10924e1` | Home's privacy footnote changed to match |
| later | Documentation and evidence logs only |

## 6. Dependency changes

None. There are no third-party packages and no `Package.resolved`. The sources import
only SwiftUI, UIKit, Foundation, Observation, `os`, and XCTest.

Tools: a Swift 6.0 or newer toolchain for the package (VERIFIED with 6.4.2 on Linux),
Xcode 16 or newer for the app (not tried), and XcodeGen to generate the Xcode project
(VERIFIED with 2.46.0 on Linux).

## 7 to 10. Build and test commands and results

### On Linux: VERIFIED

Ubuntu 24.04.5 LTS on x86_64, Swift 6.4.2, XcodeGen 2.46.0 built from source. The
complete, unedited output is in `docs/evidence/checkpoint-1/linux-verification.log`.

| Command, from a fresh clone at `10924e1` | Result |
|---|---|
| `cd Packages/DeenBuddyKit && swift build --build-tests` | `Build complete!`, exit 0, no warnings |
| `swift test` | 95 tests, 0 failures, exit 0 |
| `xcodegen generate --spec project.yml`, from the repository root | `Created project`, exit 0. The generated project puts the asset catalog in the app's resources and does not copy `Info.plist`; it targets iOS 17.0, has both bundle identifiers, and its scheme's test action holds `DeenBuddyKitTests` and `DeenBuddyUITests`. |
| `swiftc -parse` on the 19 app and UI-test files | Exit 0. Syntax only, with no type checking and no iOS SDK, so this does not show that the app compiles. |

Tests per suite:

| Suite | Tests | Covers |
|---|---|---|
| `AppModelTests` | 8 | First launch, name choice across relaunch, failed saves, corrupted files, erasing all data |
| `AssetCatalogTests` | 8 | Artwork slots match the code, no stray files, palette colors, `Info.plist` light appearance and no permission requests |
| `AttributionPlacementTests` | 4 | The creator's name is written only in `GiftAttribution.swift`, only the birthday presentation shows the attribution, and no resource contains it |
| `BirthdayPresentationTests` | 6 | The exact two attribution lines; shown on a fresh install; never shown again once finished or skipped, even if its record is corrupted or unreadable |
| `ContentAndNavigationTests` | 5 | Daily encouragement with no religious citations, Hijri dates for known Umm al-Qura dates, tabs and feature routing |
| `DataControlTests` | 5 | Every record type is registered; inventory, export, and deleting everything; no storage outside the data stack |
| `DataDomainSeparationTests` | 8 | Separate directories, declared categories, envelope checks, outbound serialization, the section 8 catalog |
| `DesignTokenTests` | 4 | Palette values and WCAG contrast of the text colors |
| `DomainStoreTests` | 12 | File format, round trips, corrupted, unreadable, renamed, and newer-version files, failed writes |
| `ExcusalTests` | 7 | Excusals stay private, pause notices carry no reason, prayer excusals produce nothing shareable, validation |
| `ExperienceTests` | 3 | The five experiences and their private preference |
| `NetworkAccessTests` | 1 | No networking APIs or URLs in the app or package sources |
| `PersonalizationTests` | 10 | Name defaults, normalization, validation, greeting, persistence |
| `TogetherModelTests` | 14 | Logical days across time zones and daylight saving, completion-event fields, habits, challenges, encouragement, ledger round trip, the example snapshot |

Negative checks, in `docs/evidence/checkpoint-1/negative-checks.log`: each step made one
deliberate mistake in a fresh clone. Every mistake was rejected, and after all were
reverted the 95 tests passed again.

| # | Deliberate mistake | Rejected by |
|---|---|---|
| 1 | Saving a private record in the shared store, a shared record in the private store, and passing a private record to `SharedOutbound` | The compiler, with one error per line |
| 2 | The creator's name in `SettingsView.swift` | `AttributionPlacementTests` |
| 3 | `URLSession` in an app source file | `NetworkAccessTests` |
| 4 | An unreferenced image in an artwork slot | `AssetCatalogTests` |
| 5 | `ExcusalLog` missing from the record registry | `DataControlTests` (3 failures) |
| 6 | Prayer excusals producing a partner notice | `ExcusalTests` (3 failures) |
| 7 | `@AppStorage` in an app source file | `DataControlTests` |
| 8 | Erasing data in a way that would show the attribution again | `AppModelTests` (4 failures) |

Both logs were produced by throwaway shell scripts, not kept in the repository, that
ran exactly the commands shown in the logs.

### On a Mac: NOT RUN

No Mac was available. The commands are under "Mac verification tasks".

There is no CI. Origin's CI documentation describes Linux container jobs and does not
mention macOS runners or Xcode, so it could not build the app (decision 23 in
`DECISION_LOG.md`).

## 11. Simulator screenshots

None. BLOCKED: no Xcode or simulator was available.

`testCaptureCheckpointScreenshots` in `DeenBuddyUITests` walks through the app and
attaches 13 screenshots to the test result: `01-birthday-gift`, `02-birthday-welcome`,
`03-birthday-name`, `04-home`, `05-home-scrolled`, `06-all-features-menu`,
`07-settings`, `08-my-name`, `09-together`, `10-together-invite-info`,
`11-together-example`, `12-together-sharing-boundary`, and `13-prayer-coming-soon`.

## 12. Implemented features

### Checkpoint 1 items (section 16)

| # | Item | Status | Evidence and gaps |
|---|---|---|---|
| 1 | Repository foundation | PARTIAL | Package build, package tests, and project generation VERIFIED on Linux. Not shown: that the generated project builds in Xcode. |
| 2 | Native SwiftUI application | IMPLEMENTED | 18 Swift files (views and app setup), never compiled. |
| 3 | Navigation | IMPLEMENTED | Five tabs, the All Features menu, and Settings. The tab and feature model is VERIFIED (`ContentAndNavigationTests`); the views are not. |
| 4 | Design system | IMPLEMENTED | Tokens and contrast VERIFIED (`DesignTokenTests`); the SwiftUI components have never been rendered. |
| 5 | Asset catalog | IMPLEMENTED | Structure VERIFIED (`AssetCatalogTests`) and included in the generated project; never compiled by Xcode. |
| 6 | Generated artwork integration | BLOCKED | The artwork pack was not supplied. Nine named, empty slots draw a gradient placeholder; filling a slot needs no code change. |
| 7 | Figma-inspired component structure | PARTIAL | Only the cover image of the Figma community page was publicly viewable, and Home follows its structure (mapping in `UI_SPEC.md`). The six-screen reference was not supplied. No visual comparison has been possible. |
| 8 | One-time birthday presentation | IMPLEMENTED | Show-once logic, the exact two-line attribution, and where it may appear are VERIFIED by package tests. The screens and the UI test `testBirthdayPresentationAppearsOnlyOnce` have never run. |
| 9 | Name personalization | IMPLEMENTED | Model, validation, and persistence VERIFIED (`PersonalizationTests`, `AppModelTests`); the name picker and its two UI tests have never run. |
| 10 | Home Dashboard | IMPLEMENTED | Never compiled. The greeting and Hijri date logic are VERIFIED in the package. |
| 11 | Initial Together interface shell | IMPLEMENTED | Shared-domain models VERIFIED (`TogetherModelTests`, `ExcusalTests`); the screen has never been compiled. |
| 12 | Test foundation | PARTIAL | The 95 package tests VERIFIED on Linux. The 4 UI tests and the scheme's test action IMPLEMENTED, never run. |
| | Run simulator | BLOCKED | No macOS, Xcode, or simulator. |
| | Capture screenshots | BLOCKED | Same. |
| | Produce build evidence | PARTIAL | Linux evidence only; the app has not been built. |

### Section 21 checklist

| # | Step | Status |
|---|---|---|
| 1 | Inspect the repository | Done: it held only the empty initial commit. |
| 2 | Inspect available Xcode tools | Done: none available. Linux, with no `xcodebuild` and no simulator; no macOS CI. |
| 3 | Inspect the supplied artwork ZIP | BLOCKED: not supplied. |
| 4 | Inspect the selected Figma reference | PARTIAL: only the cover image was publicly viewable. |
| 5 | Determine the minimum viable native project configuration | Done: decisions 1 to 5 in `DECISION_LOG.md`. |
| 6 | Create the SwiftUI application foundation | IMPLEMENTED |
| 7 | Implement the one-time birthday presentation | IMPLEMENTED; its logic VERIFIED |
| 8 | Implement the design system | IMPLEMENTED; its tokens VERIFIED |
| 9 | Build the Home Dashboard | IMPLEMENTED |
| 10 | Create the initial Together interface shell | IMPLEMENTED |
| 11 | Run the application | BLOCKED |
| 12 | Capture simulator screenshots | BLOCKED |
| 13 | Execute available tests | VERIFIED for the package tests and negative checks; the UI tests are BLOCKED |
| 14 | Package Checkpoint 1 evidence | PARTIAL: this file and the Linux logs, without an app build or screenshots |

### Approved decisions folded into Checkpoint 1

Ahmed's decisions of November 4, 2026 are quoted in `DECISION_LOG.md`, each with how it
is handled. Checkpoint 1 adds only the model-level parts below; their screens belong
to Checkpoints 2 and 3.

| Decision | Checkpoint 1 work | Status |
|---|---|---|
| 1. Five experiences sharing one model | `Experience` and a private `ExperiencePreference` record | VERIFIED in the package; no screen yet |
| 3. Private excused days and pauses | A private `ExcusalLog`; a shared `HabitPauseNotice` with no field for a reason; two new data categories | VERIFIED in the package; no screen yet |
| 4. Hijri date and Qibla | The Hijri date on Home, with its limits documented; Qibla NOT STARTED (Checkpoint 2) | Hijri formatting VERIFIED on Linux; the Home display IMPLEMENTED |
| 8 and 13. Data protection, backup, export, deletion, and her full control | File protection per domain; backups kept; inventory, export, delete everything, and `eraseAllData()` | Package functions VERIFIED; the iOS file-protection code has never been compiled; no screen yet |
| 12. The exact two-line attribution, shown once | Tests for the text and where it appears; the Debug replay removed; erasing data keeps the presentation recorded | VERIFIED in the package; the screen IMPLEMENTED |

Nothing was deployed or distributed (decision 14).

## 13. Known defects

1. **No artwork.** Every image slot shows a gradient placeholder and the app icon set
   is empty, so an installed build would have a blank icon.
2. **Erasing can repeat the attribution if a second write fails.** `eraseAllData()`
   deletes everything and then records the birthday presentation again. If that
   second write fails (for example on a full disk), the next launch shows the
   presentation again; the failure is reported in the storage banner. Nothing in the
   app calls `eraseAllData()` yet.
3. **Storage fallback is silent.** If Application Support cannot be created at launch,
   the app uses a temporary folder and only writes a log line, so changes may not
   survive a relaunch and Hamna is not told.
4. **Unreviewed copy.** The seven daily encouragement lines are original text that has
   not been through the human content review required before release (approved
   decision 6).
5. **Hijri date limits.** Umm al-Qura can differ by a day from local moon sighting,
   there is no adjustment setting, and month names are the system's ("Jumada I").
6. **Not installable on an iPhone yet.** The bundle identifier is a placeholder and no
   signing team is set.

## 14. Unverified assumptions

1. The app and UI-test sources compile with Xcode 16 or newer against the iOS 17 SDK
   or later. Only a syntax parse has been done.
2. The package behaves on Apple platforms as it does on Linux. Foundation differs
   between them (file attributes, calendars, date formatting), the package tests have
   run only on Linux, and the iOS-only file-protection code in `DomainStore.swift` has
   never been compiled.
3. Files get the intended Data Protection classes. This needs checking on a physical
   iPhone.
4. The scheme's test action can run the package tests in the iOS Simulator, including
   the tests that read repository files through `#filePath`. If not, `swift test` on
   the Mac still runs them on macOS.
5. The Hijri date reads on iOS as the Linux sample in `UI_SPEC.md` does.
6. Built with the iOS 26 SDK or later, system bars, sheets, and controls are expected
   to take the Liquid Glass styling, which nobody has seen with this palette. The app
   does not set Apple's temporary opt-out key, `UIDesignRequiresCompatibility` (its
   name and effect are not verified here); whether to set it is a visual-review
   decision.
7. `xcrun xcresulttool export attachments` (Xcode 16 or newer) exports the screenshot
   attachments. If not, they can be saved from the test report in Xcode.
8. Dynamic Type, VoiceOver labels, Reduce Motion, and 44-point targets behave as
   described in `UI_SPEC.md`.
9. Release builds compile out the Debug-only launch arguments. No Release build has
   been made.
10. The UI tests wait with fixed pauses and assume the first navigation-bar button is
    Back; they may need adjusting on the first run.
11. The Figma structure was inferred from its cover image alone.

## 15. Security implications

- **No network access.** The sources contain no networking APIs or URLs
  (`NetworkAccessTests`), the app has no entitlements, and `Info.plist` requests no
  permissions (`AssetCatalogTests`). Nothing is sent anywhere.
- **Private and shared data are isolated** by five independent layers, described in
  `DATA_MODEL.md`; the compile-time layer is shown by negative check 1. Nothing is
  shared yet: there is no pairing or sync, and nothing calls `SharedOutbound`.
- **Excused days.** The only type a partner could receive has no field for a reason,
  so a reason cannot be sent by mistake, and prayer excusals produce nothing
  shareable.
- **Data at rest.** Private files use complete protection and shared files protection
  until first unlock (not verified on a device). App data is included in iPhone
  backups; iCloud Backup is end-to-end encrypted only with Advanced Data Protection
  turned on (decision 22).
- **Export.** The export document contains everything, private notes included, and is
  unprotected once it leaves the app. The Checkpoint 2 screen that offers it must say
  so.
- **No creator access.** The attribution exists only in `GiftAttribution.swift` and
  appears only in the birthday presentation. There is no account, analytics, or remote
  configuration, and no code path for the creator.
- **Debug-only launch arguments** change the data root (for UI tests) and label
  artwork slots. Release builds compile them out (unverified until a Release build).
- **Not written yet:** the privacy threat model and security requirements documents
  (below), which belong with pairing and sync in Checkpoint 3.

## 16. Next planned checkpoint

1. Finish Checkpoint 1 on a Mac with the tasks below.
2. Astra reviews Checkpoint 1 at the commit those tasks end on.
3. Then Checkpoint 2, the personal Islamic experience: NOT STARTED. It also carries the
   approved-decision work deferred to it: the five experience screens, the Privacy &
   Data Control Center, prayer excusals, and Qibla.

## Mac verification tasks

For the worker with Xcode. Save each step's output in `docs/evidence/checkpoint-1/`,
and change a status in this file only for what was actually observed. `<iPhone>` below
stands for an available iPhone simulator running iOS 17 or later.

1. **Record the environment:** `git rev-parse HEAD`, `sw_vers`, `xcodebuild -version`,
   and `xcrun simctl list devices available`.
2. **Generate the project:** `brew install xcodegen` if needed, then `xcodegen generate`
   from the repository root.
3. **Debug build:**
   `xcodebuild -project DeenBuddy.xcodeproj -scheme DeenBuddy -destination 'platform=iOS Simulator,name=<iPhone>' build`.
   Record every error and warning. A fix is a code change: commit it separately, list
   it in this file, and run `swift test` again.
4. **Package tests on macOS:** `cd Packages/DeenBuddyKit && swift test`. Expect 95
   tests and 0 failures, as on Linux.
5. **Scheme tests:**
   `xcodebuild -project DeenBuddy.xcodeproj -scheme DeenBuddy -destination 'platform=iOS Simulator,name=<iPhone>' -resultBundlePath build/Checkpoint1.xcresult test`.
   This should run the package tests in the simulator, which also compiles the iOS
   file-protection code, and the 4 UI tests: 99 tests and 0 failures.
6. **Screenshots:**
   `xcrun xcresulttool export attachments --path build/Checkpoint1.xcresult --output-path build/screenshots`.
   Check that all 13 named screenshots exist and each shows the intended screen, then
   commit them to `docs/evidence/checkpoint-1/screenshots/`.
7. **Release build:**
   `xcodebuild -project DeenBuddy.xcodeproj -scheme DeenBuddy -configuration Release -destination 'generic/platform=iOS Simulator' -derivedDataPath build/DerivedData build`.
   Then confirm the Debug-only code is absent: `strings` on
   `build/DerivedData/Build/Products/Release-iphonesimulator/DeenBuddy.app/DeenBuddy`
   should find neither `DeenBuddyStorageNamespace` nor `DeenBuddyShowAssetSlots`.
8. **Behavior:** the presentation appears on first launch and never again after Skip
   or Begin, including after relaunch; nothing in the app shows it again; the chosen
   name persists across relaunch; Settings and Home's footnote say "no ads" and "no
   analytics", and Settings has no Developer section; the Together boundary card
   lists "Days a shared habit is paused, never why" and "Excused days and your reasons
   for any pause"; the Prayer screen mentions Qibla and excused days; Home's Hijri
   date matches a published Umm al-Qura calendar for that day.
9. **Visual review** against the Figma cover and sections 4.3 and 4.4: text contrast
   over the placeholders, the greeting card overlapping the hero, the gold outlines,
   how the Liquid Glass bars look with the palette, and, once artwork is in, cropping.
10. **Accessibility:** an Accessibility Inspector audit of each screen; the largest
    accessibility text size (Home's grid should become one column); VoiceOver through
    the birthday presentation; Reduce Motion (cross-fades, and the attribution appears
    without fading).
11. **Later, on a physical iPhone once a signing team is set:** install, confirm in the
    debugger that files in `Private/` report complete protection and files in `Shared/`
    complete-until-first-authentication, and repeat the show-once check.
12. **When the artwork pack arrives:** fill the nine slots in the asset catalog (no code
    change), add the app icon, check cropping, and retake the screenshots.

## Needed from Ahmed

- The Deen Buddy artwork pack and its contact sheet (section 4.2).
- The six-screen reference, and exports of the selected Figma screens; only the
  community page's cover image was publicly viewable.
- Later, to install on Hamna's iPhone: an Apple Developer team and the final bundle
  identifier.

## Section 15 documents not created

NOT STARTED: `PRODUCT_SPEC.md`, `PARTNER_PROTOCOL.md`, `SYNC_DESIGN.md`,
`AI_MODEL_EVALUATION.md`, `PRIVACY_THREAT_MODEL.md`, `SECURITY_REQUIREMENTS.md`,
`ACCEPTANCE_CRITERIA.md`, and `RELEASE_READINESS.md`. Section 15 asks that documents
describe actual implementation, and none of these has an implementation to describe
yet. Under approved decision 9 they will be merged where they overlap when they are
written. Where `ARCHITECTURE.md` departs from the section 15 folder layout, it says so.
