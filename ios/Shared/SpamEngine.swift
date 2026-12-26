import Foundation
import NaturalLanguage

struct SpamVerdict: Equatable {
    enum Reason: String { case allowWord, userHam, keyword, userSpam, model, none }
    let isJunk: Bool
    let reason: Reason
    /// The list word that matched, for `.allowWord` and `.keyword`.
    var match: String?
    /// P(spam) from the model, when it was consulted.
    var score: Double?
}

/// The whole filtering decision. The extension and the in-app tester both run
/// this, so what the tester shows is what the filter does.
///
/// Order: allowed word, message the user marked safe, blocked word, message the
/// user marked spam, ML model. The user's own choices always beat the model.
struct SpamEngine {
    let blockWords: [String]
    let allowWords: [String]
    let samples: [LabeledMessage]
    let model: NLModel?

    /// The engine for the lists and samples currently in the App Group.
    static func fromStore(model: NLModel?) -> SpamEngine {
        let defaults = SharedStore.defaults
        return SpamEngine(
            blockWords: SharedStore.words(SharedStore.Key.words, in: defaults),
            allowWords: SharedStore.words(SharedStore.Key.allowWords, in: defaults),
            samples: SharedStore.samples(in: defaults),
            model: model
        )
    }

    func evaluate(_ body: String) -> SpamVerdict {
        let text = TextNormalizer.normalize(body)
        guard !text.isEmpty else { return SpamVerdict(isJunk: false, reason: .none) }
        let tokens = Set(TextNormalizer.tokens(text))

        if let word = allowWords.first(where: { Self.matches($0, text: text, tokens: tokens) }) {
            return SpamVerdict(isJunk: false, reason: .allowWord, match: word)
        }

        let nearest = nearestSample(to: text)
        if nearest == .ham { return SpamVerdict(isJunk: false, reason: .userHam) }

        if let word = blockWords.first(where: {
            Self.matches($0, text: text, tokens: tokens) && !Self.isOnlyInWarning($0, text: text)
        }) {
            return SpamVerdict(isJunk: true, reason: .keyword, match: word)
        }

        if nearest == .spam { return SpamVerdict(isJunk: true, reason: .userSpam) }

        guard let model = model else { return SpamVerdict(isJunk: false, reason: .none) }
        let score = SpamModel.score(text, with: model)
        let isJunk = score >= SpamModel.threshold
        return SpamVerdict(isJunk: isJunk, reason: isJunk ? .model : .none, score: score)
    }

    // MARK: - Word matching

    /// Words up to this length must match a whole token: "bet" must not hit
    /// "sohbet" or "nöbet". Longer words match anywhere, so "bahis" still covers
    /// "bahisler" and "superbahis".
    static let wholeTokenMaxLength = 4

    static func matches(_ word: String, text: String, tokens: Set<String>) -> Bool {
        let needle = TextNormalizer.normalize(word)
        if needle.isEmpty { return false }
        if needle.count <= wholeTokenMaxLength, needle.allSatisfy({ $0.isLetter || $0.isNumber }) {
            return tokens.contains(needle)
        }
        return text.contains(needle)
    }

    /// "yasa dışı bahis", also "yasadışı", "yasa dışı kumar ve bahis". The words
    /// allowed in between are listed, so "yasa dışı değil, bahis yap" is no warning.
    private static let warning = "yasa[ -]?disi(?:[ /,-]+(?:sanal|canli|online|kumar|sans|oyun[a-z]*|ve|veya|ya|da))*[ /,-]+bahis"

    /// Banks and the police warn about illegal betting, so "bahis" says nothing
    /// there. Only that mention is ignored: it still counts elsewhere in the
    /// message, and the other words and the model still decide. A word that names
    /// the warning itself, like "yasa dışı bahis", keeps matching.
    static func isOnlyInWarning(_ word: String, text: String) -> Bool {
        let needle = TextNormalizer.normalize(word)
        guard needle.hasPrefix("bahis") else { return false }
        return !text.replacingOccurrences(of: warning, with: "", options: .regularExpression).contains(needle)
    }

    // MARK: - Similarity to the user's own examples

    /// Spam campaigns resend one template with new amounts and links, so near
    /// duplicates of a reported message are recognised without any retraining.
    static let similarityThreshold = 0.6
    /// Below this many trigrams similarity is meaningless; require equality.
    static let minTrigrams = 12

    private func nearestSample(to text: String) -> LabeledMessage.Label? {
        guard !samples.isEmpty else { return nil }
        let template = Self.template(text)
        let grams = Self.trigrams(template)
        var best: (score: Double, label: LabeledMessage.Label)?
        for sample in samples {
            let other = Self.template(TextNormalizer.normalize(sample.text))
            if other.isEmpty { continue }
            let score = other == template ? 1 : Self.similarity(grams, Self.trigrams(other))
            // On a tie "safe" wins: a missed spam costs less than a lost message.
            if score >= Self.similarityThreshold,
               best == nil || score > best!.score || (score == best!.score && sample.label == .ham) {
                best = (score, sample.label)
            }
        }
        return best?.label
    }

    static func similarity(_ a: Set<UInt64>, _ b: Set<UInt64>) -> Double {
        guard min(a.count, b.count) >= minTrigrams else { return 0 }
        let common = a.count < b.count ? a.filter(b.contains).count : b.filter(a.contains).count
        return Double(common) / Double(a.count + b.count - common)
    }

    /// Masks the parts that change between copies of one template.
    static func template(_ normalized: String) -> String {
        normalized
            .replacingOccurrences(of: "(?:https?://)?[a-z0-9-]+(?:\\.[a-z0-9-]+)+(?:/\\S*)?", with: "url", options: .regularExpression)
            .replacingOccurrences(of: "[0-9]+(?:[.,][0-9]+)*", with: "0", options: .regularExpression)
    }

    static func trigrams(_ s: String) -> Set<UInt64> {
        let u = s.unicodeScalars.map { UInt64($0.value) }
        guard u.count >= 3 else { return [] }
        return Set((0...(u.count - 3)).map { u[$0] << 42 | u[$0 + 1] << 21 | u[$0 + 2] })
    }
}
