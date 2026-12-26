# Deen Buddy V3 final source and validation

## Install

Open the included `DeenBuddy.xcodeproj` in Xcode 26 or later. Under Signing & Capabilities, choose your development team. Preserve the bundle identifier and team to upgrade an existing install and retain its local data. Select the connected, unlocked iPhone, enable Developer Mode if prompted, and press Run. The app targets iOS 17 or later. It ships with the existing Qwen3 GGUF, llama.cpp runtime, Quran corpus and index.

The prior source built and launched on an iPhone 15 Pro Max according to the device report. The revised application requires a new Xcode build and device test. The 4 GB iPhone 13 and 13 mini remain physical verification targets.

## Personal features and data boundaries

- In Moments → AI Companion, greetings, everyday messages, and emotional support use local inference without forcing a scripture search. Exact Quran references resolve through the bundled corpus. Unrelated prior citations do not carry forward from emotional messages. Known themes use curated verses and explicit Quran questions can use conservative FTS matching. Hadith, Tafsir, and standalone Islamic history remain outside the corpus.
- In Debug, the visible trace and Console category `OfflineCompanion` report intent, retrieval count, local model tokens, reply display, or a failure stage. Prompts, messages, saved memories, and generated text are outside diagnostics. A source-policy limitation is distinct from an inference failure. Failures appear in the UI.
- Chat and memory are stored separately with complete file protection and backup exclusion. Memory is off by default. Save facts explicitly from Memory or a message’s **Remember this…** action. Use the category and date to distinguish a Silver wellbeing update from a durable fact. Expired observations are excluded from prompts. Turn memory off or delete it without deleting conversation history. Earlier personalized replies are kept in chat but omitted from the next prompt’s generated-reply context, so an old answer cannot re-inject deleted memory.
- Quran reading location, bookmarks, and listening position have independent storage and upgrade handling. Listen streams only after an explicit playback action. **Continue Listening** restores the reciter, verse, scope, speed and valid in-file offset. Progress is checkpointed during playback, so an abrupt kill can lose the last few seconds. Changing reciters keeps the ayah and resets the offset to zero because recording durations vary.
- The audio catalog uses two publicly accessible male EveryAyah reciters, Al-Husary and Al-Minshawi. The package contains no recordings, downloadable cache or female catalog. No distribution license or suitable female catalog was verified. Offline Quran text and bookmarks remain available. Streaming reveals the requested recording path and network metadata to EveryAyah, while listening progress stays on-device. App audio is kept separate from Together and AI. [EveryAyah publisher](https://everyayah.com/).
- For You uses the existing preferred name and reflection themes. Its blank native mail draft is addressed only after tapping **Share an idea**. It includes a static subject, with no app data or attachments. The user sends the message through Apple Mail. If Mail cannot compose, the address can be copied.
- Together stays optional and the source ships with the server URL blank. Local pairing protocol and decline are tested with Worker/D1. Live Apple sign-in, universal links and two-device synchronization require separate configuration and testing. Nothing was deployed.

## Optional Together configuration

Use the Worker migration, environment bindings and auth instructions in [TogetherBackend](TogetherBackend/README.md). Keep service secrets out of app source. The existing D1 schema covers the new authenticated decline endpoint. Populate `DEEN_BUDDY_TOGETHER_URL` only with an authorized HTTPS backend and use the existing Sign in with Apple entitlement and team provisioning. Do not enable the endpoint on an unconfigured test device.

For Universal Links, set `DEEN_BUDDY_INVITATION_HOST` to a host you control, add `applinks:HOST` to the app’s Associated Domains entitlement, and host the customized [association template](Config/apple-app-site-association.example.json) at `/.well-known/apple-app-site-association`. Replace the team ID and bundle identifier with the actual values. The invitation token is a URL fragment, so an ordinary HTTP request to the landing page does not include it. Configure a static landing page at `/together/invite` that offers opening the installed app or using the manually shared code. Keep tokens out of analytics and server logs.

Use native ShareLink to send the invitation privately. Without the associated domain, both Debug builds can use the `deenbuddy-dev` link or the manual share/paste code. The manual code works for configured Release builds as well. Invitees review explicitly. After sign-in they can decline, which invalidates the unredeemed token, or accept, which starts independent verification on both devices. The sender can cancel. Confirm the same safety code over a trusted channel, then each person enables only the sharing categories they want. Both can disconnect. Foreground refresh and the existing outbox handle state changes. Declined or dismissed links are suppressed for the current app session and there are no automatic invitation prompts or resends.

## Test on the Mac and iPhones

```sh
xcodebuild -list -project DeenBuddy.xcodeproj
xcrun simctl list devices available
xcodebuild -project DeenBuddy.xcodeproj -scheme DeenBuddy \
  -configuration Debug -destination 'platform=iOS Simulator,id=<SIMULATOR_UDID>' \
  -resultBundlePath FinalComplete.xcresult test
```

Use the Linux instructions in [the prior offline handoff](FINAL_OFFLINE_AI_VALIDATION.md) for the socket-denied bundled-model test. The runner exercises multiple messages and native cancellation. Test evidence for this package is in `docs/evidence/final-complete/`.

1. On the iPhone 15 Pro Max and standard iPhone 13, turn on airplane mode and switch Wi-Fi off. Try “Hi”, “Assalamu alaikum”, “How are you?”, “Feeling down”, “Anxiety”, “Quran 94:5”, “Surah Al-Fatiha”, “Sabr” and a follow-up. Check the Debug trace reaches **Local model generated tokens** and **Reply displayed**. Verify the keyboard, scroll, cancel/retry, lock and deletion. Measure first-token latency, peak RAM, and thermal behavior on the 4 GB phone.
2. Keep AI offline while opening Memory. Dismiss a suggestion and confirm no record is created. Approve a stable Silver fact and a dated observation, toggle memory, relaunch, edit and delete. Check that unsupported Quran citations never appear on an ordinary emotional message.
3. Read several ayahs, bookmark one, switch modes, start recitation online, change speed, pause, then force quit. Relaunch and independently verify Continue Reading, Continue Listening and bookmarks. Exercise headphone removal, interruptions, background controls, a failed stream, and offline reading. No verse timing is inferred.
4. Tap the center, border, icon and text of the Home Qibla and Duas cards in both themes. Open For You with a preferred name, and verify that the email draft requires an explicit send and contains no attachment or app data.
5. With a separately authorized test Worker and two distinct signed-in devices, test share, deep-link or paste, decline, expiry, accept/replay, both safety confirmations, mutual category consent, offline retry, sync and disconnect. Repeat with no configured endpoint and confirm personal features work.

## Artwork and rollback

The asset-catalog audit found the shipped illustrations at 1,700–1,920 pixels tall and the app icon at 1,024 × 1,024. Some illustrations originate from enhanced exports. The rendering now clips the aspect-fill crop to its assigned frame and excludes decorative artwork from hit-testing. The existing illustration sources and the previous replacement birthday crop are retained because no sharper permitted original was verified. Recheck visual quality on the device at normal display size.

The original CP1 bundle is `Rollback/deen-buddy-cp1.bundle`. Its CP1 commit is `5ab623d587965ef15e0fc929650f5e9e4a6922b2`.
