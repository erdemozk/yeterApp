import CoreML
import Foundation
import NaturalLanguage

/// The bundled text classifier, the features it reads and the decision threshold.
/// `ml/` trains on this same file: after changing the features, retrain with `ml/run.sh`.
enum SpamModel {

    /// Minimum P(spam) before the model alone may junk a message. Chosen over 0.7 because, averaged over four data seeds, it flags 0.5% instead of 0.7% of real everyday messages for ~0.4 points of recall on TEST.
    static let threshold = 0.75

    static let spamLabel = "positive"

    /// Looks the compiled model up by name, so the app, the extension and the
    /// training tools can all compile this file.
    static func loadBundled(from bundle: Bundle = .main) -> NLModel? {
        guard let url = bundle.url(forResource: "YeterML", withExtension: "mlmodelc") else { return nil }
        return try? NLModel(contentsOf: url)
    }

    static func score(_ normalized: String, with model: NLModel) -> Double {
        let text = features(normalized)
        guard !text.isEmpty else { return 0 }
        return model.predictedLabelHypotheses(for: text, maximumCount: 2)[spamLabel] ?? 0
    }

    // MARK: - Features

    /// What the model reads instead of the raw text: the words without numbers and
    /// without the suffixes of names and amounts ("TL'yi", "300 TLnizi" -> "tl"), links replaced by a marker,
    /// stems of long words (Turkish suffixes multiply every word), and markers for facts
    /// a bag of words cannot see.
    static func features(_ normalized: String) -> String {
        var markers: [String] = []
        if matches(throwawayDomain, normalized) { markers.append("zzodd") }
        if matches(chatInvite, normalized) { markers.append("zzchat") }
        if TextNormalizer.tokens(normalized).contains(where: isBrandLike) { markers.append("zzbet") }
        if matches(money, normalized), matches(link, normalized) { markers.append("zzmoneyurl") }

        var text = strip(chatInvite, from: normalized, leaving: " ")
        text = strip(link, from: text, leaving: " zzurl ")
        text = strip(suffix, from: text, leaving: "")
        text = strip(number, from: text, leaving: " ")
        let stems = TextNormalizer.tokens(text)
            .filter { $0.count > stemLength && $0.allSatisfy(\.isLetter) }
            .map { String($0.prefix(stemLength)) + "x" }
        return ([text] + markers + stems).joined(separator: " ").trimmingCharacters(in: .whitespaces)
    }

    private static let stemLength = 6

    /// "superbet", "sahinbahis24". Ordinary words that end the same way are listed below.
    private static func isBrandLike(_ token: String) -> Bool {
        matches(brandSuffix, token) && !ordinaryWords.contains(token)
    }
    private static let brandSuffix = regex("^[a-z0-9]{2,}(?:bet|bahis|casino|slot|win)[0-9]*$")
    private static let ordinaryWords: Set<String> = [
        "akibet", "alfabet", "darwin", "diyabet", "edwin", "elbet", "elizabet", "garabet", "goodwin", "gurbet", "hitabet",
        "icabet", "isabet", "kitabet", "muhabbet", "musibet", "nobet", "ragbet", "rekabet", "serbet", "sohbet", "tibet",
    ]

    private static let link = regex(
        "(?:https?://|www\\.)\\S+|(?<![a-z0-9@.])[a-z0-9-]+(?:\\.[a-z0-9-]+)*\\.(?:com|net|org|info|biz|tr|io|ly|me|co|gd|cc|at|gl|do|la|yl|to|in|ink|link|xyz|bet|vip|win|casino|games|club|live|site|top|online|shop|store|app|page|tv|gg|pro|fun|click|icu)(?![a-z0-9])(?:/\\S*)?"
    )
    /// Blocked betting sites keep moving to numbered copies: "name724.com", "name12.xyz".
    private static let throwawayDomain = regex(
        "(?<![a-z0-9@])[a-z][a-z-]+[0-9]{2,}\\.(?!gov|edu)[a-z]{2,}(?!\\.tr)(?![a-z])|[a-z0-9]\\.(?:bet|casino|vip|win|games|club|live|xyz)(?![a-z])"
    )
    private static let chatInvite = regex("(?:https?://)?(?:t\\.me|wa\\.me)/\\S*|(?<![a-z0-9.])@[a-z0-9]{4,}")
    private static let money = regex("[0-9]\\s*(?:tl|lira|₺)")
    private static let suffix = regex("(?<=[a-z0-9])['’‘`][a-z]+|(?<=[0-9]tl|[0-9] tl)[a-z]+")
    private static let number = regex("[0-9]+(?:[.,:/][0-9]+)*")

    private static func regex(_ pattern: String) -> NSRegularExpression {
        // Patterns are compile-time literals; `ml/run.sh` exercises all of them.
        try! NSRegularExpression(pattern: pattern)
    }
    private static func range(_ s: String) -> NSRange { NSRange(location: 0, length: s.utf16.count) }
    private static func matches(_ re: NSRegularExpression, _ s: String) -> Bool {
        re.firstMatch(in: s, range: range(s)) != nil
    }
    private static func strip(_ re: NSRegularExpression, from s: String, leaving marker: String) -> String {
        re.stringByReplacingMatches(in: s, range: range(s), withTemplate: marker)
    }
}
