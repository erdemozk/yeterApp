import XCTest

/// Drives the app the way a person does, in Turkish. The Debug-only `--reset-store`
/// argument starts it with a fresh install's word list. One class per area, because
/// Xcode runs classes, not methods, in parallel.
class YeterUITestCase: XCTestCase {
    let app = XCUIApplication()

    override func setUp() {
        continueAfterFailure = false
    }

    /// `skipOnboarding` overrides the stored flag for the whole run, so a test that finishes
    /// the introduction must not use it. `wordList` stands in for the list on GitHub;
    /// without it the app stays offline.
    func launch(reset: Bool = true, skipOnboarding: Bool = true, wordList: String? = nil) {
        app.launchEnvironment["WORDLIST_URL"] = wordList.map { "data:application/json;base64," + Data($0.utf8).base64EncodedString() } ?? ""
        app.launchArguments = ["-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR"]
        if skipOnboarding { app.launchArguments += ["-onboardingShown", "YES"] }
        if reset { app.launchArguments.append("--reset-store") }
        app.launch()
    }

    func addWord(_ word: String) {
        app.navigationBars.buttons["Ekle"].tap()
        let alert = app.alerts.firstMatch
        XCTAssert(alert.waitForExistence(timeout: 5))
        alert.textFields.firstMatch.typeText(word)
        alert.buttons["Ekle"].tap()
    }

    func check(_ message: String) -> String {
        let field = app.descendants(matching: .any)["message"].firstMatch
        XCTAssert(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText(message)
        app.buttons["Test et"].tap()
        let verdict = app.descendants(matching: .any)["verdict"].firstMatch
        XCTAssert(verdict.waitForExistence(timeout: 10), "no verdict")
        return verdict.label
    }

    /// How many words a new install starts with. Read from the file, which changes often.
    let published: Int = {
        let file = URL(fileURLWithPath: #filePath).appending(path: "../../../wordlist.json").standardizedFileURL
        let list = try! JSONSerialization.jsonObject(with: Data(contentsOf: file)) as! [String: [String]]
        return list["words"]!.count
    }()

    /// The number on the status card: how many words are blocked.
    func expectWordCount(_ count: Int, _ message: String, line: UInt = #line) {
        let card = app.descendants(matching: .any)["statusCard"].firstMatch
        let shown = expectation(for: NSPredicate(format: "label CONTAINS %@", "\(count), engelli kelime"), evaluatedWith: card)
        XCTAssertEqual(XCTWaiter.wait(for: [shown], timeout: 10), .completed, message, line: line)
    }
}

final class WordListUITests: YeterUITestCase {
    func testAddsAWordOnceAndRejectsShortOnes() {
        launch()
        expectWordCount(published, "a new install starts with the published words")

        addWord("ÇEKİLİŞ")
        XCTAssert(app.staticTexts["çekiliş"].waitForExistence(timeout: 5), "added on top, in lowercase")

        addWord("cekilis")
        XCTAssert(app.alerts["'çekiliş' zaten listede"].waitForExistence(timeout: 5))
        app.alerts.buttons["Tamam"].tap()

        addWord("a")
        XCTAssert(app.alerts["En az 2 karakter gir"].waitForExistence(timeout: 5))
        app.alerts.buttons["Tamam"].tap()

        launch(reset: false)
        expectWordCount(published + 1, "the word is still there after a restart")
    }
}

final class WordListUpdateUITests: YeterUITestCase {
    private let update = #"{"words": ["bahis", "yenibahis2027", "süperbonus"], "retired": ["aviator"]}"#

    func testUpdatesTheListAndSaysWhatChanged() {
        launch(wordList: update)
        let news = app.alerts["Kelime listesi güncellendi"]
        XCTAssert(news.waitForExistence(timeout: 10))
        XCTAssert(news.staticTexts.containing(NSPredicate(format: "label CONTAINS 'yenibahis2027, süperbonus' AND label CONTAINS 'aviator'")).firstMatch.exists)

        // Not dismissed: it must survive until the user has read it.
        launch(reset: false)
        XCTAssert(news.waitForExistence(timeout: 10))
        news.buttons["Tamam"].tap()
        expectWordCount(published + 1, "two new, one retired")
        XCTAssert(app.staticTexts["yenibahis2027"].exists)
        XCTAssertFalse(app.staticTexts["aviator"].exists)
    }

    func testUpdatesCanBeTurnedOff() {
        launch()
        toggleUpdates()

        launch(reset: false, wordList: update)
        expectWordCount(published, "no update while it is off")
        toggleUpdates()
        XCTAssert(app.alerts["Kelime listesi güncellendi"].waitForExistence(timeout: 10), "turning it on checks at once")
    }

    private func toggleUpdates() {
        app.navigationBars.buttons["Diğer"].tap()
        app.buttons.containing(NSPredicate(format: "label CONTAINS 'Listeyi Otomatik Güncelle'")).firstMatch.tap()
    }
}

final class ListToolsUITests: YeterUITestCase {
    func testSearchIgnoresTurkishAccents() {
        launch()
        app.swipeDown()
        let search = app.searchFields.firstMatch
        XCTAssert(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("CANLI")
        XCTAssert(app.staticTexts["canlı casino"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["bahis"].exists)
    }

    func testStatusCardFoldsWhileTheListIsScrolled() {
        launch()
        expectWordCount(published, "starts open")
        let card = app.descendants(matching: .any)["statusCard"].firstMatch
        let open = card.frame.height
        XCTAssertGreaterThan(open, 150)

        app.staticTexts["freespin"].swipeUp()
        expectWordCount(published, "says the same when folded")
        XCTAssertEqual(card.frame.height, 60, accuracy: 1, "a slim bar once the list is scrolled")

        while !app.staticTexts["bahis"].isHittable { app.swipeDown() }
        app.swipeDown()
        XCTAssertEqual(card.frame.height, open, accuracy: 1, "open again at the top")
    }

    func testDeletesSelectedWords() {
        launch()
        app.navigationBars.buttons["Diğer"].tap()
        app.buttons["Seç"].tap()
        app.staticTexts["bahis"].tap()
        app.staticTexts["freespin"].tap()
        XCTAssert(app.staticTexts["2 seçili"].waitForExistence(timeout: 5))
        app.toolbars.buttons["Sil"].tap()
        let confirm = app.sheets.buttons["Sil"].exists ? app.sheets.buttons["Sil"] : app.buttons.matching(identifier: "Sil").element(boundBy: 1)
        XCTAssert(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        expectWordCount(published - 2, "two words are gone")
        XCTAssertFalse(app.staticTexts["bahis"].exists)
    }
}

final class TesterUITests: YeterUITestCase {
    func testAllowlistIsSeparateAndWins() {
        launch()
        app.segmentedControls.buttons["İzin Verilenler"].tap()
        XCTAssertFalse(app.staticTexts["bahis"].exists)
        addWord("fenerbahçe")
        XCTAssert(app.staticTexts["fenerbahçe"].waitForExistence(timeout: 5))
        app.swipeDown()
        app.buttons["Mesaj test et"].firstMatch.tap()
        XCTAssertEqual(check("Fenerbahce maci icin bahis"), "Normal şekilde gelir, İzin verdiğin 'fenerbahçe' kelimesini içeriyor.")
    }

    /// A percentage proves that the model is in the app and answers: without it the
    /// engine quietly reports that nothing matched.
    func testTesterUsesTheModelAndLearns() {
        launch()
        app.buttons["Mesaj test et"].firstMatch.tap()
        let spam = "300 TL yatirim sartsiz bonus hesabinda, hemen uye ol https://xbet12.com/a"
        let verdict = check(spam)
        XCTAssert(verdict.hasPrefix("İstenmeyen'e düşer, Yapay zekâya göre spam olma ihtimali %"), verdict)

        app.buttons["Bu mesaj ne?, Spam değil"].tap()
        let learned = NSPredicate(format: "label == %@", "Normal şekilde gelir, Spam değil diye işaretlediğin bir mesaja benziyor.")
        let result = app.descendants(matching: .any)["verdict"].firstMatch
        XCTAssertEqual(XCTWaiter.wait(for: [expectation(for: learned, evaluatedWith: result)], timeout: 5), .completed, result.label)
        app.swipeUp()
        XCTAssert(app.staticTexts["1 mesaj öğrettin"].waitForExistence(timeout: 5))
    }
}

final class OnboardingUITests: YeterUITestCase {
    func testOnboardingLeadsHome() {
        launch(skipOnboarding: false)
        XCTAssert(app.staticTexts["Yeter'e Hoş Geldin"].waitForExistence(timeout: 10))
        let next = app.buttons["continue"]
        while !app.buttons["Başla"].exists { next.tap() }

        app.buttons["Başla"].tap()
        XCTAssert(app.navigationBars["Yeter"].waitForExistence(timeout: 5))

        launch(reset: false, skipOnboarding: false)
        XCTAssert(app.navigationBars["Yeter"].waitForExistence(timeout: 10), "the introduction is shown once")

        app.navigationBars.buttons["Diğer"].tap()
        app.buttons["Nasıl kurulur"].tap()
        XCTAssert(next.waitForExistence(timeout: 5))
        while !app.buttons["Başla"].exists { next.tap() }
        app.buttons["Mesajlar Ayarlarını Aç"].tap()
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        XCTAssert(settings.wait(for: .runningForeground, timeout: 10), "the button opens Settings, not a new message")
    }
}
