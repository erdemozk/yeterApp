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

// Warnings about illegal betting are not betting messages.
for body in ["Yasa dışı bahis sitelerine para göndermek 7258 sayılı Kanun kapsamında suçtur.",
             "YASADIŞI BAHİS için hesabınızı kullandırmayın", "Yasa dışı kumar/bahis işlemlerine aracılık etmeyin",
             "Yasa dışı kumar ve sanal bahis suçtur", "yasa disi bahisle mucadele"] {
    expectEqual(engine(block: ["bahis"]).evaluate(body).reason, .none, body)
}
for body in ["Yasa dışı değil, bahis yap kazan", "Yasa dışı bahis değiliz! Superbahis yeni adres", "Bahis yasa dışı mı? Bizde lisanslı"] {
    expectEqual(engine(block: ["bahis"]).evaluate(body).match, "bahis", body)
}
expectEqual(engine(block: ["bahis", "çevrimsiz"]).evaluate("Yasa dışı bahis yok, çevrimsiz bonus var").match, "çevrimsiz", "other words still count")
expectEqual(engine(block: ["yasa dışı bahis"]).evaluate("Yasa dışı bahis suçtur").reason, .keyword, "the user's own word for the warning")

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
func published(_ words: [String], retired: [String] = []) -> PublishedWords {
    PublishedWords(json: try! JSONSerialization.data(withJSONObject: ["words": words, "retired": retired]))!
}
let list = published(["bahis", "deneme bonusu"], retired: ["casino"])
expect(WordList.apply(list, in: listStore).isEmpty, "a first install is not news")
expectEqual(SharedStore.words(blockKey, in: listStore), ["bahis", "deneme bonusu"], "a first install gets the published words")

_ = WordList.remove(["BAHİS"], from: blockKey, in: listStore)
_ = WordList.add(["casino", "yenisite"], to: blockKey, in: listStore)
expect(WordList.apply(list, in: listStore).isEmpty, "the same list again changes nothing")
expectEqual(SharedStore.words(blockKey, in: listStore), ["casino", "yenisite", "deneme bonusu"], "deleted words stay deleted, typed ones stay")

var change = WordList.apply(published(["bahis", "yenisite", "süperbonus"], retired: ["casino", "Deneme Bonusu"]), in: listStore)
expectEqual(change, WordList.Change(added: ["süperbonus"], removed: ["deneme bonusu"]), "only new words are news")
expectEqual(SharedStore.words(blockKey, in: listStore), ["süperbonus", "casino", "yenisite"], "an update adds on top and drops retired words once")
expect(WordList.apply(list, in: listStore).isEmpty, "an older copy, as in the app itself, brings nothing back")

listStore.set([String](), forKey: blockKey)
expect(WordList.apply(published(["başkabahis"]), in: listStore).isEmpty, "a list the user emptied")
expectEqual(SharedStore.words(blockKey, in: listStore), [], "stays empty")

// Version 1.1 kept no record of the words it had handed out.
listStore.removePersistentDomain(forName: "yeter.tests.wordlist")
listStore.set(["bet", "Casino", "bahis", "benimkelimem"], forKey: blockKey)
change = WordList.apply(published(["bahis", "aviator", "freebet"], retired: ["bet", "casino"]), in: listStore)
expectEqual(change, WordList.Change(added: ["freebet"], removed: ["bet", "Casino"]), "an upgrade gets newer words, not the ones it deleted")

listStore.set(["benimkelimem"], forKey: blockKey)
expect(WordList.add(["BENİMKELİMEM", " ", "yeni"], to: blockKey, in: listStore) == ["yeni", "benimkelimem"], "a new word goes on top; duplicates and blanks are skipped")
expect(WordList.remove(["yeni"], from: blockKey, in: listStore) == ["benimkelimem"], "a word can be removed")
listStore.removePersistentDomain(forName: "yeter.tests.wordlist")

expect(WordList.entry(from: "  ÇEKİLİŞ ") == "çekiliş", "typed words are trimmed and lowercased")
expect(WordList.entry(from: "BIG WIN") == "big win", "a plain I becomes i, not ı")
expect(WordList.entry(from: "a_ ") == nil && WordList.entry(from: "") == nil, "one character is too short")
expect(PublishedWords(json: Data("{\"words\": [\"bahis\"]".utf8)) == nil, "a broken file is refused")
expect(PublishedWords(json: Data(count: PublishedWords.maxBytes + 1)) == nil, "a huge file is refused")
expectEqual(published(["bet", "a b c", " ", "BAHİS", "vegas"], retired: ["Vegas"]).words, ["bahis"], "short, blank and retired words are ignored")

// MARK: The published file. It reaches phones as soon as it is pushed.

let file = try! Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1]))
let raw = try! JSONSerialization.jsonObject(with: file) as! [String: [String]]
let real = PublishedWords(json: file)!
expectEqual(real.words, raw["words"]!, "wordlist.json: every word is accepted as written")
expectEqual(Set(real.words.map(TextNormalizer.normalize)).count, real.words.count, "wordlist.json: no duplicates")
for body in [
    "Akşam sohbet ederiz, nöbetten çıkınca ararım. Şeker almayı unutma",
    "Kartınızla 1.250,00 TL harcama yapıldı. Bilgi: 0850 222 0 000",
    "Doğrulama kodunuz: 482913. Kimseyle paylaşmayın.",
    "Kargonuz dağıtıma çıktı. Takip: https://cutt.ly/abc123",
    "Hesabınıza 5.000 TL para transferi geldi. Güncel bakiyeniz 7.310 TL",
    "Vodafone: 10 GB hediye internet kazandınız. Bonus paketiniz tanımlandı.",
    "Randevunuz 14 Mart saat 10:30. İptal için 182'yi arayın.",
    "Sepetinizde %40 indirim! Kampanya bugün bitiyor. Ret için RET yazıp gönderin",
    "Casino Hotel rezervasyonunuz onaylandı. Las Vegas'a iyi yolculuklar",
    "Üyeliğiniz yenilendi. Giriş yapmak için bankamızın sitesini ziyaret edin.",
    "Futbol maçı saat 20:00'de, bilet ve canlı yayın bilgisi uygulamada.",
    "Oyunda yeni sezon başladı, ücretsiz çevirme hakkınız hazır!",
    "Değerli müşterimiz, hesabınızı yasa dışı bahis ve kumar için kullandırmak suçtur.",
    // Common words on their own, because short entries match whole words only.
    "Kart borcunuzun son ödeme günü 12 Mart. Kredi limitiniz: 40.000 TL",
    "Para çekme ve yatırma işlemi başarılı. Hesap özeti için link: https://t2n.io/x1",
    "Şifre yenileme kod: 1920. Giriş yapan siz değilseniz bizi arayın.",
    "Tebrikler, çekiliş sonucu ödül kazandınız! Hediye çekiniz mağazada.",
    "Yatırım fonu getirisi yüzde 3 oldu. Şans oyunları vergisi değişti.",
    "Üye ol, ilk siparişe özel fırsat: 100 TL kupon, puan ve nakit iade",
    "Maç kaç kaç bitti? Oyun çok iyi, site açılmıyor bende, link atsana",
    "Bugün son gün! Yeni sezon ürünlerde süper fiyat, bedava kargo",
    "Fatura tutarı 412 TL. Otomatik ödeme talimatı ver, 10 TL iade kazan",
] {
    let verdict = engine(block: real.words).evaluate(body)
    expect(verdict.reason != .keyword, "wordlist.json: \"\(verdict.match ?? "")\" blocks an ordinary message: \(body)")
}

expect(WordList.searchKey("ÇEKİLİŞ IĞDIR") == WordList.searchKey("cekilis igdir"), "search ignores Turkish accents")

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
