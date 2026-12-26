# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this app is

Yeter is an **iOS SMS spam filter**. It targets Turkish gambling/betting spam (see `src/constants/defaultList.js` and `yeterMLData.json` for examples). The React Native app is only a management UI for a user-editable blocklist of keywords; the actual message filtering happens entirely in a native iOS **Message Filter Extension** (`ios/MessageFilterExtension/`), which the OS invokes for messages from unknown senders. The Android target is the unmodified RN template — **the core feature is iOS-only** (it depends on Apple's `IdentityLookup` framework).

## Migration in progress: React Native → SwiftUI

Two apps share the bundle id `com.ozkokdev.yeter`, the App Group and both extensions, so either one updates the other in place:

- **`Yeter`** (`ios/Yeter/`, scheme `Yeter` in `yeterApp.xcodeproj`) — the SwiftUI app and the future. It uses `ios/Shared` directly and needs neither CocoaPods nor Metro.
- **`yeterApp`** — the React Native app described further down. It will be removed (JS, npm, Pods, `android/`) once the SwiftUI app has been checked on a device. Do not add features to it.

Ship only one of them, and archive the scheme you mean to ship.

## Commands

```bash
yarn install           # yarn.lock is the only lockfile
yarn start             # Start Metro bundler
yarn ios               # Build & run on iOS simulator
yarn android           # Android template (UI only — no filtering)
yarn lint              # ESLint (@react-native config)
yarn test              # Jest
yarn test src/screens/home   # One folder or file
yarn test:native       # Host tests for ios/Shared (seconds, no simulator)
yarn test:ui           # UI tests of the SwiftUI app (simulator, about 2 minutes)
./ml/run.sh            # Generate data, train and evaluate the model
```

iOS dependencies use CocoaPods 1.16.2 or later (`cd ios && pod install`, or `bundle exec pod install`); older versions cannot open the project format. The minimum iOS version is 17.0 for every target, and the Podfile raises all pods to it because Xcode 27 rejects the targets React Native 0.73 asks for. After editing native code, rebuild through Xcode or `yarn ios` — Metro only reloads JS.

## Architecture: how the pieces connect

The decision logic lives once, in **`ios/Shared/`**, and is compiled into every target that needs it:

- `TextNormalizer` — the single text normalization (case, Turkish accents, look-alike and invisible characters, leetspeak, split letters). Keyword matching, the model and model training all use it. **Changing it means retraining the model.**
- `SpamEngine` — the whole decision, in order: allowed word → message like one the user marked safe → blocked word → message like one the user marked spam → ML model at `SpamModel.threshold`. Words of up to 4 characters match whole words only, so `bet` does not hit "sohbet"; longer words match anywhere.
- `SpamModel` — the bundled classifier and its threshold. Tuned by `ml/`; change them together.
- `SharedStore` — the App Group `UserDefaults` (`group.com.ozkokdev.yeter.appgroup`): `words`, `allowWords`, `defaultsVersion`, and `reportedSpam` (messages the user labelled, `[{text, label}]`, at most 500; the key name is historical).
- `WordList` — adding, removing, seeding and searching the two word lists.
- `DefaultWords` — the default and retired words. `src/constants/defaultList.js` is the React Native copy; `yarn test:native` fails when they differ.
- `BlockCounters` — junked-message totals, never content. See the restriction below.

**The filter extension cannot write to the App Group on a device.** iOS drops the writes silently; reads work, and the simulator allows both, which is misleading. Never design a feature that needs data from the filter extension. The counters are written to a shared keychain item as an open experiment (`STATS_DENEYI.md`), so a total of 0 means "unknown" and the UI must not present it as a fact.

Who uses what:

- **`MessageFilterExtension`** — a thin `ILMessageFilterQueryHandling` shell over `SpamEngine`. Runs for SMS/MMS from unknown senders. No network path.
- **`ReportExtension`** — `ILClassificationUIExtension` for "Report Junk". Saves the message text as a spam sample and returns `.none`: there is no report destination, nothing leaves the device. The user enables it under Settings → Phone → SMS/Call Reporting. Not yet confirmed on a device.
- **`YeterNative`** (`YeterNative.swift`, bridged in `YeterNative.m`) — the app's promise-based access to all of the above: list operations, `seedDefaults`, `getStats`/`resetStats`, `classifyMessage`, `addSample`/`getSamples`/`clearSamples`.

`WordList.seed` (`seedDefaults` in JS) stores the default words on first install and removes the retired ones once per `DefaultWords.version`; it must be the first list call the app makes. A list the user emptied stays empty.

Each bundle has its own `PrivacyInfo.xcprivacy`; update it when code starts using another required-reason API.

### ML model
`YeterML.mlmodel` is trained by `ml/` from synthetic messages plus `yeterMLData.json` (real, hand-labelled). See `ml/README.md` for the evaluation and its limits. Messages users taught can be exported from the Tester screen as JSON in the same format.

### SwiftUI app structure
- `Model/AppStore.swift` — the one `@Observable` store: lists, taught messages, counters. Views never touch `SharedStore`. Classification runs in the `Filter` actor, off the main thread.
- `Model/Onboarding.swift` — reads the React Native "welcome shown" flag once, so people who update skip the introduction.
- `Views/` — `HomeView`, `StatusCard`, `TesterView`, `WelcomeView`. System components and semantic colours only.
- Strings are in `Localizable.xcstrings` (English and Turkish) under the same dotted keys as `strings.js`. Add both languages.
- `ios/Yeter` and `ios/YeterUITests` are synchronized folders: new files join the target on their own. Files in `ios/Shared` must be added to each target by hand.
- UI tests pass `--reset-store` to start from a fresh install; the code behind it exists only in Debug builds.

### React Native app structure
- **Navigation** (`App.js`): native-stack with `Welcome`, `Home` and `Tester`. The AsyncStorage flag `WELCOME_SHOWN_KEY` picks the initial route.
- **`screens/welcome`**: onboarding. `getSlides()` in `slides.js` returns the iOS 26+ path (Messages → Filters → Manage Filtering → Text Message Filter) or the older Settings path with screenshots.
- **`screens/home`**: the blocklist and allowlist, one UI flipped by a `SegmentedControl`. Each list has its own state, and `sequence.js` drops results that arrive after a newer request. Search, "already exists" and lowercasing fold Turkish characters (`text.js`).
- **`screens/tester`**: runs a pasted message through the real engine, shows the reason, and lets the user teach Yeter "spam" or "not spam". Taught messages can be shared as JSON or deleted.
- **`components/`** and **`elements/`** are presentational; each folder pairs an `index.js` with a `style.js`.
- **Theming**: `useTheme` hook (`src/hooks/useTheme`) reads the system color scheme via `useColorScheme()`. Call `useTheme('background')` to get a palette value from `src/constants/color.js`, or `useTheme()` (no arg) to get the `isDarkMode` boolean. There is no manual theme toggle — it follows the OS. Note `useTheme` is a hook: call it unconditionally at the top of a component, never inside a conditional/`&&`/ternary branch.
- **Notifications**: use the `notifyError`/`notifySuccess`/`notifyInfo` helpers from `utils` (wrap `react-native-notifier`) rather than calling Notifier directly. Requires the app be wrapped in `NotifierWrapper` (done in `App.js`).
- **Localization (i18n)**: all user-facing strings go through `t('key', { params })` from `utils` (`src/utils/i18n.js` + dictionaries in `src/utils/strings.js`). Dependency-free: the device language is resolved once at startup from iOS `SettingsManager` (`tr*` → Turkish, else English fallback). Add a key to **both** `en` and `tr` in `strings.js`; never hardcode a display string.

## Import aliases

`babel.config.js` defines module-resolver aliases — always import via these, not relative paths. Note two are prefixed:

| alias | path |
|-------|------|
| `_constants` | `./src/constants` |
| `@hooks` | `./src/hooks` |
| `components` | `./src/components` |
| `utils` | `./src/utils` |
| `elements` | `./src/elements` |
| `screens` | `./src/screens` |
| `assets` | `./src/assets` |

Each folder is a barrel (`index.js` re-exporting its members), so import like `import { Home, Welcome } from 'screens'`.

## Conventions & gotchas

- `react-native-vector-icons` is disabled on iOS in `react-native.config.js` (fonts are linked manually in the Xcode project), so adding icon fonts requires touching the iOS project, not just JS.
- Despite the `tsconfig.json`/TypeScript devDeps, all source is plain `.js`.
- When adding a `YeterNative` method, update `YeterNative.swift`, `YeterNative.m`, the mock in `jest.setup.js`, and the JS caller.
- `SceneDelegate` in `AppDelegate.mm` moves React Native's window into the scene. iOS 27 terminates apps built with its SDK that do not use scenes.
