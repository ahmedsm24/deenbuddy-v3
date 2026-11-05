# Architecture (Checkpoint 1)

This describes the code as it exists at Checkpoint 1. Later checkpoints will extend it.

## Two build units

1. **`DeenBuddyKit`** (`Packages/DeenBuddyKit`), a local Swift package in the Swift 6
   language mode with no third-party dependencies. It holds every piece of logic that
   does not need UIKit or SwiftUI, so it can be built and tested on Linux as well as
   in Xcode.
2. **`DeenBuddy`** (`DeenBuddy/`), the iOS 17+ SwiftUI app target, in the Swift 5
   language mode. It contains views only, plus the launch configuration.

`project.yml` (XcodeGen) defines the app target, the UI test target, the package
dependency, and one shared scheme whose test action runs the package tests and the UI
tests.

## Package contents

| Folder | Responsibility |
|---|---|
| `Data/` | The private and shared data domains, `DomainStore<Domain>` (one JSON file per record), the versioned record envelope, the data-category catalog, `SharedOutbound` (the only serializer meant for data leaving the device), and `DataControl.swift` (the record registry and the inventory, export, and delete-everything functions). See `DATA_MODEL.md`. |
| `Domain/Personalization/` | `NamePreference`, display-name validation, the greeting, `PersonalizationService`, and `Experience` with its private `ExperiencePreference`. |
| `Domain/Onboarding/` | `GiftAttribution` (the only source of the attribution text) and `BirthdayPresentationService` (show-once state). |
| `Domain/Excusals/` | `Excusal` and the private `ExcusalLog` for excused days and pauses. |
| `Domain/Together/` | Shared-habit, completion-event, pause-notice, challenge, encouragement, and ledger models; `LogicalDay`; the example dashboard snapshot. No pairing, sync, or streak calculation yet. |
| `Domain/Content/` | Original daily encouragement lines and Hijri date formatting. |
| `DesignSystem/` | Palette, text color roles with WCAG contrast math, and the artwork slot list. |
| `Navigation/` | Tabs and features, including which features are available or coming soon. |
| `App/AppModel.swift` | `@Observable`, main-actor app state: display name, whether the birthday presentation is pending, the selected tab, and the last storage error; also `eraseAllData()`, which nothing in the app calls yet. |

## App target contents

| Folder | Responsibility |
|---|---|
| `App/` | `DeenBuddyApp` (creates `LocalDataStack` and `AppModel`), `LaunchConfiguration` (the data root, and the Debug-only storage namespace for UI tests), `RootView` (birthday presentation or tabs), `MainTabView`. |
| `DesignSystem/` | SwiftUI colors and fonts built from the package tokens; cards, buttons, labels, the arch shape, and `ArtworkImage` with its placeholder (and, in Debug builds, optional slot labels). |
| `Features/Onboarding/` | The three-page birthday presentation. |
| `Features/Dashboard/` | Home and the All Features menu. |
| `Features/Settings/` | Settings, My Name, and the shared name picker. |
| `Features/Together/` | The Together shell. |
| `Features/Upcoming/` | The "coming soon" screen used by features planned for later checkpoints. |

## Data flow

```
DeenBuddyApp
  └─ LaunchConfiguration.current()          data root (Application Support/DeenBuddy)
  └─ LocalDataStack(rootDirectory:)         Private/ and Shared/ stores
  └─ AppModel(dataStack:)                   loads name + presentation state
       └─ .environment(model) → RootView → screens
```

Screens read `AppModel` from the environment and call its methods
(`completeBirthdayPresentation`, `updateNamePreference`). `AppModel` writes through the
package services. If a save fails, the change still applies in memory, the app keeps
working, and a banner explains what happened; if a stored file cannot be read, the
defaults are used and the file is left untouched.

## Navigation

A five-tab bar: Home, Prayer, Quran, Duas, Together. Home's top-left button opens the
All Features menu (every feature, including those coming soon, plus Settings); the
top-right button opens Settings. Features without a tab (Dhikr, Journal, For You,
Moments, Silver's Corner) open from Home's grid or the menu.

## Tests

| Layer | Location | Runs on |
|---|---|---|
| Package unit tests (XCTest) | `Packages/DeenBuddyKit/Tests` | Linux and macOS (`swift test`), and the Xcode scheme |
| Repository checks (asset catalog, Info.plist, attribution placement, no networking APIs, all storage through the data stack, every record type registered) | same, reading files from the repository | same |
| UI tests (XCUITest): flows, the screenshot walkthrough, and accessibility checks | `DeenBuddyUITests` | iOS Simulator only |

`docs/evidence/checkpoint-1/` holds the Linux runs: `linux-verification.log` (clean
clone, package build and tests, project generation, syntax parse of the app sources)
and `negative-checks.log` (deliberate mistakes that the compiler or the intended test
must reject). It also holds the Mac run, `mac-verification.log` (Xcode builds, the
package tests on macOS and in the Simulator, UI and accessibility tests, the Release
check), and the Simulator screenshots in `screenshots/`.

## Differences from the section 15 layout

`Domain/`, `Data/`, and model-level tests live in the package instead of top-level app
folders, so they can be tested without Xcode. Folders for features that do not exist
yet (`AI/`, `Security/`, `Sync/`, and most feature folders) are not created.
