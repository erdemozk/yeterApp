# Yeter

An iOS app that filters Turkish gambling and betting SMS spam. Filtering runs entirely on the phone, in a Message Filter extension: your word lists first, then a small on-device text classifier. No message ever leaves the device unless you share it yourself.

## Run it

Open `ios/Yeter.xcodeproj` in Xcode 26 or later, choose the **Yeter** scheme and run. There is nothing to install. The minimum iOS version is 17.

The filter only works on a real phone, after you turn it on in Settings → Apps → Messages → Text Message Filter (iOS 26 and later) or Settings → Messages → Unknown & Spam (earlier versions). To try the filter's decisions without receiving a message, use "Test a message" in the app.

## Updating the blocked words

`wordlist.json` is the list every install starts with, and the app downloads the version on `main` once a day. **A push to `main` reaches users without an App Store review**, so check it first:

1. Add new words to `words`, at least 4 characters each, in lowercase. Words of up to 4 characters match whole words only, longer ones match anywhere.
2. To withdraw a word that also blocks normal messages, move it from `words` to `retired`. Phones that had it drop it once.
3. Run `./ios/SharedTests/run.sh`. It rejects entries the app would ignore and words that block common everyday messages. It cannot know every message, so think about each word too.
4. Commit and push to `main`.

Words a user deleted do not come back, and a user can turn the updates off in the "…" menu. The request sends nothing about the user. Installed versions keep asking for the same address, so do not move or rename the file, the branch or the repository, or make the repository private.

## Checks

```bash
./ios/SharedTests/run.sh   # filter engine tests (seconds)
xcodebuild test -project ios/Yeter.xcodeproj -scheme Yeter \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro'   # UI tests (about 2 minutes)
./ml/run.sh                # train and evaluate the model (needs Node)
```

See [CLAUDE.md](CLAUDE.md) for the architecture and [ml/README.md](ml/README.md) for the model.
