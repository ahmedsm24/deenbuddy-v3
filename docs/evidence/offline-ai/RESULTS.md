# Final source verification

The November 8 verification used the executable source, tests, resources and weights extracted from this archive. Every extracted payload entry matched the archived size and CRC before the evidence files were appended.

| Check | Result |
|---|---|
| Linux Swift 6.2.4 package | 122 executed, 122 passed, 0 failed, 0 skipped |
| Together Worker with local D1 | 12 executed, 12 passed, 0 failed, 0 skipped |
| Native local inference | The packaged Qwen model generated an explanation from Quran 94:5 with socket calls denied. The same test checked a missing model, cancellation, reset, and bounded generation. See the Swift log for Linux runtime and memory measurements. |
| Quran index | SQLite integrity check passed. 6,236 rows. |
| Xcode project generation | XcodeGen 2.44.1 generated the included project. The app target includes the model resource, C++ bridge, and embedded iOS framework. The Swift runtime type-checked against the bridge header on Linux. |
| CP1 rollback | The Git bundle matches the Phase 3 source bundle byte-for-byte and contains CP1 `5ab623d587965ef15e0fc929650f5e9e4a6922b2`. |
| Xcode build, simulator and device | Pending on a Mac and physical iPhones. This run could not establish device compatibility, latency, compass behavior, or memory pressure recovery. |

An earlier run used a truncated copy of the extracted model and failed at model initialization. The archived model matched the pinned upstream SHA-256. Re-extraction with SHA-256 verification corrected the staging file, and the complete test suite was rerun.
