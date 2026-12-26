# Final completion test evidence

November 8, 2026. Tests ran on the source and assets extracted from this ZIP. All extracted payload files matched the archive by byte count and CRC. The evidence files were appended after verification.

| Check | Actual result |
|---|---|
| Linux Swift package, Swift 6.2.4 | 127 executed, 127 passed, zero failures and skips. |
| Together Worker and local D1 | 13 executed, 13 passed, zero failures and skips. |
| Bundled model and llama.cpp | Actual output for Quran 94:5, “Hi” and “Feeling down” with socket syscalls blocked. The same test verified missing-model failure, cancellation and reset. See the Swift log for aggregate Linux time and peak RSS. |
| Audio endpoint spot check | Downloaded and decoded sample MP3s for Al-Husary 001001 and Al-Minshawi 114006. Both returned audio/mpeg. Durations were 5.128 s and 5.076 s respectively. No recording is included in this ZIP. |
| SwiftUI and project inputs | XcodeGen 2.44.1 generated the supplied project. Swift parsed app and UI-test sources. The Swift runtime type-checked against the C bridge. |
| Integrity | Original CP1 bundle unchanged from the previous source. The same Qwen GGUF matches upstream SHA-256. Offline index has 6,236 verses. |
| Xcode, Simulator, iPhone | No revised Xcode build or UI/device test was run here. Prior iPhone 15 Pro Max install is user-reported for the previous release. On-device inference trace, audio interruption and background playback, lock behavior, artwork appearance, and the 4 GB baseline remain device gates. |
| Together deployment | No deployment. Live Apple sign-in, associated domains and two-device pairing remain unverified. |

The first exact-package compile caught ambiguous type inference in the memory-history prompt array. The source now explicitly types it as a string array. The corrected ZIP was checked and the full suite reran from its extracted code.
