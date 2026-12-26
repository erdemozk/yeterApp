/// Words every new install starts with. Matching ignores case, Turkish accents and
/// common obfuscation (see TextNormalizer), and words of up to four characters only
/// match as a whole word. Keep entries specific to gambling spam: the model covers
/// the rest, and a blocked word overrides it.
enum DefaultWords {

    /// Raise this when `retired` changes so the clean-up runs again.
    static let version = 2

    static let current = [
        "bahis",
        "canlı casino",
        "freespin",
        "freebet",
        "deneme bonusu",
        "hediyebonus",
        "bonanza",
        "sugar rush",
        "gates of olympus",
        "aviator",
        "betvip",
        "norabahis",
        "istekbet.site",
        "liongiris.com",
        "14aff.com",
        "istek.me",
        "bio2.in",
        "t1.t2m.io",
    ]

    /// Earlier defaults that also blocked everyday messages: "bet" hit "sohbet" and
    /// "nöbet", "dice" hit "gidicem", "casino" hit hotel bookings, "vegas" hit talk
    /// about films, and link shorteners are used by couriers and banks. They are
    /// removed once from lists seeded by older versions.
    static let retired = [
        "bet",
        "free",
        "spin",
        "dice",
        "slot",
        "sweet",
        "sugar",
        "rush",
        "discount",
        "bahsin",
        "vegas",
        "casino",
        "cutt.ly",
        "tinyurl.com",
        "rebrand.ly",
    ]
}
