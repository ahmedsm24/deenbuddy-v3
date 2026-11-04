# Deen Buddy

A native SwiftUI iPhone app: a birthday gift built for Hamna Tameez to support her
personal relationship with her deen and, only if she chooses, to grow alongside one
partner through shared habits and streaks.

**Status: Checkpoint 1 (native foundation and visual identity), awaiting review.**
The app target has not yet been compiled or run; see [`docs/HANDOFF.md`](docs/HANDOFF.md)
for exactly what is verified and what is not.

## Repository layout

| Path | Contents |
|---|---|
| `Packages/DeenBuddyKit/` | Swift package with everything that does not need UIKit: data domains, persistence, data inventory, export, and erase, name personalization, birthday-presentation state, the experience choice, excused days, Together models, design tokens, navigation model, and `AppModel`. Builds and tests on macOS and Linux. |
| `DeenBuddy/` | SwiftUI app target: app entry, design-system views, feature screens, `Info.plist`, and the asset catalog. |
| `DeenBuddyUITests/` | XCUITest target, including a screenshot walkthrough of the Checkpoint 1 screens. |
| `project.yml` | XcodeGen spec. The Xcode project is generated from it and is not committed. |
| `docs/` | Handoff, architecture, data model, UI spec, decision log, and the Linux verification logs in `docs/evidence/`. |

## Run the package tests (macOS or Linux)

Requires a Swift 6.0 or newer toolchain.

```sh
cd Packages/DeenBuddyKit
swift test
```

## Build and run the app (macOS with Xcode 16 or newer)

```sh
brew install xcodegen
xcodegen generate
open DeenBuddy.xcodeproj
```

Choose the `DeenBuddy` scheme and an iPhone simulator running iOS 17 or later. The
`DeenBuddy` scheme's test action runs both the package tests and the UI tests.
Command-line equivalents, including screenshot export, are in `docs/HANDOFF.md`.

Debug builds accept two launch arguments:

- `-DeenBuddyStorageNamespace <name>` stores data in an isolated temporary folder
  (used by the UI tests to start from a first launch).
- `-DeenBuddyShowAssetSlots YES` labels each empty artwork slot with its name.

## Artwork

The Deen Buddy artwork pack has not been added yet. Each image slot in
`DeenBuddy/Resources/Assets.xcassets/Artwork/` is empty and the app draws a soft
gradient in its place. Drag an image onto a slot in Xcode's asset editor to fill it;
no code changes are needed. The slot list is in `docs/UI_SPEC.md`.
