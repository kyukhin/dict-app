import XCTest

/// 0408, #413: the drill's gap question in Russian, Spanish and Greek
/// (Arabic: `ArabicLocalizationTests.testGapRightToLeft`). The UI language
/// comes from `-AppleLanguages`; `-drillGaps` asks κάνω's imperative εσύ as a
/// gap question. Each test checks "Fill the gap" and the word VoiceOver reads
/// at the gap in the UI language, the citation and the translation, that the
/// tense line waits for the answer, and attaches a screenshot. The expected
/// texts are the catalog's (`exercise.gap.title`, `exercise.gap.blank`).
final class GapLocalizationTests: XCTestCase {

    private var app: XCUIApplication!

    private func launch(language: String) {
        continueAfterFailure = false
        app = LibreDictApp()
        app.launchArguments = ["-disableReviewPrompt", "-resetData", "-learningAnswerHints", "-learningSeed", "168",
                               "-learningLanguages", "ell", "-learningLists", "ky-ell-a1", "-drillLength", "1",
                               "-drillPlan", "κάνω|imperativeSimple.active|2sg", "-drillGaps", "-learning_answer_mode", "choice",
                               "-AppleLanguages", "(\(language))", "-AppleLocale", language]
            + UITestHelpers.packArguments("ell")
        app.launchEnvironment["OS_ACTIVITY_MODE"] = "disable"
        XCUIDevice.shared.orientation = .portrait
        app.launch()
    }

    private func checkGapQuestion(title: String, blank: String, shot: String) throws {
        XCTAssertTrue(app.waitForDictionariesReady(), "Search screen after launch")
        let learnPage = TabBarPage(app: app).tapLearnTab()
        XCTAssertTrue(learnPage.waitForHome(timeout: TestData.Timeouts.long), "the Learn home")
        let drill = learnPage.openConjugation()
        drill.start()
        XCTAssertTrue(drill.waitForGapQuestion(), "a gap question")
        XCTAssertEqual(drill.gapTitle.label, title, "Fill the gap in the UI language")
        let label = drill.gapSentence.label
        XCTAssertTrue(label.contains(blank), "VoiceOver reads the gap as \(blank): \(label)")
        XCTAssertFalse(label.contains("blank"), "no English word left: \(label)")
        XCTAssertTrue(label.hasSuffix("κάνω"), "the citation last: \(label)")
        XCTAssertFalse(label.contains("Κάνε"), "the form is left out: \(label)")
        XCTAssertTrue(drill.gapHint.exists, "the translation")
        XCTAssertEqual(drill.run.options.count, 4, "the options as today")
        XCTAssertFalse(drill.promptTense.exists, "the tense waits for the answer")
        let window = app.windows.firstMatch.frame
        XCTAssertLessThanOrEqual(drill.gapSentence.frame.maxX, window.maxX + 0.5, "the sentence wraps inside the window")
        attachScreenshot(shot)
        XCTAssertEqual(drill.answer(right: true), "right")
        XCTAssertTrue(drill.promptTense.waitForExistence(timeout: TestData.Timeouts.medium), "the tense line after the answer")
        XCTAssertTrue(drill.example.waitForExistence(timeout: TestData.Timeouts.medium), "the full sentence")
    }

    func testGapQuestionInRussian() throws {
        launch(language: "ru")
        try checkGapQuestion(title: "Заполните пропуск", blank: "пропуск", shot: "gap question (ru)")
    }

    func testGapQuestionInSpanish() throws {
        launch(language: "es")
        try checkGapQuestion(title: "Rellena el hueco", blank: "hueco", shot: "gap question (es)")
    }

    func testGapQuestionInGreek() throws {
        launch(language: "el")
        try checkGapQuestion(title: "Συμπληρώστε το κενό", blank: "κενό", shot: "gap question (el)")
    }

    private func attachScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
