// Host tests for ios/Shared. Run with `yarn test:native` (no simulator needed).
import CoreML
import Foundation
import NaturalLanguage

var failures = 0
func expect(_ condition: Bool, _ message: String, line: Int = #line) {
    if !condition { failures += 1; print("FAIL line \(line): \(message)") }
}
func expectEqual<T: Equatable>(_ a: T, _ b: T, _ what: String = "", line: Int = #line) {
    expect(a == b, "\(what) got \(a), want \(b)", line: line)
}

// MARK: Normalizer

for variant in ["BAHİS", "bahıs", "Bahis", "b4his", "bаhis", "ba\u{200B}his", "ba\u{00AD}his", "b-a-h-i-s",
                "b.a.h.i.s", "b a h i s", "b_a_h_i_s", "ｂａｈｉｓ", "bahiiiis", "b@his", "bah!s"] {
    expectEqual(TextNormalizer.normalize(variant), "bahis", variant)
}
expectEqual(TextNormalizer.normalize("b00nus"), "bonus")
expectEqual(TextNormalizer.normalize("ÇEKİLİŞ KAZANCI ığüşöç"), "cekilis kazanci igusoc")
expectEqual(TextNormalizer.normalize("https://www.cutt.ly/a1"), "https://www.cutt.ly/a1")
expectEqual(TextNormalizer.normalize("Kod: 482913, 1.250,00 TL"), "kod: 482913, 1.250,00 tl")
expectEqual(TextNormalizer.normalize("500TL 10.000 TL"), "500tl 10.000 tl")
expectEqual(TextNormalizer.normalize("T.C. Kimlik"), "t.c. kimlik")
expectEqual(TextNormalizer.normalize(" \n\u{200B} "), "")

// MARK: Word matching

func hits(_ word: String, _ body: String) -> Bool {
    let text = TextNormalizer.normalize(body)
    return SpamEngine.matches(word, text: text, tokens: Set(TextNormalizer.tokens(text)))
}
for body in ["Akşam sohbet ederiz, elbette", "Nöbetçi eczane", "Diyabet kontrolü", "Rekabet Kurumu"] {
    expect(!hits("bet", body), "bet hit: \(body)")
}
expect(!hits("dice", "Ben simdi gidicem"), "dice hit gidicem")
expect(!hits("a", "Akşam arar mısın"), "a one-letter word must not match inside words")
expect(hits("bet", "Süper BET sitesi"), "bet as a word")
expect(hits("ptt", "PTT'den kargonuz var"), "short word before an apostrophe")
expect(hits("bahis", "SÜPERBAHİS'te bahisler"), "long words match inside words")
expect(hits("BAHİS", "bahis"), "list word is normalized too")
expect(hits("cutt.ly", "tikla https://cutt.ly/x1"), "domains match")
expect(!hits("  ", "herhangi"), "blank words never match")

// MARK: Decision order

func engine(block: [String] = [], allow: [String] = [], samples: [LabeledMessage] = []) -> SpamEngine {
    SpamEngine(blockWords: block, allowWords: allow, samples: samples, model: nil)
}
let campaign = "Sayın üyemiz hesabınıza 750 TL tanımlandı, çekim için giriş yapın https://abc12.com/x"
let resend = "Sayin uyemiz hesabiniza 1.500 TL tanimlandi, cekim icin giris yapin https://zz9.net/q7"
let bank = "Sayın müşterimiz kredi kartı ekstreniz hazır, son ödeme tarihi 12.01.2027, tutar 1.250 TL"

expectEqual(engine(block: ["bahis"]).evaluate("BAHİS sitesi"), SpamVerdict(isJunk: true, reason: .keyword, match: "bahis"))
expectEqual(engine(block: ["bahis"], allow: ["banka"]).evaluate("Banka: bahis harcaması").reason, .allowWord)
expectEqual(engine().evaluate("merhaba"), SpamVerdict(isJunk: false, reason: .none))
expectEqual(engine(block: ["bahis"]).evaluate(""), SpamVerdict(isJunk: false, reason: .none))

let reported = [LabeledMessage(text: campaign, label: .spam)]
expectEqual(engine(samples: reported).evaluate(resend).reason, .userSpam, "same template, new amount and link")
expect(!engine(samples: reported).evaluate(bank).isJunk, "unrelated message must pass")
expect(!engine(samples: [LabeledMessage(text: "Tamam", label: .spam)]).evaluate("Tamam canım geliyorum").isJunk, "short samples need equality")
expect(engine(samples: [LabeledMessage(text: "Tamam", label: .spam)]).evaluate("TAMAM").isJunk, "short exact sample")
let safe = [LabeledMessage(text: campaign, label: .ham)]
expectEqual(engine(block: ["cekim"], samples: safe).evaluate(resend).reason, .userHam, "safe sample beats a blocked word")
expectEqual(engine(allow: ["cekim"], samples: reported).evaluate(resend).reason, .allowWord)

// MARK: Word lists

let listStore = UserDefaults(suiteName: "yeter.tests.wordlist")!
listStore.removePersistentDomain(forName: "yeter.tests.wordlist")
let blockKey = SharedStore.Key.words
var seeded = WordList.seed(DefaultWords.current, retired: DefaultWords.retired, version: DefaultWords.version, in: listStore)
expect(seeded.words == DefaultWords.current && seeded.removed.isEmpty, "a first install gets the defaults")
listStore.set([String](), forKey: blockKey)
seeded = WordList.seed(DefaultWords.current, retired: DefaultWords.retired, version: DefaultWords.version, in: listStore)
expect(seeded.words.isEmpty, "a list the user emptied stays empty")
listStore.removeObject(forKey: SharedStore.Key.defaultsVersion)
listStore.set(["bet", "Casino", "benimkelimem"], forKey: blockKey)
seeded = WordList.seed(DefaultWords.current, retired: DefaultWords.retired, version: DefaultWords.version, in: listStore)
expect(seeded.words == ["benimkelimem"] && seeded.removed == ["bet", "Casino"], "an upgrade drops retired words only")
expect(WordList.add(["BENİMKELİMEM", " ", "yeni"], to: blockKey, in: listStore) == ["yeni", "benimkelimem"], "a new word goes on top; duplicates and blanks are skipped")
expect(WordList.remove(["yeni"], from: blockKey, in: listStore) == ["benimkelimem"], "a word can be removed")
listStore.removePersistentDomain(forName: "yeter.tests.wordlist")

expect(WordList.entry(from: "  ÇEKİLİŞ ") == "çekiliş", "typed words are trimmed and lowercased")
expect(WordList.entry(from: "BIG WIN") == "big win", "a plain I becomes i, not ı")
expect(WordList.entry(from: "a_ ") == nil && WordList.entry(from: "") == nil, "one character is too short")
expect(WordList.searchKey("ÇEKİLİŞ IĞDIR") == WordList.searchKey("cekilis igdir"), "search ignores Turkish accents")

// The React Native app still has its own copy of the default words.
if let js = try? String(contentsOfFile: "../src/constants/defaultList.js", encoding: .utf8) {
    let lists = js.components(separatedBy: " = [").dropFirst().map { part in
        part.components(separatedBy: "];")[0].components(separatedBy: "'").enumerated().filter { $0.offset % 2 == 1 }.map(\.element)
    }
    expect(lists == [DefaultWords.current, DefaultWords.retired], "defaultList.js differs from DefaultWords.swift")
    expect(js.contains("DEFAULTS_VERSION = \(DefaultWords.version);"), "DEFAULTS_VERSION differs from DefaultWords.version")
}

// MARK: The shipped model

// Obvious cases only: a retrained model that fails one of these is broken.
// ml/run.sh does the real evaluation.
let modelURL = URL(fileURLWithPath: "MessageFilterExtension/YeterML.mlmodel")
let model = try NLModel(mlModel: MLModel(contentsOf: MLModel.compileModel(at: modelURL)))
let shipped = SpamEngine(blockWords: [], allowWords: [], samples: [], model: model)
for body in ["Akşam sohbet ederiz, elbette gelirim", "Yarın nöbetçiyim, çıkışta ararım seni", "Müsait misin?", "Tamam", "",
             "Kargonuz dağıtıma çıkmıştır. Takip: https://tinyurl.com/abc123", "e-Devlet şifreniz: 5521. Kimseyle paylaşmayınız.",
             "Your verification code is 482913.", "Diyabet kontrol randevunuz 12 Ocak saat 10:30'da"] {
    let verdict = shipped.evaluate(body)
    expect(!verdict.isJunk, "model junked: \(body) (\(verdict.score ?? 0))")
}
for body in ["DENEME BONUSU SENİN! 500 TL ÇEVRİMSİZ ÇEKİM İÇİN GİRİŞ YAP https://xbet12.com/a",
             "300 freespin + %100 yatırım bonusu, hemen üye ol https://cutt.ly/abc",
             "b0nus kazandin! 1000 tl yatirim sartsiz, cekim icin tikla rb.gy/q9"] {
    let verdict = shipped.evaluate(body)
    expect(verdict.reason == .model, "model missed: \(body) (\(verdict.score ?? 0))")
}

// MARK: Store

let suite = "yeter.shared.tests"
let store = UserDefaults(suiteName: suite)!
store.removePersistentDomain(forName: suite)
SharedStore.addSamples([LabeledMessage(text: " x ", label: .spam), LabeledMessage(text: "", label: .spam)], in: store)
expectEqual(SharedStore.samples(in: store), [LabeledMessage(text: "x", label: .spam)])
SharedStore.addSamples([LabeledMessage(text: "x", label: .ham)], in: store)
expectEqual(SharedStore.samples(in: store), [LabeledMessage(text: "x", label: .ham)], "relabel replaces")
SharedStore.addSamples((0..<600).map { LabeledMessage(text: "m\($0)", label: .spam) }, in: store)
expectEqual(SharedStore.samples(in: store).count, SharedStore.maxSamples)
expectEqual(SharedStore.samples(in: store).last?.text, "m599")
SharedStore.clearSamples(in: store)
expectEqual(SharedStore.samples(in: store).count, 0)
store.removePersistentDomain(forName: suite)

// MARK: Counters

var counters = BlockCounters()
counters.add(.keyword); counters.add(.model); counters.add(.sample)
expectEqual(counters, BlockCounters(total: 3, byKeyword: 1, byML: 1, bySample: 1))

// MARK: Speed with a full sample store (the filter runs this for each message)

let full = (0..<SharedStore.maxSamples).map { LabeledMessage(text: "\(campaign) \($0) örnek mesaj \($0 * 7) farklı metin", label: .spam) }
let start = Date()
_ = engine(block: (0..<200).map { "kelime\($0)" }, samples: full).evaluate(bank)
let ms = Date().timeIntervalSince(start) * 1000
print(String(format: "evaluate with %d samples: %.0f ms", full.count, ms))
expect(ms < 1000, "evaluate too slow")

print(failures == 0 ? "native tests passed" : "\(failures) native test(s) failed")
exit(failures == 0 ? 0 : 1)
