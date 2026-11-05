# Checkpoint 1 handoff

For the independent Checkpoint 1 review, following the handoff contract in section 17
of the V3 directive. It describes only what exists in this repository and only results
that were actually produced.

**Summary.** Checkpoint 1 was written on Linux and then finished on Ahmed's Mac
(Xcode 27.2, iPhone 17 Simulator on iOS 27.2) on November 5, 2026. The app builds in
Debug and Release with no compiler warnings, and all 101 scheme tests pass in the
Simulator: the 95 package tests and 6 UI tests, two of them new accessibility tests.
The package tests also pass on macOS and, as before, on Linux. The Mac work made one
compile fix (package tests on macOS) and one UI-test timing fix, filled the nine
artwork slots from the artwork pack Ahmed supplied during the run, and fixed what the
visual and accessibility review found. Twenty Simulator screenshots are committed.
Still open: the artwork is low resolution and three of its files were not supplied,
there is no app icon, the six-screen reference was never supplied, VoiceOver and
Reduce Motion were not observed, and nothing has run on a physical iPhone.

## Status labels

| Label | Meaning in this document |
|---|---|
| VERIFIED | Executed, with the output recorded in `docs/evidence/checkpoint-1/`. |
| IMPLEMENTED | The code exists but has not been executed where it matters. |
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

The implementation commit is **`f0a1960`**: the last commit that changes code, tests,
assets, or project files. The Mac evidence was produced from `dde0485` (tests) and
`ee1bb82` (builds), the last commit that changes app code. `f0a1960` differs from
`dde0485` only by one comment line in a UI test, apart from documentation (`git diff dde0485 f0a1960 -- . ':(exclude)docs' ':(exclude)README.md'`). Later
commits change only documentation and evidence, which this command confirms by
printing nothing:

```sh
git diff --stat f0a1960 HEAD -- . ':(exclude)docs' ':(exclude)README.md'
```

The Linux evidence was produced from `10924e1`, before the Mac work.

## 4. Working-tree status

Clean when handed off (`git status --porcelain` printed nothing after the last
commit). The Linux logs start from a fresh clone of `10924e1`. The Mac runs used
Ahmed's checkout, with `git status --porcelain -- . ':(exclude)docs'` printing nothing
before the final runs. `DeenBuddy.xcodeproj/` is generated from `project.yml` and ignored by Git,
as are build products and result bundles (`.gitignore`).

## 5. Files changed

139 files, all new (`git diff --stat d14dce7 HEAD`).

| Area | Files | Contents |
|---|---|---|
| Repository root | 3 | `README.md`, `.gitignore`, `project.yml` (XcodeGen spec) |
| `Packages/DeenBuddyKit/` | 43 | `Package.swift`; 28 source files in `App/`, `Data/`, `DesignSystem/`, `Domain/`, and `Navigation/`; 14 test files |
| `DeenBuddy/` (app target) | 42 | 18 Swift files in `App/`, `DesignSystem/`, and `Features/`; `Resources/Info.plist`; 14 asset-catalog `Contents.json` files (nine artwork slots, AppIcon, AccentColor, LaunchBackground, and two folder files); nine artwork PNGs |
| `DeenBuddyUITests/` | 2 | UI tests with the screenshot walkthrough; accessibility tests |
| `Design/ArtworkPack/` | 21 | The supplied pack: 17 PNGs, the contact sheet, `manifest.json`, and `README.txt`, plus the Together crop taken from the contact sheet |
| `docs/` | 28 | This file, `ARCHITECTURE.md`, `DATA_MODEL.md`, `UI_SPEC.md`, `DECISION_LOG.md`, three evidence logs, and 20 screenshots |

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
| `0ae3069`, `f401003` | Documentation and Linux evidence only |
| `fec8fe6` | **Mac compile fix:** the package tests qualify `RGBColor` as `DeenBuddyKit.RGBColor`; on macOS XCTest also imports QuickDraw's `RGBColor`, so `AssetCatalogTests.swift:79` was ambiguous |
| `679a4e5` | **Mac test fix:** the custom-name UI test waits for Home and for each sheet; its Settings tap, about two seconds after Skip, had opened nothing (known defect 8) |
| `9f650f1` | The supplied artwork pack under `Design/ArtworkPack/` and one image in each of the nine slots |
| `28dd5c1` | Per-slot crop focus; taller Together art on Home; content softened under Home's status bar |
| `b2b6569` | Gift page centered vertically; disabled primary buttons as a soft plum tint instead of grey |
| `1bc82ef` | Quran, Duas, and Silver's Corner added to the screenshot walkthrough |
| `eee060c` | Accessibility fixes: prayer chips reflow at large text sizes, icon buttons grow with text, Settings footer contrast, page dots announced by the primary button |
| `ee1bb82`, `dde0485` | Accessibility UI tests |
| `f0a1960` | A UI-test comment reworded (no behavior change) |
| later | Documentation, Mac evidence log, and screenshots only |

## 6. Dependency changes

None. There are no third-party packages and no `Package.resolved`. The sources import
only SwiftUI, UIKit, Foundation, Observation, `os`, and XCTest.

Tools: a Swift 6.0 or newer toolchain for the package (VERIFIED with 6.4.2 on Linux
and with Xcode 27.2's toolchain on macOS), Xcode 16 or newer for the app (VERIFIED with
Xcode 27.2 only), and XcodeGen to generate the Xcode project (VERIFIED with 2.46.0 on
Linux and 2.45.4 from Homebrew on macOS).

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

### On a Mac: VERIFIED

macOS 26.6.2 on Apple Silicon, Xcode 27.2 (27B52), XcodeGen 2.45.4, the iPhone 17
simulator on iOS 27.2 (`1C58A5DA-B988-4889-A768-D687AC9A4252`; there are two iOS 27.2
runtime groups, so the destination uses the id). The output is in
`docs/evidence/checkpoint-1/mac-verification.log`.

| Command | Result |
|---|---|
| `xcodegen generate` | `Created project`, exit 0 |
| `xcodebuild -project DeenBuddy.xcodeproj -scheme DeenBuddy -destination 'platform=iOS Simulator,id=<iPhone 17>' -derivedDataPath build/DerivedDataDebug build` | `BUILD SUCCEEDED` on the first try at `f401003` and again from clean at `ee1bb82`. No compiler errors or warnings; the only warning line is Xcode's "Metadata extraction skipped, no AppIntents.framework dependency found". |
| `cd Packages/DeenBuddyKit && swift test` | At `f401003`: build failed, `'RGBColor' is ambiguous` (fixed in `fec8fe6`). At `ee1bb82`: 95 tests, 0 failures. |
| `xcodebuild ... -resultBundlePath build/Checkpoint1.xcresult test` | At `fec8fe6`: 95 package tests passed, 3 of 4 UI tests passed; `testCustomNameFromSettingsUpdatesGreeting` failed (fixed in `679a4e5`). At `dde0485`: **101 tests, 0 failures**: 95 package tests in the Simulator (which also compiles the iOS file-protection code) and 6 UI tests. |
| `xcrun xcresulttool export attachments --path build/Checkpoint1.xcresult --output-path build/screenshots` | Exit 0. Files are exported under UUID names; `manifest.json` maps them to the attachment names, which is how they were renamed. |
| `xcodebuild ... -configuration Release -destination 'generic/platform=iOS Simulator' -derivedDataPath build/DerivedData build` | `BUILD SUCCEEDED`, no compiler warnings. `strings` on the Release binary finds neither `DeenBuddyStorageNamespace` nor `DeenBuddyShowAssetSlots`; the Debug build's `DeenBuddy.debug.dylib` contains both. |

There is no CI. Origin's CI documentation describes Linux container jobs and does not
mention macOS runners or Xcode, so it could not build the app (decision 23 in
`DECISION_LOG.md`).

## 11. Simulator screenshots

VERIFIED. Twenty PNGs, 1206 by 2622 pixels, from the final result bundle (`dde0485`),
in `docs/evidence/checkpoint-1/screenshots/`. Each was checked to show its screen.

- `testCaptureCheckpointScreenshots`: `01-birthday-gift`, `02-birthday-welcome`,
  `03-birthday-name`, `04-home`, `05-home-scrolled`, `06-all-features-menu`,
  `07-settings`, `08-my-name`, `09-together`, `10-together-invite-info`,
  `11-together-example`, `12-together-sharing-boundary`, `13-prayer-coming-soon`, and,
  added on the Mac to show the artwork, `14-quran-coming-soon`, `15-duas-coming-soon`,
  and `16-silvers-corner-coming-soon`.
- `testHomeAtTheLargestAccessibilityTextSize` (Accessibility XXXL):
  `17a-largest-text-birthday-gift`, `17b-largest-text-birthday-name`,
  `18-largest-text-home`, and `19-largest-text-home-spaces`.

### Visual review (section 4.4)

The gift, welcome, and name pages, Home, Together, Settings, and My Name were
screenshotted, compared with section 4.3, the Figma cover, and the artwork pack,
corrected, and screenshotted again over three rounds (placeholders, then artwork, then
fixes). What changed:

- The nine slots now show the pack's art instead of gradients.
- The Together hearts were cut off at the top (Together tab) and almost entirely
  (Home's 120-point card), and the Quran header showed only blank parchment; each slot
  now has a crop focus, and Home's Together art is 160 points tall.
- Scrolled Home content ran into the status bar ("Your spaces" over the clock); it now
  fades under it (iOS 26 and later).
- Disabled Save and Begin were a muddy grey-plum with grey text; they are now a faint
  plum tint with plum text.
- The gift page sat high with a large empty band below; it is now centered.

Judged fine and left alone: the greeting card overlapping the hero, the gold outlines,
and the Liquid Glass tab bar, sheets, and toolbar buttons, which read as soft ivory with
this palette. Limits: the comparison could use only the Figma cover (the six-screen
reference was never supplied), and the art looks soft up close because the source
images are small (known defect 1).

## 12. Implemented features

### Checkpoint 1 items (section 16)

| # | Item | Status | Evidence and gaps |
|---|---|---|---|
| 1 | Repository foundation | VERIFIED | Package build and tests on Linux and macOS, project generation, and Debug and Release Xcode builds. |
| 2 | Native SwiftUI application | VERIFIED | Builds with no compiler warnings and runs in the iPhone 17 Simulator (iOS 27.2). Not yet run on a physical iPhone. |
| 3 | Navigation | VERIFIED | The UI tests move through the tabs, the All Features menu (including Silver's Corner), Settings, My Name, and the Together invitation sheet; screenshots 04 to 16. |
| 4 | Design system | VERIFIED | Rendered in every screenshot; tokens pinned by `DesignTokenTests`; rendered secondary text measures 4.6 to 5.0:1. The audit's contrast findings still need a person (known defect 7). |
| 5 | Asset catalog | VERIFIED | Compiled by Xcode into the app; structure checked by `AssetCatalogTests`. The AppIcon set is empty. |
| 6 | Generated artwork integration | PARTIAL | All nine slots show pack art, cropped by a per-slot focus (screenshots 01, 04, 09, 13 to 16). Missing: three pack files (Together is cropped from the contact sheet instead), images large enough to stay sharp, and an app icon. |
| 7 | Figma-inspired component structure | PARTIAL | Home follows the Figma cover's structure (mapping in `UI_SPEC.md`) and was compared with it. The six-screen reference was not supplied, and the Figma page still shows only its cover. |
| 8 | One-time birthday presentation | VERIFIED | UI tests: shown on first launch, and gone after Skip or Begin, including after relaunch. Package tests cover the exact attribution and where it may appear. No replay option exists (screenshots 06 and 07). |
| 9 | Name personalization | VERIFIED | UI tests: the full name chosen in the introduction greets and survives relaunch; a custom name saved in Settings updates the greeting. |
| 10 | Home Dashboard | VERIFIED | Screenshots 04, 05, 18, and 19. The Hijri date matches the official Umm al-Qura calendar. |
| 11 | Initial Together interface shell | VERIFIED | Screenshots 09 to 12, including the sharing-boundary lines from approved decision 3. |
| 12 | Test foundation | VERIFIED | 95 package tests on Linux, on macOS, and in the iOS Simulator; 6 UI tests, all passing through the scheme's test action. |
| | Run simulator | VERIFIED | iPhone 17, iOS 27.2. |
| | Capture screenshots | VERIFIED | 20 screenshots (section 11). |
| | Produce build evidence | VERIFIED | Linux and Mac logs in `docs/evidence/checkpoint-1/`. |

### Section 21 checklist

| # | Step | Status |
|---|---|---|
| 1 | Inspect the repository | Done: it held only the empty initial commit. |
| 2 | Inspect available Xcode tools | Done: none on Linux; on the Mac, Xcode 27.2 with iOS 18.5 and 27.2 simulators. |
| 3 | Inspect the supplied artwork ZIP | Done for what was supplied: 17 of 20 crops, inspected for size and edges (`UI_SPEC.md`). |
| 4 | Inspect the selected Figma reference | PARTIAL: only the cover image is publicly viewable (checked again on the Mac). |
| 5 | Determine the minimum viable native project configuration | Done: decisions 1 to 5 in `DECISION_LOG.md`. |
| 6 | Create the SwiftUI application foundation | VERIFIED |
| 7 | Implement the one-time birthday presentation | VERIFIED |
| 8 | Implement the design system | VERIFIED |
| 9 | Build the Home Dashboard | VERIFIED |
| 10 | Create the initial Together interface shell | VERIFIED |
| 11 | Run the application | VERIFIED in the Simulator |
| 12 | Capture simulator screenshots | VERIFIED |
| 13 | Execute available tests | VERIFIED: package tests, negative checks (Linux), UI tests, and accessibility tests |
| 14 | Package Checkpoint 1 evidence | VERIFIED: this file, the Linux and Mac logs, and the screenshots |

### Approved decisions folded into Checkpoint 1

Ahmed's decisions of November 4, 2026 are quoted in `DECISION_LOG.md`, each with how it
is handled. Checkpoint 1 adds only the model-level parts below; their screens belong
to Checkpoints 2 and 3.

| Decision | Checkpoint 1 work | Status |
|---|---|---|
| 1. Five experiences sharing one model | `Experience` and a private `ExperiencePreference` record | VERIFIED in the package; no screen yet |
| 3. Private excused days and pauses | A private `ExcusalLog`; a shared `HabitPauseNotice` with no field for a reason; two new data categories | VERIFIED in the package; no screen yet |
| 4. Hijri date and Qibla | The Hijri date on Home, with its limits documented; Qibla NOT STARTED (Checkpoint 2) | Hijri date VERIFIED on Home against the official Umm al-Qura table |
| 8 and 13. Data protection, backup, export, deletion, and her full control | File protection per domain; backups kept; inventory, export, delete everything, and `eraseAllData()` | Package functions VERIFIED; the iOS file-protection code compiles and its package tests pass in the Simulator, but the protection classes need a physical iPhone; no screen yet |
| 11. Figma structure with the supplied artwork | Pack art in all nine slots, Home on the Figma cover's structure | PARTIAL (checklist items 6 and 7) |
| 12. The exact two-line attribution, shown once | Tests for the text and where it appears; the Debug replay removed; erasing data keeps the presentation recorded | VERIFIED in the package and by UI tests |

Nothing was deployed or distributed (decision 14).

## 13. Known defects

1. **Artwork is incomplete and low resolution.** The pack's crops are 154 to 281
   pixels wide and are enlarged up to about five times on screen, so they look soft
   up close; the Together hearts, cropped from the contact sheet, are the softest.
   `silver_cat_awake`, `silver_cat_window`, and `together_pink_hearts` were not
   supplied as files. The app icon set is empty, so an installed build would have a
   blank icon.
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
7. **Contrast findings need a person.** Xcode's accessibility audit reports contrast
   failures for secondary and body text on several screens. Measured from the
   rendered pixels, the flagged text is 4.6 to 8.3:1, so the audit's findings are at
   least partly wrong, but the secondary text's margin over 4.5:1 is thin.
   `AccessibilityUITests` logs these findings without failing.
8. **A tap soon after leaving the introduction can be lost.** In the custom-name UI
   test, a tap on Home's Settings button about two seconds after Skip opened nothing,
   in two separate runs. Waiting for Home to appear and then 0.8 seconds more made it
   reliable. The cause was not established; the cross-fade itself lasts 0.6 seconds.
9. **VoiceOver and Reduce Motion have not been observed.** The Simulator has no
   VoiceOver, and Reduce Motion was not switched on.

## 14. Unverified assumptions

Resolved on the Mac: the sources compile with Xcode 27.2 (only that version was
tried); the package tests pass on macOS and in the iOS Simulator, including the ones
that read repository files through `#filePath`; the Hijri date reads as expected; the
Liquid Glass styling was seen and kept (no opt-out key is set); `xcresulttool` exports
the screenshots; Dynamic Type at the largest size and 44-point targets were checked;
Release builds compile out the Debug-only arguments; and the UI tests run, after the
fix in `679a4e5`. Still assumed:

1. Files get the intended Data Protection classes. This needs a physical iPhone.
2. VoiceOver reads the screens as described in `UI_SPEC.md`, and Reduce Motion
   replaces the slides and the attribution's fade.
3. The app builds with Xcode 16 to 26, as `project.yml` and the package manifest
   allow. Only Xcode 27.2 was used.
4. The Figma structure, inferred from its cover image alone, is what Ahmed selected.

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
  artwork slots. Release builds compile them out (VERIFIED with `strings` on the
  Release binary).
- **Not written yet:** the privacy threat model and security requirements documents
  (below), which belong with pairing and sync in Checkpoint 3.

## 16. Next planned checkpoint

1. Checkpoint 1's Mac tasks are done, except those listed as open below.
2. Astra reviews Checkpoint 1 at the head of this branch.
3. Then Checkpoint 2, the personal Islamic experience: NOT STARTED. It also carries the
   approved-decision work deferred to it: the five experience screens, the Privacy &
   Data Control Center, prayer excusals, and Qibla.

## Mac verification tasks

Run on November 5, 2026 with Xcode 27.2 and the iPhone 17 simulator (iOS 27.2). The
output is in `docs/evidence/checkpoint-1/mac-verification.log`.

| # | Task | Status |
|---|---|---|
| 1 | Record the environment | VERIFIED |
| 2 | Generate the project (`brew install xcodegen`, `xcodegen generate`) | VERIFIED |
| 3 | Debug build | VERIFIED: no compiler errors or warnings; no app code needed fixing |
| 4 | Package tests on macOS | VERIFIED after the compile fix in `fec8fe6`: 95 tests, 0 failures |
| 5 | Scheme tests with a result bundle | VERIFIED after the test fix in `679a4e5`: 101 tests, 0 failures (95 package, 6 UI) |
| 6 | Export and commit the screenshots | VERIFIED: 20 in `docs/evidence/checkpoint-1/screenshots/` |
| 7 | Release build and `strings` check | VERIFIED |
| 8 | Behavior | VERIFIED: show-once after Skip and after Begin, including relaunch (UI tests); no replay option and no Developer section (06, 07); the chosen name persists (UI test); "no ads" and "no analytics" in Settings and Home's footnote (07, 05); both Together boundary lines (12); Qibla and excused days on Prayer (13); the Hijri date matches Umm al-Qura |
| 9 | Visual review | VERIFIED for the principal screens, against the Figma cover only (section 11) |
| 10 | Accessibility | PARTIAL: Xcode's audit (the checks Accessibility Inspector runs) on seven screens, with contrast left to a person; the largest text size VERIFIED; VoiceOver and Reduce Motion NOT RUN |
| 11 | Physical iPhone: install, file protection, show-once | BLOCKED: needs a signing team and the final bundle identifier |
| 12 | Artwork | PARTIAL: the slots are filled and the screenshots retaken; three pack files, sharper images, and the app icon are missing |

To repeat the runs (`<iPhone>` is an available iPhone simulator on iOS 17 or later; with
two runtimes of the same version, use `id=<UDID>` instead of `name=`):

```sh
xcodegen generate
xcodebuild -project DeenBuddy.xcodeproj -scheme DeenBuddy -destination 'platform=iOS Simulator,name=<iPhone>' build
(cd Packages/DeenBuddyKit && swift test)
xcodebuild -project DeenBuddy.xcodeproj -scheme DeenBuddy -destination 'platform=iOS Simulator,name=<iPhone>' -resultBundlePath build/Checkpoint1.xcresult test
xcrun xcresulttool export attachments --path build/Checkpoint1.xcresult --output-path build/screenshots
xcodebuild -project DeenBuddy.xcodeproj -scheme DeenBuddy -configuration Release -destination 'generic/platform=iOS Simulator' -derivedDataPath build/DerivedData build
strings build/DerivedData/Build/Products/Release-iphonesimulator/DeenBuddy.app/DeenBuddy | grep -E 'DeenBuddyStorageNamespace|DeenBuddyShowAssetSlots'
```

The exported files have UUID names; `build/screenshots/manifest.json` maps each to its
attachment name (`suggestedHumanReadableName`).

Still to do by hand: review contrast with Accessibility Inspector, walk through the
introduction with VoiceOver and with Reduce Motion on, and, once a signing team is
set, the device checks in task 11.

## Needed from Ahmed

- From the artwork pack: `silver_cat_awake.png`, `silver_cat_window.png`, and
  `together_pink_hearts.png`, which are in its manifest but were not supplied; ideally
  larger versions of the slot images (the pack's README suggests regenerating panels
  at target size); and an app icon.
- The six-screen reference, and exports of the selected Figma screens; only the
  community page's cover image is publicly viewable.
- Later, to install on Hamna's iPhone: an Apple Developer team and the final bundle
  identifier.

## Section 15 documents not created

NOT STARTED: `PRODUCT_SPEC.md`, `PARTNER_PROTOCOL.md`, `SYNC_DESIGN.md`,
`AI_MODEL_EVALUATION.md`, `PRIVACY_THREAT_MODEL.md`, `SECURITY_REQUIREMENTS.md`,
`ACCEPTANCE_CRITERIA.md`, and `RELEASE_READINESS.md`. Section 15 asks that documents
describe actual implementation, and none of these has an implementation to describe
yet. Under approved decision 9 they will be merged where they overlap when they are
written. Where `ARCHITECTURE.md` departs from the section 15 folder layout, it says so.
