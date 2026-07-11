import Foundation
import React

@objc(YeterNative)
class YeterNative: RCTEventEmitter {
  
    public static var shared:YeterNative?
    private let userDefaults = UserDefaults(suiteName: "group.com.ozkokdev.yeter.appgroup")!

    override init() {
        super.init()
        YeterNative.shared = self
    }

    @objc(addWord:withResolver:withRejecter:)
    func addWord(word: NSString, resolve: @escaping RCTPromiseResolveBlock, rejecter reject: @escaping RCTPromiseRejectBlock) {
        var wordsList = userDefaults.array(forKey: "words") as? [String] ?? []
        let newWord = word as String
        if !wordsList.contains(newWord) {
            wordsList.append(newWord)
            userDefaults.set(wordsList, forKey: "words")
        }
        resolve(wordsList)
    }

    @objc(getWords:withRejecter:)
    func getWords(resolve: @escaping RCTPromiseResolveBlock, rejecter reject: @escaping RCTPromiseRejectBlock) {
        let wordsList = userDefaults.array(forKey: "words") as? [String] ?? []
        resolve(wordsList)
    }

    @objc(removeWord:withResolver:withRejecter:)
    func removeWord(word: NSString, resolve: @escaping RCTPromiseResolveBlock, rejecter reject: @escaping RCTPromiseRejectBlock) {
        var wordsList = userDefaults.array(forKey: "words") as? [String] ?? []
        wordsList.removeAll { $0 == word as String }
        userDefaults.set(wordsList, forKey: "words")
        resolve(wordsList)
    }

    @objc(addWords:withResolver:withRejecter:)
    func addWords(words: [NSString], resolve: @escaping RCTPromiseResolveBlock, rejecter reject: @escaping RCTPromiseRejectBlock) {
        var wordsList = userDefaults.array(forKey: "words") as? [String] ?? []
        let wordsToAdd = words.map { $0 as String }
        wordsList.append(contentsOf: wordsToAdd)
        let uniqueWordsList = Array(Set(wordsList))
        userDefaults.set(uniqueWordsList, forKey: "words")
        resolve(uniqueWordsList)
    }

    @objc(removeWords:withResolver:withRejecter:)
    func removeWords(words: [NSString], resolve: @escaping RCTPromiseResolveBlock, rejecter reject: @escaping RCTPromiseRejectBlock) {
        var wordsList = userDefaults.array(forKey: "words") as? [String] ?? []
        let wordsToRemove = Set(words.map { $0 as String })
        wordsList.removeAll { wordsToRemove.contains($0) }
        userDefaults.set(wordsList, forKey: "words")
        resolve(wordsList)
    }

    // MARK: - Allowlist (safe words)
    // Words the filter extension force-allows even if the blocklist or ML model
    // would otherwise mark the message as spam. Stored under "allowWords" in the
    // same App Group; the extension reads it before any junk decision.

    @objc(getAllowWords:withRejecter:)
    func getAllowWords(resolve: @escaping RCTPromiseResolveBlock, rejecter reject: @escaping RCTPromiseRejectBlock) {
        let wordsList = userDefaults.array(forKey: "allowWords") as? [String] ?? []
        resolve(wordsList)
    }

    @objc(addAllowWord:withResolver:withRejecter:)
    func addAllowWord(word: NSString, resolve: @escaping RCTPromiseResolveBlock, rejecter reject: @escaping RCTPromiseRejectBlock) {
        var wordsList = userDefaults.array(forKey: "allowWords") as? [String] ?? []
        let newWord = word as String
        if !wordsList.contains(newWord) {
            wordsList.append(newWord)
            userDefaults.set(wordsList, forKey: "allowWords")
        }
        resolve(wordsList)
    }

    @objc(addAllowWords:withResolver:withRejecter:)
    func addAllowWords(words: [NSString], resolve: @escaping RCTPromiseResolveBlock, rejecter reject: @escaping RCTPromiseRejectBlock) {
        var wordsList = userDefaults.array(forKey: "allowWords") as? [String] ?? []
        let wordsToAdd = words.map { $0 as String }
        wordsList.append(contentsOf: wordsToAdd)
        let uniqueWordsList = Array(Set(wordsList))
        userDefaults.set(uniqueWordsList, forKey: "allowWords")
        resolve(uniqueWordsList)
    }

    @objc(removeAllowWord:withResolver:withRejecter:)
    func removeAllowWord(word: NSString, resolve: @escaping RCTPromiseResolveBlock, rejecter reject: @escaping RCTPromiseRejectBlock) {
        var wordsList = userDefaults.array(forKey: "allowWords") as? [String] ?? []
        wordsList.removeAll { $0 == word as String }
        userDefaults.set(wordsList, forKey: "allowWords")
        resolve(wordsList)
    }

    @objc(removeAllowWords:withResolver:withRejecter:)
    func removeAllowWords(words: [NSString], resolve: @escaping RCTPromiseResolveBlock, rejecter reject: @escaping RCTPromiseRejectBlock) {
        var wordsList = userDefaults.array(forKey: "allowWords") as? [String] ?? []
        let wordsToRemove = Set(words.map { $0 as String })
        wordsList.removeAll { wordsToRemove.contains($0) }
        userDefaults.set(wordsList, forKey: "allowWords")
        resolve(wordsList)
    }

    // MARK: - Blocked-message statistics
    // Aggregate counters written by the Message Filter extension each time it
    // junks a message. Read-only here (plus a reset). reportedCount is bumped by
    // the report extension when the user reports a message through Yeter.

    @objc(getStats:withRejecter:)
    func getStats(resolve: @escaping RCTPromiseResolveBlock, rejecter reject: @escaping RCTPromiseRejectBlock) {
        resolve([
            "total": userDefaults.integer(forKey: "blockedTotal"),
            "byKeyword": userDefaults.integer(forKey: "blockedByKeyword"),
            "byML": userDefaults.integer(forKey: "blockedByML"),
            "reported": userDefaults.integer(forKey: "reportedCount"),
        ])
    }

    @objc(resetStats:withRejecter:)
    func resetStats(resolve: @escaping RCTPromiseResolveBlock, rejecter reject: @escaping RCTPromiseRejectBlock) {
        userDefaults.set(0, forKey: "blockedTotal")
        userDefaults.set(0, forKey: "blockedByKeyword")
        userDefaults.set(0, forKey: "blockedByML")
        resolve([
            "total": 0,
            "byKeyword": 0,
            "byML": 0,
            "reported": userDefaults.integer(forKey: "reportedCount"),
        ])
    }

    // Spam messages the user reported through Yeter's report extension, stored as
    // [{ text, label: "positive" }]. Surfaced so they can later be folded back
    // into yeterMLData.json to retrain the model (see ml/README.md feedback loop).
    @objc(getReportedSpam:withRejecter:)
    func getReportedSpam(resolve: @escaping RCTPromiseResolveBlock, rejecter reject: @escaping RCTPromiseRejectBlock) {
        let reported = userDefaults.array(forKey: "reportedSpam") as? [[String: String]] ?? []
        resolve(reported)
    }

    override func supportedEvents() -> [String]! {
        return []
    }
}
