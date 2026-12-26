# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this app is

Yeter is an **iOS SMS spam filter** for Turkish gambling and betting spam (see `wordlist.json` and `yeterMLData.json` for examples). The SwiftUI app is only a management UI; the filtering happens in a native **Message Filter Extension**, which the OS invokes for messages from unknown senders. There are no third-party dependencies.

It was a React Native app up to commit `aebaf56`. People update from that version in place, so keep the bundle id `com.ozkokdev.yeter`, the App Group and its keys, and the flag migration in `Onboarding.swift`.

## Commands

```bash
open ios/Yeter.xcodeproj    # scheme "Yeter"
./ios/SharedTests/run.sh       # Host tests for ios/Shared (seconds, no simulator)
xcodebuild test -project ios/Yeter.xcodeproj -scheme Yeter \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro'      # UI tests, about 2 minutes
./ml/run.sh                    # Generate data, train and evaluate the model (needs Node, no packages)
```

Add `-only-testing:YeterUITests/<Class>/<method>` to run one UI test. The minimum iOS version is 17.0 for every target. Keep the version and build number of the app and both extensions equal.

## Architecture: how the pieces connect

The decision logic lives once, in **`ios/Shared/`**, and is compiled into every target that needs it:

- `TextNormalizer` — the single text normalization (case, Turkish accents, look-alike and invisible characters, leetspeak, split letters). Keyword matching, the model and model training all use it. **Changing it means retraining the model.**
- `SpamEngine` — the whole decision, in order: allowed word → message like one the user marked safe → blocked word → message like one the user marked spam → ML model at `SpamModel.threshold`. Words of up to 4 characters match whole words only, so `bet` does not hit "sohbet"; longer words match anywhere. `bahis` does not count inside "yasa dışı bahis", which banks and the police use in warnings.
- `SpamModel` — the bundled classifier and its threshold. Tuned by `ml/`; change them together.
- `SharedStore` — the App Group `UserDefaults` (`group.com.ozkokdev.yeter.appgroup`): `words`, `allowWords`, `offeredWords` and `retiredWords` (published words already handled), and `reportedSpam` (messages the user labelled, `[{text, label}]`, at most 500; the key name is historical).
- `WordList` — adding, removing and searching the two word lists, and `apply`, which merges a published list: each word is added or dropped once, so the user's own edits stay. `PublishedWords` validates `wordlist.json`.
- `BlockCounters` — junked-message totals, never content. See the restriction below.

**The filter extension cannot write to the App Group on a device.** iOS drops the writes silently; reads work, and the simulator allows both, which is misleading. Never design a feature that needs data from the filter extension. The counters are written to a shared keychain item as an open experiment (not yet confirmed on a device), so a total of 0 means "unknown" and the UI must not present it as a fact.

Who uses what:

- **`MessageFilterExtension`** — a thin `ILMessageFilterQueryHandling` shell over `SpamEngine`. Runs for SMS/MMS from unknown senders. No network path.
- **`ReportExtension`** — `ILClassificationUIExtension` for "Report Junk". Saves the message text as a spam sample and returns `.none`: there is no report destination, nothing leaves the device. The user enables it under Settings → Phone → SMS/Call Reporting. Not yet confirmed on a device.
- **`Yeter`** — the SwiftUI app: edits the lists, tests messages, collects the messages people teach it and explains the setup.

**`wordlist.json`** (repository root) is the published word list. The app carries a copy and downloads the one on `main` at most once a day (`Model/WordListDownload.swift`: when the app opens, and by background app refresh, whose timing iOS decides). Pushing it changes users' filters without a review, and its address is fixed in installed versions: see README before editing or moving it. `AppStore.init` applies the bundled copy first; it must be the first list call the app makes. A list the user emptied stays empty.

Each bundle has its own `PrivacyInfo.xcprivacy`; update it when code starts using another required-reason API.

### ML model
`YeterML.mlmodel` is trained by `ml/` from synthetic messages plus `yeterMLData.json` (real, hand-labelled). See `ml/README.md` for the evaluation and its limits. Messages users taught can be exported from the Tester screen as JSON in the same format.

### SwiftUI app structure
- `Model/AppStore.swift` — the one `@Observable` store: lists, taught messages, counters. Views never touch `SharedStore`. Classification runs in the `Filter` actor, off the main thread.
- `Model/Onboarding.swift` — reads the React Native "welcome shown" flag once, so people who update skip the introduction.
- `Views/` — `HomeView`, `StatusCard` (stays above the list and folds into a slim bar while it is scrolled; on iOS 17 it is the first list section), `TesterView`, `WelcomeView`, `SetupPicture` (the setup screens, drawn). System components and semantic colours only.
- Strings are in `Localizable.xcstrings` (English and Turkish). Add both languages.
- `ios/Yeter` and `ios/YeterUITests` are synchronized folders: new files join the target on their own. Files in `ios/Shared` must be added to each target by hand.
- UI tests pass `--reset-store` to start from a fresh install and set `WORDLIST_URL`, so they never use the network; the code behind both exists only in Debug builds.
