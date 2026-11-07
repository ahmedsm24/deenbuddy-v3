# Deen Buddy V3 — Astra engineer takeover (Checkpoint 1)

**Purpose:** Independent review and continuation from the CP1 native foundation baseline.  
**Baseline:** branch `cursor/checkpoint-1-native-foundation-7d18` at commit `5ab623d587965ef15e0fc929650f5e9e4a6922b2` (HEAD matches; working tree clean at packaging time).

**Authoritative detail:** [`docs/HANDOFF.md`](docs/HANDOFF.md) — this file summarizes how to open, build, test, and what is real vs stub.

---

## 1. Repository state (frozen at handoff)

| Field | Value |
|---|---|
| Repo root | `/Users/ahmed/deen-buddy` (or your unpack path) |
| Branch | `cursor/checkpoint-1-native-foundation-7d18` |
| HEAD | `5ab623d587965ef15e0fc929650f5e9e4a6922b2` |
| `main` | `d14dce7931cdecaafbbd35f351617938a5e9739a` (empty seed commit) |
| Implementation tip (last code commit) | `f0a1960` — docs-only commits after; `git diff --stat f0a1960 HEAD -- . ':(exclude)docs' ':(exclude)README.md'` is empty |
| Uncommitted at zip time | None (`git status` clean) |
| Optional provenance | `deen-buddy-cp1.bundle` — `git bundle` of CP1 branch ancestry |

### Toolchain on packaging Mac (Nov 7, 2026)

```text
$ xcodebuild -version
Xcode 27.2
Build version 27B52

$ swift --version
Apple Swift version 6.4.2 (swiftlang-6.4.2.1.9 clang-2100.4.1.1)
Target: arm64-apple-macosx26.0

$ xcodegen --version
Version: 2.45.4
(installed via Homebrew: /opt/homebrew/bin/xcodegen)
```

### Dependencies

- **No third-party Swift packages** — no `Package.resolved` (and `.gitignore` excludes it if one appears).
- Imports: SwiftUI, UIKit, Foundation, Observation, `os`, XCTest only.
- **XcodeGen** required to generate `DeenBuddy.xcodeproj/` (not committed).

---

## 2. Open in Xcode

```sh
cd <repo-root>
brew install xcodegen   # if missing; verified 2.45.4
xcodegen generate
open DeenBuddy.xcodeproj
```

In Xcode: scheme **DeenBuddy**, destination **iPhone 17** (or any iPhone simulator on **iOS 17+**). CP1 evidence used iPhone 17 on iOS 27.2, UDID `1C58A5DA-B988-4889-A768-D687AC9A4252` — use `id=` if two runtimes share the same version name.

---

## 3. Build (simulator)

**Debug** (from repo root, after `xcodegen generate`):

```sh
xcodebuild -project DeenBuddy.xcodeproj -scheme DeenBuddy \
  -destination 'platform=iOS Simulator,id=1C58A5DA-B988-4889-A768-D687AC9A4252' \
  -derivedDataPath build/DerivedDataDebug build
```

Or by name:

```sh
xcodebuild -project DeenBuddy.xcodeproj -scheme DeenBuddy \
  -destination 'platform=iOS Simulator,name=iPhone 17' build
```

**Release** (generic simulator):

```sh
xcodebuild -project DeenBuddy.xcodeproj -scheme DeenBuddy -configuration Release \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath build/DerivedData build
```

**Run in Simulator:** Product → Run in Xcode, or add `-destination` and rely on install from build (Xcode Run is the usual path).

Debug launch arguments (see `README.md`):

- `-DeenBuddyStorageNamespace <name>` — isolated temp data (UI tests).
- `-DeenBuddyShowAssetSlots YES` — labels empty artwork slots (Debug only; stripped in Release).

---

## 4. Tests

### Package tests (macOS or Linux; no iOS SDK)

```sh
cd Packages/DeenBuddyKit
swift test
```

Expect **95 tests, 0 failures** (verified on Linux, macOS, and via scheme on Simulator).

### Full scheme (package + UI; needs Simulator)

```sh
xcodegen generate
xcodebuild -project DeenBuddy.xcodeproj -scheme DeenBuddy \
  -destination 'platform=iOS Simulator,id=1C58A5DA-B988-4889-A768-D687AC9A4252' \
  -resultBundlePath build/Checkpoint1.xcresult test
```

Expect **101 tests, 0 failures** (95 package + 6 UI) at CP1 evidence commit chain.

**Export UI-test screenshots** from result bundle:

```sh
xcrun xcresulttool export attachments --path build/Checkpoint1.xcresult \
  --output-path build/screenshots
```

Compare with committed reference PNGs in `docs/evidence/checkpoint-1/screenshots/` (20 files).

### Release sanity (Debug-only symbols stripped)

```sh
strings build/DerivedData/Build/Products/Release-iphonesimulator/DeenBuddy.app/DeenBuddy \
  | grep -E 'DeenBuddyStorageNamespace|DeenBuddyShowAssetSlots'
```

Expect **no output** (verified in `docs/HANDOFF.md`).

---

## 5. Implemented vs stub / incomplete

| Area | Status | Notes |
|---|---|---|
| SwiftUI app shell, tabs, navigation | **Verified** | Builds and runs in Simulator |
| One-time birthday presentation + attribution | **Verified** | Exact two lines; show once; no replay in UI |
| Name personalization (intro + Settings) | **Verified** | UI + package tests |
| Home dashboard (Hijri date, encouragement, hero) | **Verified** | Hijri: Umm al-Qura; limits in HANDOFF §13 |
| Together shell + sharing-boundary copy | **Verified** | No pairing/sync yet |
| Prayer / Quran / Duas / Silver's Corner | **Coming soon** | Screenshots 13–16 |
| Settings, My Name, All Features menu | **Verified** | |
| Five experiences (model) | **Package only** | No dedicated experience screens yet |
| Private excusals / habit pause (model) | **Package only** | No UI yet |
| Qibla | **Not started** | Checkpoint 2 |
| CloudKit / sync / pairing | **Not started** | Checkpoint 3 |
| Privacy & Data Control Center UI | **Not started** | Export/erase exist in package |
| AI features | **Not started** | On-device only when built |
| App icon | **Empty** | Asset catalog AppIcon set has no images |
| Artwork in slots | **Partial** | Pack art in 9 slots; low resolution; 3 pack files missing |
| Section 15 security/product docs | **Not started** | Listed in HANDOFF § end |

Label key: **Verified** = executed with evidence in `docs/evidence/checkpoint-1/`; **Partial** / **Not started** per `docs/HANDOFF.md`.

---

## 6. Known bugs and open items

From `docs/HANDOFF.md` §13 (do not treat as fixed without new evidence):

1. Artwork incomplete / low resolution; 3 pack files missing; no app icon.
2. `eraseAllData()` — failed re-write of birthday state can show attribution again (no UI calls erase yet).
3. Silent storage fallback to temp directory if Application Support unavailable.
4. Daily encouragement copy not content-reviewed.
5. Hijri date limitations (sighting vs Umm al-Qura, no adjustment).
6. Not installable on physical iPhone (placeholder bundle ID, no signing team).
7. Xcode contrast audit vs measured pixels — needs human review.
8. Tap loss ~2s after leaving introduction (mitigated in UI test with wait; root cause unknown).
9. VoiceOver and Reduce Motion not manually observed in Simulator.

---

## 7. Persistence and security boundaries

- **No network** — enforced by `NetworkAccessTests`.
- **Private vs shared stores** — separate directories and types; see `docs/DATA_MODEL.md` and `docs/ARCHITECTURE.md`.
- **Excusal privacy** — no reason field on shareable types; prayer excusals produce nothing shareable.
- **File protection** — complete (private) / until first unlock (shared); iOS code compiles in Simulator tests; **not verified on device**.
- **Export** — full data dump is unprotected once exported; UI warning deferred to Checkpoint 2.
- **No creator backdoor** — attribution only in birthday flow; `AttributionPlacementTests`.
- **Debug launch args** — compiled out of Release (verified with `strings`).

Approved product decisions: Project store `docs/approved-decisions.md` (also mirrored in `docs/DECISION_LOG.md`).

---

## 8. Signing placeholders

From `project.yml`:

- App: `PRODUCT_BUNDLE_IDENTIFIER: com.ahmedabdulnaoman.deenbuddy`
- UI tests: `com.ahmedabdulnaoman.deenbuddy.uitests`
- **No `DEVELOPMENT_TEAM`** set — configure in Xcode or `project.yml` before device install or distribution.

Do not deploy or distribute without Ahmed's authorization (approved decision 14).

---

## 9. Remaining V3 work (after CP1 review)

1. Astra independent review at this baseline (you).
2. **Checkpoint 2** (not started): personal Islamic experience screens, Privacy & Data Control Center, prayer excusals UI, Qibla, five experience surfaces, higher-res artwork / icon.
3. **Checkpoint 3**: sync design implementation, pairing, security docs (`PRIVACY_THREAT_MODEL.md`, etc.).

Do not advance to Checkpoint 2 without Ahmed's authorization (`docs/approved-decisions.md`).

---

## 10. Documentation map

| File | Role |
|---|---|
| `docs/HANDOFF.md` | CP1 contract, commands, defects, evidence |
| `docs/ARCHITECTURE.md` | Layers and targets |
| `docs/DATA_MODEL.md` | Stores, record types, protection |
| `docs/UI_SPEC.md` | Screens, tokens, artwork slot map |
| `docs/DECISION_LOG.md` | Engineering decisions + approved decisions |
| `docs/evidence/checkpoint-1/*.log` | Linux + Mac verification logs |
| `docs/evidence/checkpoint-1/screenshots/` | 20 reference Simulator PNGs |
| `Design/ArtworkPack/` | Source artwork pack (not app-bundled) |
| `README.md` | Quick start |

`DESIGN_HANDOFF.md` and `CURSOR_FRONTEND_HANDOFF.md` — **not present** in this repo at CP1.

---

## 11. Layout (source)

```text
Packages/DeenBuddyKit/   # SPM library + 95 unit tests
DeenBuddy/               # SwiftUI app + Assets.xcassets
DeenBuddyUITests/        # UI + screenshot + accessibility tests
project.yml              # XcodeGen
Design/ArtworkPack/      # Delivered artwork reference
docs/                    # Specs + evidence
```

`DeenBuddy.xcodeproj/` is **generated** — regenerate with XcodeGen; not in git.

---

## 12. Handoff zip verification (packaging run)

See `exports/EXPORT_INSTRUCTIONS.md` and `DeenBuddy_V3_Full_Source_Handoff.sha256` for archive checksum and extract-and-build result recorded at packaging time.

---

## 13. Commands run for this takeover package (Nov 7, 2026)

Recorded on the packaging Mac (`sw_vers`: macOS 26.6.2, arm64):

```sh
cd /Users/ahmed/deen-buddy
git rev-parse HEAD
git status
git branch -a
xcodebuild -version
swift --version
xcodegen --version
```

Extract verification (fresh tree under `/tmp`, Nov 7, 2026):

```sh
rm -rf /tmp/deen-buddy-handoff-verify
mkdir -p /tmp/deen-buddy-handoff-verify
cd /tmp/deen-buddy-handoff-verify
unzip -q /path/to/exports/DeenBuddy_V3_Full_Source_Handoff.zip
xcodegen generate
xcodebuild -project DeenBuddy.xcodeproj -scheme DeenBuddy \
  -destination 'platform=iOS Simulator,id=1C58A5DA-B988-4889-A768-D687AC9A4252' \
  -derivedDataPath /tmp/deen-buddy-handoff-verify/DerivedData build
```

**Result: PASS** — `BUILD SUCCEEDED` (Debug, iPhone 17 Simulator). Full scheme tests were not re-run during packaging.

---

*Checkpoint 1 remains at `5ab623d` until Ahmed explicitly requests a new handoff revision.*
