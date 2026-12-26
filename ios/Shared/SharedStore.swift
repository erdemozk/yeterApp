import Foundation

/// A message the user labelled themselves, in the app or through "Report Junk".
struct LabeledMessage: Equatable {
    enum Label: String { case spam = "positive", ham = "negative" }
    let text: String
    let label: Label
}

/// Everything the app and its extensions share, through the App Group.
///
/// iOS lets the Message Filter extension READ this container but silently drops
/// its writes (Apple: "can't write data to containers shared with the containing
/// app"). Only the app and the report extension may rely on writing here.
enum SharedStore {
    static let appGroup = "group.com.ozkokdev.yeter.appgroup"

    enum Key {
        static let words = "words"
        static let allowWords = "allowWords"
        /// Normalized published words this list has already received, and retired ones it
        /// has already dropped. Each is applied once, so the user's own edits stay.
        static let offeredWords = "offeredWords"
        static let retiredWords = "retiredWords"
        /// `[{text, label}]`. The name predates "not spam" samples and is kept so
        /// messages reported with earlier versions are not lost.
        static let samples = "reportedSpam"
    }

    static var defaults: UserDefaults? { UserDefaults(suiteName: appGroup) }

    static func words(_ key: String, in defaults: UserDefaults? = defaults) -> [String] {
        defaults?.stringArray(forKey: key) ?? []
    }

    // MARK: - Samples

    /// Oldest samples are dropped first, which also bounds the filter's work.
    static let maxSamples = 500

    static func samples(in defaults: UserDefaults? = defaults) -> [LabeledMessage] {
        let raw = defaults?.array(forKey: Key.samples) as? [[String: String]] ?? []
        return raw.compactMap { item in
            guard let text = item["text"], let label = item["label"].flatMap(LabeledMessage.Label.init) else { return nil }
            return LabeledMessage(text: text, label: label)
        }
    }

    /// Adds messages, replacing the label of any text that is already stored.
    @discardableResult
    static func addSamples(_ new: [LabeledMessage], in defaults: UserDefaults? = defaults) -> [LabeledMessage] {
        var all = samples(in: defaults)
        for message in new {
            let text = message.text.trimmingCharacters(in: .whitespacesAndNewlines)
            if text.isEmpty { continue }
            all.removeAll { $0.text == text }
            all.append(LabeledMessage(text: text, label: message.label))
        }
        all = Array(all.suffix(maxSamples))
        defaults?.set(all.map { ["text": $0.text, "label": $0.label.rawValue] }, forKey: Key.samples)
        return all
    }

    static func clearSamples(in defaults: UserDefaults? = defaults) {
        defaults?.removeObject(forKey: Key.samples)
    }
}
