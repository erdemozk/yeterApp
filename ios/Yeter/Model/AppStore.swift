import Foundation
import NaturalLanguage
import Observation

enum ListKind: CaseIterable {
    case block, allow

    var key: String {
        switch self {
        case .block: SharedStore.Key.words
        case .allow: SharedStore.Key.allowWords
        }
    }
}

/// What the views show: the word lists, the taught messages and the counters, all
/// kept in the container shared with the extensions.
@MainActor @Observable
final class AppStore {
    private(set) var words: [ListKind: [String]] = [:]
    private(set) var samples: [LabeledMessage] = []
    private(set) var counters = BlockCounters()

    /// What updates of the word list changed, until the user has been told. Kept on disk,
    /// because the update may have happened in the background.
    private(set) var listNews = WordList.Change() {
        didSet {
            UserDefaults.standard.set(listNews.added, forKey: Key.newsAdded)
            UserDefaults.standard.set(listNews.removed, forKey: Key.newsRemoved)
        }
    }

    var updatesWordList: Bool {
        didSet { UserDefaults.standard.set(updatesWordList, forKey: Key.updatesWordList) }
    }

    enum Key {
        static let newsAdded = "wordListNewsAdded"
        static let newsRemoved = "wordListNewsRemoved"
        static let updatesWordList = "updatesWordList"
        static let lastUpdate = "wordListLastUpdate"
    }

    // nil only when the suite name is the app's own bundle id.
    @ObservationIgnored private let defaults = SharedStore.defaults!
    @ObservationIgnored private let filter = Filter()

    init() {
        #if DEBUG
        UITestSupport.resetIfAsked()
        #endif
        Onboarding.adoptReactNativeFlag()
        let own = UserDefaults.standard
        updatesWordList = own.object(forKey: Key.updatesWordList) as? Bool ?? true
        listNews = WordList.Change(added: own.stringArray(forKey: Key.newsAdded) ?? [],
                                   removed: own.stringArray(forKey: Key.newsRemoved) ?? [])
        apply(WordListDownload.bundled())
        refresh()
    }

    func refresh() {
        for kind in ListKind.allCases {
            words[kind] = SharedStore.words(kind.key, in: defaults)
        }
        samples = SharedStore.samples(in: defaults)
        counters = BlockCounters.read()
    }

    // MARK: - Published word list

    /// Downloads the published list, at most once a day unless `now` is set.
    func updateWordList(now: Bool = false) async {
        let last = UserDefaults.standard.object(forKey: Key.lastUpdate) as? Date ?? .distantPast
        let age = Date.now.timeIntervalSince(last)
        // A negative age means the clock was set back.
        guard updatesWordList, now || age < 0 || age >= WordListDownload.interval else { return }
        guard let list = await WordListDownload.latest(), updatesWordList else { return }
        UserDefaults.standard.set(Date.now, forKey: Key.lastUpdate)
        apply(list)
    }

    func dismissListNews() { listNews = WordList.Change() }

    private func apply(_ list: PublishedWords) {
        let change = WordList.apply(list, in: defaults)
        words[.block] = SharedStore.words(SharedStore.Key.words, in: defaults)
        // Someone who is still in the introduction has not seen an older list.
        guard !change.isEmpty, UserDefaults.standard.bool(forKey: Onboarding.shownKey) else { return }
        listNews = WordList.Change(added: change.added + listNews.added, removed: change.removed + listNews.removed)
    }

    // MARK: - Words

    enum AddResult: Equatable {
        case added, exists(String), tooShort
    }

    func add(_ typed: String, to kind: ListKind) -> AddResult {
        guard let word = WordList.entry(from: typed) else { return .tooShort }
        let before = SharedStore.words(kind.key, in: defaults)
        let after = WordList.add([word], to: kind.key, in: defaults)
        words[kind] = after
        if after.count > before.count { return .added }
        let same = TextNormalizer.normalize(word)
        return .exists(after.first { TextNormalizer.normalize($0) == same } ?? word)
    }

    func remove(_ unwanted: some Collection<String>, from kind: ListKind) {
        words[kind] = WordList.remove(Array(unwanted), from: kind.key, in: defaults)
    }

    // MARK: - Counters

    func resetCounters() {
        BlockCounters.reset()
        counters = BlockCounters.read()
    }

    // MARK: - Tester

    /// Runs `text` through the same code, lists and model as the filter extension.
    func check(_ text: String) async -> SpamVerdict {
        await filter.evaluate(text)
    }

    func teach(_ text: String, _ label: LabeledMessage.Label) {
        samples = SharedStore.addSamples([LabeledMessage(text: text, label: label)], in: defaults)
    }

    func clearSamples() {
        SharedStore.clearSamples(in: defaults)
        samples = []
    }
}

/// Loads the model once and keeps it, and the scoring, off the main thread.
private actor Filter {
    private lazy var model: NLModel? = SpamModel.loadBundled()

    func evaluate(_ text: String) -> SpamVerdict {
        SpamEngine.fromStore(model: model).evaluate(text)
    }
}
