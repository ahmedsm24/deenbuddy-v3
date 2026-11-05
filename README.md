# Deen Buddy

A native SwiftUI iPhone app: a birthday gift built for Hamna Tameez to support her
personal relationship with her deen and, only if she chooses, to grow alongside one
partner through shared habits and streaks.

**Status: Checkpoint 1 (native foundation and visual identity), awaiting review.**
The app builds with Xcode 27.2 and its tests pass in the iOS 27.2 Simulator; see
[`docs/HANDOFF.md`](docs/HANDOFF.md) for exactly what is verified and what is not.

## Repository layout

| Path | Contents |
|---|---|
| `Packages/DeenBuddyKit/` | Swift package with everything that does not need UIKit: data domains, persistence, data inventory, export, and erase, name personalization, birthday-presentation state, the experience choice, excused days, Together models, design tokens, navigation model, and `AppModel`. Builds and tests on macOS and Linux. |
| `DeenBuddy/` | SwiftUI app target: app entry, design-system views, feature screens, `Info.plist`, and the asset catalog. |
| `DeenBuddyUITests/` | XCUITest target, including a screenshot walkthrough of the Checkpoint 1 screens. |
| `project.yml` | XcodeGen spec. The Xcode project is generated from it and is not committed. |
| `Design/ArtworkPack/` | The supplied Deen Buddy artwork pack, kept as delivered (not bundled with the app). |
| `docs/` | Handoff, architecture, data model, UI spec, decision log, and the Linux and Mac verification logs and screenshots in `docs/evidence/`. |

## Run the package tests (macOS or Linux)

Requires a Swift 6.0 or newer toolchain.

```sh
cd Packages/DeenBuddyKit
swift test
```

## Build and run the app (macOS with Xcode 16 or newer; verified with Xcode 27.2)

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

Each of the nine image slots in `DeenBuddy/Resources/Assets.xcassets/Artwork/` holds one
image from the supplied pack in `Design/ArtworkPack/`; an empty slot would draw a soft
gradient instead. Replacing a slot's image needs no code change. The slot list, and
which pack image fills each slot, is in `docs/UI_SPEC.md`.
