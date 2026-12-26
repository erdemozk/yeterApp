# Yeter

An iOS app that filters Turkish gambling and betting SMS spam. Filtering runs entirely on the phone, in a Message Filter extension: your word lists first, then a small on-device text classifier. No message ever leaves the device unless you share it yourself.

## Run it

```bash
open ios/yeterApp.xcodeproj       # choose the "Yeter" scheme and run
```

The app is moving from React Native to SwiftUI. The old app is still here as the `yeterApp` scheme:

```bash
yarn install
cd ios && pod install && cd ..   # CocoaPods 1.16.2 or later
yarn ios
```

Requires Xcode 26 or later. The minimum iOS version is 17.

The filter only works on a real phone, after you turn it on in Messages → Filters → Manage Filtering → Text Message Filter (iOS 26 and later) or Settings → Messages → Unknown & Spam (earlier versions). To try the filter's decisions without receiving a message, use "Test a message" in the app.

## Checks

```bash
yarn lint
yarn test          # app tests
yarn test:native   # filter engine tests
yarn test:ui       # UI tests of the SwiftUI app
./ml/run.sh        # train and evaluate the model
```

See [CLAUDE.md](CLAUDE.md) for the architecture and [ml/README.md](ml/README.md) for the model.
