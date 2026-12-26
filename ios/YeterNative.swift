import Foundation
import NaturalLanguage
import React

/// The JS side's only way into the data shared with the extensions.
///
/// React Native calls every method on this module's own serial queue, never on
/// the main thread. That keeps the read-modify-write list updates safe and lets
/// `classifyMessage` load the model without blocking the UI.
@objc(YeterNative)
final class YeterNative: NSObject {

    private lazy var model: NLModel? = SpamModel.loadBundled()

    // MARK: - Blocklist

    @objc(getWords:withRejecter:)
    func getWords(resolve: @escaping RCTPromiseResolveBlock, reject: @escaping RCTPromiseRejectBlock) {
        withStore(resolve, reject) { SharedStore.words(SharedStore.Key.words, in: $0) }
    }

    @objc(addWord:withResolver:withRejecter:)
    func addWord(word: String, resolve: @escaping RCTPromiseResolveBlock, reject: @escaping RCTPromiseRejectBlock) {
        withStore(resolve, reject) { WordList.add([word], to: SharedStore.Key.words, in: $0) }
    }

    @objc(addWords:withResolver:withRejecter:)
    func addWords(words: [String], resolve: @escaping RCTPromiseResolveBlock, reject: @escaping RCTPromiseRejectBlock) {
        withStore(resolve, reject) { WordList.add(words, to: SharedStore.Key.words, in: $0) }
    }

    @objc(removeWord:withResolver:withRejecter:)
    func removeWord(word: String, resolve: @escaping RCTPromiseResolveBlock, reject: @escaping RCTPromiseRejectBlock) {
        withStore(resolve, reject) { WordList.remove([word], from: SharedStore.Key.words, in: $0) }
    }

    @objc(removeWords:withResolver:withRejecter:)
    func removeWords(words: [String], resolve: @escaping RCTPromiseResolveBlock, reject: @escaping RCTPromiseRejectBlock) {
        withStore(resolve, reject) { WordList.remove(words, from: SharedStore.Key.words, in: $0) }
    }

    @objc(seedDefaults:retired:version:withResolver:withRejecter:)
    func seedDefaults(words: [String], retired: [String], version: Int, resolve: @escaping RCTPromiseResolveBlock, reject: @escaping RCTPromiseRejectBlock) {
        withStore(resolve, reject) { store in
            let result = WordList.seed(words, retired: retired, version: version, in: store)
            return ["words": result.words, "removed": result.removed]
        }
    }

    // MARK: - Allowlist

    @objc(getAllowWords:withRejecter:)
    func getAllowWords(resolve: @escaping RCTPromiseResolveBlock, reject: @escaping RCTPromiseRejectBlock) {
        withStore(resolve, reject) { SharedStore.words(SharedStore.Key.allowWords, in: $0) }
    }

    @objc(addAllowWord:withResolver:withRejecter:)
    func addAllowWord(word: String, resolve: @escaping RCTPromiseResolveBlock, reject: @escaping RCTPromiseRejectBlock) {
        withStore(resolve, reject) { WordList.add([word], to: SharedStore.Key.allowWords, in: $0) }
    }

    @objc(addAllowWords:withResolver:withRejecter:)
    func addAllowWords(words: [String], resolve: @escaping RCTPromiseResolveBlock, reject: @escaping RCTPromiseRejectBlock) {
        withStore(resolve, reject) { WordList.add(words, to: SharedStore.Key.allowWords, in: $0) }
    }

    @objc(removeAllowWord:withResolver:withRejecter:)
    func removeAllowWord(word: String, resolve: @escaping RCTPromiseResolveBlock, reject: @escaping RCTPromiseRejectBlock) {
        withStore(resolve, reject) { WordList.remove([word], from: SharedStore.Key.allowWords, in: $0) }
    }

    @objc(removeAllowWords:withResolver:withRejecter:)
    func removeAllowWords(words: [String], resolve: @escaping RCTPromiseResolveBlock, reject: @escaping RCTPromiseRejectBlock) {
        withStore(resolve, reject) { WordList.remove(words, from: SharedStore.Key.allowWords, in: $0) }
    }

    // MARK: - Statistics

    @objc(getStats:withRejecter:)
    func getStats(resolve: @escaping RCTPromiseResolveBlock, reject: @escaping RCTPromiseRejectBlock) {
        withStore(resolve, reject, Self.stats)
    }

    @objc(resetStats:withRejecter:)
    func resetStats(resolve: @escaping RCTPromiseResolveBlock, reject: @escaping RCTPromiseRejectBlock) {
        withStore(resolve, reject) { store in
            BlockCounters.reset()
            return Self.stats(in: store)
        }
    }

    private static func stats(in store: UserDefaults) -> [String: Int] {
        let counters = BlockCounters.read()
        return [
            "total": counters.total,
            "byKeyword": counters.byKeyword,
            "byML": counters.byML,
            "bySample": counters.bySample,
            "reported": SharedStore.samples(in: store).filter { $0.label == .spam }.count,
            "wordCount": SharedStore.words(SharedStore.Key.words, in: store).count,
        ]
    }

    // MARK: - Message tester and samples

    @objc(classifyMessage:withResolver:withRejecter:)
    func classifyMessage(text: String, resolve: @escaping RCTPromiseResolveBlock, reject: @escaping RCTPromiseRejectBlock) {
        withStore(resolve, reject) { _ in
            let verdict = SpamEngine.fromStore(model: model).evaluate(text)
            return [
                "isJunk": verdict.isJunk,
                "reason": verdict.reason.rawValue,
                "match": verdict.match ?? NSNull(),
                "score": verdict.score ?? NSNull(),
            ] as [String: Any]
        }
    }

    @objc(addSample:label:withResolver:withRejecter:)
    func addSample(text: String, label: String, resolve: @escaping RCTPromiseResolveBlock, reject: @escaping RCTPromiseRejectBlock) {
        guard let label = LabeledMessage.Label(rawValue: label) else {
            reject("invalid_label", "A sample's label must be 'positive' or 'negative'.", nil)
            return
        }
        withStore(resolve, reject) { store in
            Self.dictionaries(SharedStore.addSamples([LabeledMessage(text: text, label: label)], in: store))
        }
    }

    @objc(getSamples:withRejecter:)
    func getSamples(resolve: @escaping RCTPromiseResolveBlock, reject: @escaping RCTPromiseRejectBlock) {
        withStore(resolve, reject) { Self.dictionaries(SharedStore.samples(in: $0)) }
    }

    @objc(clearSamples:withRejecter:)
    func clearSamples(resolve: @escaping RCTPromiseResolveBlock, reject: @escaping RCTPromiseRejectBlock) {
        withStore(resolve, reject) { store in
            SharedStore.clearSamples(in: store)
            return Self.dictionaries(SharedStore.samples(in: store))
        }
    }

    private static func dictionaries(_ samples: [LabeledMessage]) -> [[String: String]] {
        samples.map { ["text": $0.text, "label": $0.label.rawValue] }
    }

    // MARK: - Helpers

    /// Resolves with what `body` returns, or rejects when the App Group is missing.
    private func withStore(_ resolve: RCTPromiseResolveBlock, _ reject: RCTPromiseRejectBlock, _ body: (UserDefaults) -> Any) {
        guard let store = SharedStore.defaults else {
            reject("app_group_unavailable", "The shared container \(SharedStore.appGroup) is unavailable.", nil)
            return
        }
        resolve(body(store))
    }
}
