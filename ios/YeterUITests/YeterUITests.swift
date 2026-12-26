import XCTest

/// Drives the app the way a person does, in Turkish. The Debug-only `--reset-store`
/// argument starts it with a fresh install's word list. One class per area, because
/// Xcode runs classes, not methods, in parallel.
class YeterUITestCase: XCTestCase {
    let app = XCUIApplication()

    override func setUp() {
        continueAfterFailure = false
    }

    func launch(reset: Bool = true, onboardingShown: Bool = true) {
        app.launchArguments = ["-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-onboardingShown", onboardingShown ? "YES" : "NO"]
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
        expectWordCount(18, "a new install starts with the 18 default words")

        addWord("ÇEKİLİŞ")
        XCTAssert(app.staticTexts["çekiliş"].waitForExistence(timeout: 5), "added on top, in lowercase")

        addWord("cekilis")
        XCTAssert(app.alerts["'çekiliş' zaten listede"].waitForExistence(timeout: 5))
        app.alerts.buttons["Tamam"].tap()

        addWord("a")
        XCTAssert(app.alerts["En az 2 karakter gir"].waitForExistence(timeout: 5))
        app.alerts.buttons["Tamam"].tap()

        launch(reset: false)
        expectWordCount(19, "the word is still there after a restart")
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
        expectWordCount(16, "two words are gone")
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
        XCTAssert(verdict.hasPrefix("Önemsiz'e düşer, Yapay zekâya göre spam olma ihtimali %"), verdict)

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
        launch(onboardingShown: false)
        XCTAssert(app.staticTexts["Yeter'e Hoş Geldin"].waitForExistence(timeout: 10))
        let next = app.buttons["continue"]
        for _ in 0..<3 { next.tap() }
        XCTAssert(app.buttons["Başla"].waitForExistence(timeout: 5))
    }
}
