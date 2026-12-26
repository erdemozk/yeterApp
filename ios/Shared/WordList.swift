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

    struct Change: Equatable {
        var added: [String] = []
        var removed: [String] = []
        var isEmpty: Bool { added.isEmpty && removed.isEmpty }
    }

    /// Brings the blocked words up to date with the published list. Every word is added
    /// or dropped once, so a word the user deleted does not come back and one they typed
    /// again stays. A list the user emptied stays empty. Returns what changed for the
    /// user: nothing on a first install, when there was no list yet.
    static func apply(_ list: PublishedWords, in store: UserDefaults) -> Change {
        let isFirstInstall = store.object(forKey: SharedStore.Key.words) == nil
        let current = SharedStore.words(SharedStore.Key.words, in: store)
        var offered = Set(store.stringArray(forKey: SharedStore.Key.offeredWords)
                          ?? (isFirstInstall ? [] : wordsBeforeTracking))
        var dropped = Set(store.stringArray(forKey: SharedStore.Key.retiredWords) ?? [])

        let retired = list.retired.filter { dropped.insert(TextNormalizer.normalize($0)).inserted }
        let (kept, removed) = split(current, by: retired)
        store.set(kept, forKey: SharedStore.Key.words)

        var new = list.words.filter { offered.insert(TextNormalizer.normalize($0)).inserted }
        if current.isEmpty && !isFirstInstall { new = [] }
        let known = Set(kept.map(TextNormalizer.normalize))
        new.removeAll { known.contains(TextNormalizer.normalize($0)) }
        _ = add(new, to: SharedStore.Key.words, in: store)

        store.set(offered.sorted(), forKey: SharedStore.Key.offeredWords)
        store.set(dropped.sorted(), forKey: SharedStore.Key.retiredWords)
        return isFirstInstall ? Change() : Change(added: new, removed: removed)
    }

    /// The still published words that version 1.1 started with. It kept no record, so
    /// for its lists these count as received: one that is missing was deleted by the user.
    private static let wordsBeforeTracking = [
        "bahis", "freespin", "hediyebonus", "bonanza", "aviator", "betvip", "norabahis",
        "istekbet.site", "liongiris.com", "14aff.com", "istek.me", "bio2.in", "t1.t2m.io",
    ].map(TextNormalizer.normalize)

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

/// `wordlist.json` in the repository. The app carries a copy for new installs and
/// downloads the latest one, so whatever is pushed reaches every phone without a review:
/// entries that could block ordinary messages are ignored here.
struct PublishedWords: Equatable {
    /// Added to every list. Matching rules are in SpamEngine.
    let words: [String]
    /// Earlier words that also blocked everyday messages: "bet" hit "sohbet", "casino" hit
    /// hotel bookings, and link shorteners are used by couriers and banks.
    let retired: [String]

    static let minLength = 4
    static let maxWords = 2000
    static let maxBytes = 200_000

    /// nil when the file is broken or too large.
    init?(json: Data) {
        struct File: Decodable { let words: [String], retired: [String] }
        guard json.count <= Self.maxBytes, let file = try? JSONDecoder().decode(File.self, from: json),
              file.words.count <= Self.maxWords, file.retired.count <= Self.maxWords else { return nil }

        let retiredKeys = Set(file.retired.map(TextNormalizer.normalize))
        retired = file.retired
        words = file.words.compactMap(WordList.entry).filter { word in
            let key = TextNormalizer.normalize(word)
            return key.filter { !$0.isWhitespace }.count >= Self.minLength && !retiredKeys.contains(key)
        }
    }
}
