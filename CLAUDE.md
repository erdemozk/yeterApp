# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this app is

Yeter is an **iOS SMS spam filter**. It targets Turkish gambling/betting spam (see `src/constants/defaultList.js` and `yeterMLData.json` for examples). The React Native app is only a management UI for a user-editable blocklist of keywords; the actual message filtering happens entirely in a native iOS **Message Filter Extension** (`ios/MessageFilterExtension/`), which the OS invokes for messages from unknown senders. The Android target is the unmodified RN template — **the core feature is iOS-only** (it depends on Apple's `IdentityLookup` framework).

## Commands

```bash
npm start              # Start Metro bundler
npm run ios            # Build & run on iOS simulator
npm run android        # Build & run on Android emulator (UI only — no filtering)
npm run lint           # ESLint (@react-native config)
npm test               # Jest
npx jest path/to/test  # Run a single test file
npx jest -t "name"     # Run tests matching a name
```

iOS native dependencies use CocoaPods via Bundler: `cd ios && bundle install && bundle exec pod install`. After editing any native (Swift/Obj-C/Pods) code you must rebuild through Xcode or `npm run ios` — Metro fast-refresh only reloads JS.

## Architecture: how the pieces connect

The whole app is built around **one shared blocklist of words**, written by the RN app and read by the native filter extension. They communicate through a shared **App Group `UserDefaults`** — there is no JS-side persistence of the words.

- **App Group suite:** `group.com.ozkokdev.yeter.appgroup`. Opened by all three native pieces (`YeterNative.swift`, `MessageFilterExtension.swift`, and the report extension). Keys:
  - `"words"` — `[String]`, the spam **blocklist** (single source of truth).
  - `"allowWords"` — `[String]`, the **allowlist** of safe words; a match here force-allows a message even if a blocked word or the ML model would junk it.
  - `"blockedTotal"` / `"blockedByKeyword"` / `"blockedByML"` — `Int` counters the extension bumps each time it junks a message (aggregate only — **no message content** is stored).
  - `"reportedSpam"` — `[[String:String]]` of `{ text, label:"positive" }`, written by the report extension when the user reports a message; `"reportedCount"` is its `Int` tally. Intended to be folded back into `yeterMLData.json` to retrain (see `ml/README.md`).
- **`YeterNative` native module** (`ios/YeterNative.swift`, bridged in `ios/YeterNative.m`): promise-based methods, each resolving with the full updated value. Blocklist: `getWords`, `addWord`, `addWords`, `removeWord`, `removeWords`. Allowlist (mirror): `getAllowWords`, `addAllowWord`, `addAllowWords`, `removeAllowWord`, `removeAllowWords`. Stats: `getStats` → `{total, byKeyword, byML, reported}`, `resetStats`, `getReportedSpam`. All JS access goes through `NativeModules.YeterNative`.
- **`MessageFilterExtension`**: implements `ILMessageFilterQueryHandling`. For each unknown-sender message `offlineAction(for:)` runs the body (and each word) through `deobfuscate()`, then: (1) if any **allowlist** word matches → `.allow`; (2) else if any **blocklist** word matches → `.junk` (bump `blockedByKeyword`); (3) else if the bundled CoreML model `YeterML.mlmodel` (loaded once via `NaturalLanguage` / `NLModel`) predicts `"positive"` → `.junk` (bump `blockedByML`); (4) else `.allow`. Counters are written to the shared App Group via `recordBlock(...)`.

### ML model
`ios/MessageFilterExtension/YeterML.mlmodel` is a text classifier bundled into the extension. `yeterMLData.json` (repo root) is its **training data** — an array of `{ text, label }` where `label` is `"positive"` (spam) or negative. The `.mlmodel` is the compiled artifact; regenerate it from the JSON if you change the training set. Note `yeterMLData.json` is currently untracked in git. **Feedback loop:** messages users report through the report extension accumulate in the App Group `reportedSpam` key (read via `YeterNative.getReportedSpam()`); periodically append them to `yeterMLData.json` and re-run `ml/` to sharpen the model on real field data.

### Report extension (`ios/ReportExtension/`)
An `ILClassificationUIExtension` (IdentityLookupUI) that hooks iOS's "Report Junk" flow. When a user reports a message through Yeter, `ClassificationViewController` captures the reported bodies into `reportedSpam` and returns `.reportJunk`. **It is a separate Xcode target that is not yet registered in `project.pbxproj`** — the source/Info.plist/entitlements are written and ready; see `ios/ReportExtension/README.md` for the one-time "New Target" wizard steps. Nothing leaves the device (no network/SMS report destination configured).

### React Native app structure
- **Navigation** (`App.js`): native-stack with two screens, `Welcome` and `Home`. On launch, `App.js` reads the AsyncStorage flag `WELCOME_SHOWN_KEY` (`@yeter_welcome_shown`) to pick the initial route — first-run users see onboarding, returning users go straight to Home. (This flag lives in regular AsyncStorage, separate from the App-Group word store.)
- **`screens/welcome`**: onboarding carousel (`slides.js`) that walks the user through enabling Yeter under iOS Settings → Messages → Unknown & Spam. The "Get Started" button sets `WELCOME_SHOWN_KEY` and navigates Home.
- **`screens/home`**: manages **two** lists with one shared UI, flipped by a `SegmentedControl` (`mode` = `block` | `allow`). A `listApi` map picks which `YeterNative` methods the add/delete/select operations call. The blocklist seeds from `defaultList` on first run; the allowlist starts empty (with a hint). A `StatsHeader` on top shows the blocked-message counter, refreshed on focus and on `AppState` → `active` (long-press to reset). Supports add (`Alert.prompt`), single delete, search filtering, and multi-select (long-press) → `components/SelectBar` for bulk delete (now takes a `removeWords` callback so it works for either list).
- **`components/`** (SearchBar, SelectBar, WordItem, **StatsHeader**, **SegmentedControl**) and **`elements/`** (AddButton) are presentational; each folder pairs an `index.js` with a `style.js`.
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
- When adding a `YeterNative` method, update **three** places: `YeterNative.swift` (implementation), `YeterNative.m` (the `RCT_EXTERN_METHOD` declaration), and the JS caller.
