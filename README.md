# Yeter

An iOS app that filters Turkish gambling and betting SMS spam. Filtering runs entirely on the phone, in a Message Filter extension: your word lists first, then a small on-device text classifier. No message ever leaves the device unless you share it yourself.

## Run it

Open `ios/Yeter.xcodeproj` in Xcode 26 or later, choose the **Yeter** scheme and run. There is nothing to install. The minimum iOS version is 17.

The filter only works on a real phone, after you turn it on in Messages → Filters → Manage Filtering → Text Message Filter (iOS 26 and later) or Settings → Messages → Unknown & Spam (earlier versions). To try the filter's decisions without receiving a message, use "Test a message" in the app.

## Checks

```bash
./ios/SharedTests/run.sh   # filter engine tests (seconds)
xcodebuild test -project ios/Yeter.xcodeproj -scheme Yeter \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro'   # UI tests (about 2 minutes)
./ml/run.sh                # train and evaluate the model (needs Node)
```

See [CLAUDE.md](CLAUDE.md) for the architecture and [ml/README.md](ml/README.md) for the model.
