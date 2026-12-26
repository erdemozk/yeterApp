import Foundation

/// The one text normalization used everywhere: keyword matching and the ML model
/// in the filter extension, the in-app message tester, and model training
/// (`ml/` compiles this same file). Changing it means retraining the model.
///
/// Output is lowercase ASCII-folded text, so "BAHİS", "bahıs", "b4his",
/// "b-a-h-i-s", "b a h i s" and a Cyrillic "bаhis" all become "bahis".
enum TextNormalizer {

    static func normalize(_ input: String) -> String {
        var s = foldCharacters(input)
        s = s.replacingOccurrences(of: "_", with: " ")
        s = replace(leetRun, in: s) { run in
            // A doubled symbol stands for one letter: "b00nus" is "bonus".
            String((Set(run).count == 1 ? String(run.prefix(1)) : run).map { leet[$0] ?? $0 })
        }
        s = replace(separatedLetters, in: s) { $0.filter(\.isLetter) }
        s = joinSpacedLetters(s)
        return replace(stretchedLetter, in: s) { String($0.prefix(1)) }
    }

    /// Letter/digit runs of already-normalized text.
    static func tokens(_ normalized: String) -> [String] {
        normalized.split { !$0.isLetter && !$0.isNumber }.map(String.init)
    }

    // MARK: - Steps

    /// NFKC, drop invisible characters and combining marks, lowercase, then map
    /// Turkish letters and Cyrillic/Greek look-alikes to ASCII.
    private static func foldCharacters(_ input: String) -> String {
        // Lowercase before decomposing: "İ" lowercases to "i" + U+0307, and the
        // stray combining dot must be dropped or it never equals a plain "i".
        let lowered = (input as NSString).precomposedStringWithCompatibilityMapping
            .lowercased()
            .decomposedStringWithCanonicalMapping
        var out = String.UnicodeScalarView()
        for scalar in lowered.unicodeScalars {
            switch scalar.properties.generalCategory {
            case .format, .nonspacingMark, .enclosingMark: continue
            default: break
            }
            if invisibleLetters.contains(scalar.value) { continue }
            out.append(foldMap[scalar] ?? scalar)
        }
        return String(out)
    }

    /// "b a h i s" -> "bahis". Needs three or more single letters in a row.
    private static func joinSpacedLetters(_ s: String) -> String {
        var out: [String] = [], run: [String] = []
        func flush() {
            if run.count >= 3 { out.append(run.joined()) } else { out.append(contentsOf: run) }
            run.removeAll()
        }
        for token in s.split(whereSeparator: \.isWhitespace).map(String.init) {
            if token.count == 1, token.first!.isLetter { run.append(token) } else { flush(); out.append(token) }
        }
        flush()
        return out.joined(separator: " ")
    }

    // MARK: - Tables

    /// Fillers that render as nothing but are not in the Unicode "format" category.
    private static let invisibleLetters: Set<UInt32> = [0x115F, 0x1160, 0x3164, 0xFFA0]

    private static let foldMap: [Unicode.Scalar: Unicode.Scalar] = [
        "ı": "i",
        // Cyrillic look-alikes
        "а": "a", "в": "b", "с": "c", "ԁ": "d", "е": "e", "һ": "h", "н": "h", "і": "i", "ј": "j",
        "к": "k", "м": "m", "о": "o", "р": "p", "ѕ": "s", "т": "t", "у": "y", "х": "x",
        // Greek look-alikes
        "α": "a", "ε": "e", "ι": "i", "κ": "k", "ν": "v", "ο": "o", "ρ": "p", "τ": "t",
    ]

    private static let leet: [Character: Character] = [
        "4": "a", "@": "a", "3": "e", "1": "i", "!": "i", "0": "o", "5": "s", "$": "s", "7": "t",
    ]

    // One or two look-alike symbols between letters: "b4his", "b00nus", "c@sino".
    private static let leetRun = regex("(?<=[a-z])[431057@$!]{1,2}(?=[a-z])")
    // Three or more single letters joined by punctuation: "b.a.h.i.s", "b-a-h-i-s".
    private static let separatedLetters = regex("(?<![a-z0-9])(?:[a-z][-.*·•|/,+~]){2,}[a-z](?![a-z0-9])")
    // "bahiiiis" -> "bahis"; "w" is left alone so "www." survives.
    private static let stretchedLetter = regex("([a-vx-z])\\1{2,}")

    private static func regex(_ pattern: String) -> NSRegularExpression {
        // Patterns are compile-time literals covered by SharedTests.
        try! NSRegularExpression(pattern: pattern)
    }

    private static func replace(_ re: NSRegularExpression, in s: String, with transform: (String) -> String) -> String {
        let source = s as NSString
        let result = NSMutableString(string: s)
        for match in re.matches(in: s, range: NSRange(location: 0, length: source.length)).reversed() {
            result.replaceCharacters(in: match.range, with: transform(source.substring(with: match.range)))
        }
        return result as String
    }
}
