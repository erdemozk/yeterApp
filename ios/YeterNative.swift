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
  
    override func supportedEvents() -> [String]! {
        return []
    }
}
