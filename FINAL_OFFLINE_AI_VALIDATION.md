# Deen Buddy V3 offline AI handoff

## Install from Xcode

1. Unzip the package on a Mac and open `DeenBuddy.xcodeproj` with Xcode 26 or later. If the configuration changes, regenerate the project with XcodeGen 2.44.1 and `xcodegen generate`.
2. In the DeenBuddy target, select **Signing & Capabilities**, enable automatic signing, and choose your team. Keep the previous bundle identifier and signing team if upgrading an existing install with data you want to preserve.
3. Connect, unlock, and pair your iPhone. Enable Developer Mode if prompted. Select your iPhone 15 Pro Max as the destination and press Run.
4. Leave `DEEN_BUDDY_TOGETHER_URL` empty for the personal-only install. With airplane mode on and Wi-Fi off, open **Moments → AI Companion** and ask **What does the Quran say in 94:5?**. The app bundles the model, inference engine, and index. After installation, using the companion needs no model download, internet, account, API key, or terminal commands.

The iOS deployment target is 17. The physical-device baseline is the 4 GB iPhone 13 and 13 mini. App signing and installation require Xcode on a Mac. [Apple device-run instructions](https://developer.apple.com/documentation/xcode/running-your-app-on-simulated-or-physical-devices).

## Run the Xcode checks

```sh
xcodebuild -list -project DeenBuddy.xcodeproj
xcrun simctl list devices available
xcodebuild -project DeenBuddy.xcodeproj -scheme DeenBuddy \
  -configuration Debug -destination 'platform=iOS Simulator,id=<SIMULATOR_UDID>' \
  -resultBundlePath FinalOfflineAI.xcresult test
xcodebuild -project DeenBuddy.xcodeproj -scheme DeenBuddy \
  -configuration Release -destination 'generic/platform=iOS Simulator' build
```

Use a fresh result bundle path on repeat runs. The UI suite adds tests for both Home shortcuts and the companion response and deletion flow. Xcode builds, UI tests, and physical-device behavior are pending because the source verification environment runs Linux.

## Verify on iPhone

- Run on iPhone 13 and 13 mini, with radios off before first launch. Verify the birthday flow, 94:5 answer and verse card, a follow-up, a Reflection turn, cancellation and retry. Repeat on the iPhone 15 Pro Max. Check both Home shortcuts and their More equivalents.
- Profile ten successive responses on the iPhone 13 in Instruments. Record cold and warm first-response latency, per-turn time, peak memory and thermal state. Test app switching, locking mid-generation, delete-and-relaunch, and simulated memory pressure. The Linux measurement cannot establish battery, latency, or memory behavior on iPhone.
- Test Qibla with location denied, later granted, and with reduced accuracy. Test heading rotation and loss near magnetic interference. Confirm the numerical fallback and compare the bearing to a known reference.
- Check Dynamic Type, VoiceOver, and the birthday artwork on a mini and Pro Max. The birthday asset now uses a 1,130 × 1,920 crop of the matching enhanced Figma export in place of the previous 251 × 353 crop. The upstream enhancement does not establish native high-resolution detail.

## Knowledge and privacy

The index covers all 6,236 Quran verses. Search uses English translation or a chapter-and-verse reference. Quran cards resolve against the original packaged Arabic and English records. Generated prose is separate, model-authored citation patterns are rejected, and unsupported questions receive an explicit limitation. The model can still give weak or incorrect explanations. Hadith, Tafsir, and standalone history databases are absent. The Phase 3 For You preview remains.

Qwen3-0.6B Q4_K_M is loaded lazily with memory-mapped weights, a 1,536-token context, a 144-token output cap, and two CPU threads. Inference is off the main thread. Navigation away, backgrounding, device lock, or a memory warning releases the model. Chat records use complete iOS file protection and a backup-excluded directory. Users can delete chat independently or explicitly export a readable copy through Privacy & Data. The companion only reads its own chat and the bundled Quran, and has no journal, prayer, or Together data inputs.

The optional Together client uses its configured HTTPS Worker and the Worker uses Apple sign-in services. It is disabled by default and needs deployment plus live two-device verification for shared use. Quran and Duas publisher links open on user action. Core Location is an iOS service used with permission. Deen Buddy computes Prayer and Qibla locally, and reminders use local notifications. The app contains no AI service endpoint, credentials, or telemetry.

## Reproduce Linux real-model verification

Use Swift 6, Python 3, C++, and libseccomp. Download the llama.cpp b6800 Linux runtime and matching source listed in [Third-party notices](THIRD_PARTY_NOTICES.md). From the extracted package:

```sh
export LLAMA_SRC=/path/to/llama.cpp-b6800
export LLAMA_LIB=/path/to/llama-b6800-bin
export LD_LIBRARY_PATH="$LLAMA_LIB:${LD_LIBRARY_PATH:-}"
export GGML_BACKEND_PATH="$LLAMA_LIB/libggml-cpu-x64.so"
export DEEN_TEST_NATIVE_BRIDGE=/tmp/libDBCompanion.so
export DEEN_TEST_MODEL="$PWD/Models/Qwen3-0.6B-Q4_K_M.gguf"
export DEEN_TEST_INFERENCE_RUNNER="$PWD/Scripts/test-native-companion.py"

c++ -std=c++17 -O2 -fPIC -shared -I"$LLAMA_SRC/include" -I"$LLAMA_SRC/ggml/include" \
  DeenBuddy/Features/Companion/Native/CompanionBridge.cpp \
  -L"$LLAMA_LIB" -lllama -lggml -o "$DEEN_TEST_NATIVE_BRIDGE"
swift test --package-path Packages/DeenBuddyKit
(cd TogetherBackend && npm ci && npm test)
```

The integration test builds a prompt from retrieved Quran evidence, denies socket syscalls, checks recovery from a missing model and cancellation, and verifies generated text from the packaged weights. `python3 Scripts/build-companion-index.py` can regenerate the index during development.

## Roll back

```sh
git clone --branch cursor/checkpoint-1-native-foundation-7d18 \
  Rollback/deen-buddy-cp1.bundle deen-buddy-cp1
git -C deen-buddy-cp1 rev-parse HEAD
```

Expected CP1 hash `5ab623d587965ef15e0fc929650f5e9e4a6922b2`. The final package builds on Phase 3 `753f708d1e94e8c8b2e3cab7990c3f689509749c` and retains the earlier validation documents and baseline bundle.
