# Third-party notices

| Component | Source and license |
|---|---|
| Qwen3-0.6B | Qwen Team. [Original model and Apache 2.0 license](https://huggingface.co/Qwen/Qwen3-0.6B). Unsloth quantized the included weights to Q4_K_M GGUF. [Pinned quantization release](https://huggingface.co/unsloth/Qwen3-0.6B-GGUF/tree/50968a4468ef4233ed78cd7c3de230dd1d61a56b). License text is in `Models/Qwen-APACHE-2.0.txt`. |
| llama.cpp and GGML | Copyright the ggml authors and contributors. [MIT, b6800 release](https://github.com/ggml-org/llama.cpp/releases/tag/b6800). The included XCFramework retains the original iOS device and simulator slices. Other platforms and symbol files were removed. See `Vendor/llama-LICENSE.txt`. |
| SQLite with FTS5 | SQLite 3.50.4, [public domain](https://sqlite.org/copyright.html). The C amalgamation and headers retain their original notices. FTS5 is enabled and loadable extensions are disabled. |
| Arabic Quran and metadata | Tanzil Project, Uthmani 1.1 and metadata 1.0, CC BY 3.0. The text is reproduced verbatim with the original notice. See `Packages/DeenBuddyKit/Sources/DeenBuddyKit/Resources/Quran/ATTRIBUTION.md`. |
| English Quran translation | Mohammed Marmaduke William Pickthall, 1930, public domain in the United States. The bundled Tanzil transcription is unaltered and used to build the FTS index. Review redistribution rights in intended storefronts before publishing. See the Quran attribution above. |
| Duas | Source notices accompany `DuaLibrary.swift` and the Duas screen. |
| Adhan Swift | [Batoul Apps](https://github.com/batoulapps/adhan-swift), MIT. See `Packages/DeenBuddyKit/Vendor/Adhan/LICENSE`. |
| Fonts | DM Sans, Playfair Display, and Noto Naskh Arabic, SIL Open Font License 1.1. See the individual notices in `DeenBuddy/Resources/Fonts/`. |
| Artwork | User-supplied artwork and Figma export. The revised birthday image is a crop of the supplied `home_03.webp` enhancement. Rights for public redistribution are outside this source handoff. |

The companion omits standalone Hadith, Tafsir, and Islamic history datasets because redistribution and source verification were not established. The NUR repository informed Quran-first retrieval and conservative handling of insufficient evidence. The app uses its own Swift and SQLite pipeline.

## Artifact provenance

- Q4_K_M GGUF is 396,705,472 bytes. SHA-256 `ac2d97712095a558e31573f62f466a3f9d93990898b0ec79d7c974c1780d524a`.
- llama.cpp b6800 commit `0398752dd450dfabdd1b9e289f6364c2600f6ab5`. Apple release archive SHA-256 `b2b3983f86f005d7109a0515527bfd3f20bb25f5e8b903a440487608d4d93774`.
- Linux release archive SHA-256 `1acbf4a98ef27642f09b121def84144dde77b773f1dd6bfd6f131a370c81f7cf`.
- SQLite amalgamation archive SHA-256 `1d3049dd0f830a025a53105fc79fd2ab9431aea99e137809d064d8ee8356b032`.

## Recitation

Quran Listen uses direct verse-level streams from [EveryAyah](https://everyayah.com/). The configured catalogs are `Husary_128kbps` and `Minshawy_Murattal_128kbps`. The source ZIP and app contain no recordings. Public playback endpoints were observed, and redistribution permission was not established. Confirm publisher terms before broader distribution.

## Makkah adhan notification sound

“Adhan, Great Mosque of Mecca – Jan 21, 2013,” by Seyfula Islam, [source and attribution](https://commons.wikimedia.org/wiki/File:Adhan,_Great_Mosque_of_Mecca_-_Jan_21,_2013.webm), [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/). The app uses an audio-only 28-second excerpt converted to mono PCM with a short fade.
