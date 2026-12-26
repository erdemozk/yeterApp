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

    /// Default words removed by this update, until the user has been told.
    var retiredWords: [String] = []

    // nil only when the suite name is the app's own bundle id.
    @ObservationIgnored private let defaults = SharedStore.defaults!
    @ObservationIgnored private let filter = Filter()

    init() {
        #if DEBUG
        UITestSupport.resetIfAsked()
        #endif
        let seeded = WordList.seed(DefaultWords.current, retired: DefaultWords.retired,
                                   version: DefaultWords.version, in: defaults)
        retiredWords = seeded.removed
        refresh()
    }

    func refresh() {
        for kind in ListKind.allCases {
            words[kind] = SharedStore.words(kind.key, in: defaults)
        }
        samples = SharedStore.samples(in: defaults)
        counters = BlockCounters.read()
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
