import Foundation

/// Editing rules for the two word lists. Words are compared by their normalized
/// text, because that is what the filter matches: "BAHİS" and "bahis" are one word.
enum WordList {

    /// Puts the words that are not blank and not in the list yet at the top, where the
    /// user sees them.
    static func add(_ new: [String], to key: String, in store: UserDefaults) -> [String] {
        var words = SharedStore.words(key, in: store)
        var added: [String] = []
        var known = Set(words.map(TextNormalizer.normalize))
        for word in new.map({ $0.trimmingCharacters(in: .whitespacesAndNewlines) }) {
            let normalized = TextNormalizer.normalize(word)
            if normalized.isEmpty || !known.insert(normalized).inserted { continue }
            added.append(word)
        }
        words = added + words
        store.set(words, forKey: key)
        return words
    }

    static func remove(_ unwanted: [String], from key: String, in store: UserDefaults) -> [String] {
        let words = split(SharedStore.words(key, in: store), by: unwanted).kept
        store.set(words, forKey: key)
        return words
    }

    /// First install: stores the defaults. Later: drops the `retired` words once per
    /// `version`. "First install" means the key was never written, so a list the
    /// user emptied stays empty.
    static func seed(_ defaultWords: [String], retired: [String], version: Int, in store: UserDefaults) -> (words: [String], removed: [String]) {
        let storedVersion = store.object(forKey: SharedStore.Key.defaultsVersion) as? Int
        store.set(version, forKey: SharedStore.Key.defaultsVersion)

        guard store.object(forKey: SharedStore.Key.words) != nil else {
            return (add(defaultWords, to: SharedStore.Key.words, in: store), [])
        }
        let words = SharedStore.words(SharedStore.Key.words, in: store)
        if let storedVersion = storedVersion, storedVersion >= version { return (words, []) }

        let (kept, removed) = split(words, by: retired)
        store.set(kept, forKey: SharedStore.Key.words)
        return (kept, removed)
    }

    private static func split(_ words: [String], by unwanted: [String]) -> (kept: [String], removed: [String]) {
        let keys = Set(unwanted.map(TextNormalizer.normalize))
        let isUnwanted = { (word: String) in keys.contains(TextNormalizer.normalize(word)) }
        return (words.filter { !isUnwanted($0) }, words.filter(isUnwanted))
    }

    /// Turns what the user typed into a list entry, or nil when it is too short.
    /// Matching treats "_" as a space, so neither counts as a character.
    static func entry(from typed: String) -> String? {
        let word = lowercase(typed).trimmingCharacters(in: .whitespacesAndNewlines)
        let length = word.filter { !$0.isWhitespace && $0 != "_" }.count
        return length < minLength ? nil : word
    }

    /// For searching the list: "ÇEKİLİŞ" and "cekilis" give the same key.
    static func searchKey(_ text: String) -> String {
        lowercase(text)
            .replacingOccurrences(of: "ı", with: "i")
            .folding(options: .diacriticInsensitive, locale: nil)
    }

    static let minLength = 2

    /// `lowercased()` turns "İ" into "i" plus a combining dot, which looks like "i" but
    /// does not equal it. A Turkish locale is no help: it would turn "BIG" into "bıg".
    private static func lowercase(_ text: String) -> String {
        text.lowercased().replacingOccurrences(of: "i\u{307}", with: "i", options: .literal)
    }
}
