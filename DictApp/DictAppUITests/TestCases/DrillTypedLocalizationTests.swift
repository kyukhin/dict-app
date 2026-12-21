import XCTest

/// 0408, #408: the conjugation drill's typed question in every UI language (ru, es, el, ar).
/// Strict accents, κάνω's imperative εσύ twice. Each test checks the field's placeholder, Check and
/// "Don't know", that a wrong text gets "Right answer" and the
/// "You typed" line in the UI language (right to left and U+200F in Arabic), that no option shows,
/// and attaches screenshots. The expected texts are the catalog's (`exercise.typeForm`,
/// `exercise.check`, `exercise.dontKnow`, `exercise.rightAnswer`).
final class DrillTypedLocalizationTests: XCTestCase {

    private var app: XCUIApplication!

    private struct Texts {
        let language: String
        let placeholder: String
        let check: String
        let dontKnow: String
        let rightAnswer: String
        let youTyped: String
    }

    private static let ru = Texts(language: "ru", placeholder: "Введите форму", check: "Проверить", dontKnow: "Не знаю",
                                  rightAnswer: "Правильный ответ", youTyped: "Вы ввели")
    private static let es = Texts(language: "es", placeholder: "Escribe la forma", check: "Comprobar",
                                  dontKnow: "No lo sé", rightAnswer: "Respuesta correcta", youTyped: "Escribiste")
    private static let el = Texts(language: "el", placeholder: "Γράψτε τη μορφή", check: "Έλεγχος", dontKnow: "Δεν ξέρω",
                                  rightAnswer: "Σωστή απάντηση", youTyped: "Γράψατε")
    private static let ar = Texts(language: "ar", placeholder: "اكتب الصيغة", check: "تحقّق", dontKnow: "لا أعرف",
                                  rightAnswer: "الإجابة الصحيحة", youTyped: "كتبت")

    private func launch(_ texts: Texts) {
        continueAfterFailure = false
        app = LibreDictApp()
        let cell = "κάνω|imperativeSimple.active|2sg"
        app.launchArguments = ["-disableReviewPrompt", "-resetData", "-learningAnswerHints", "-learningSeed", "168",
                               "-learningLanguages", "ell", "-learningLists", "ky-ell-a1", "-drillLength", "2",
                               "-drillPlan", "\(cell);\(cell)", "-learning_answer_mode", "strict",
                               "-AppleLanguages", "(\(texts.language))", "-AppleLocale", texts.language]
            + UITestHelpers.packArguments("ell")
        app.launchEnvironment["OS_ACTIVITY_MODE"] = "disable"
        XCUIDevice.shared.orientation = .portrait
        app.launch()
    }

    override func tearDownWithError() throws {
        // A persisted language must not bleed into the next suite.
        if let app {
            app.terminate()
            let cleanup = LibreDictApp()
            cleanup.launchArguments += ["-disableReviewPrompt", "-AppleLanguages", "(en)", "-resetData"]
            cleanup.launch()
            cleanup.terminate()
        }
        app = nil
    }

    private func attachScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func checkTypedQuestion(_ texts: Texts) throws {
        launch(texts)
        XCTAssertTrue(app.waitForDictionariesReady(), "Search screen after launch")
        let learnPage = TabBarPage(app: app).tapLearnTab()
        XCTAssertTrue(learnPage.waitForHome(timeout: TestData.Timeouts.long), "the Learn home")
        let drill = learnPage.openConjugation()
        drill.start()
        let run = drill.run
        XCTAssertTrue(drill.waitForQuestion(), "question 1")
        XCTAssertTrue(run.answerField.waitForExistence(timeout: TestData.Timeouts.medium), "the field")
        XCTAssertEqual(run.answerField.placeholderValue, texts.placeholder, "the placeholder in the UI language")
        XCTAssertEqual(run.checkButton.label, texts.check, "Check in the UI language")
        XCTAssertEqual(run.dontKnowButton.label, texts.dontKnow, "Don't know in the UI language")
        XCTAssertTrue(run.options.isEmpty, "no options")
        XCTAssertTrue(drill.promptTense.exists && drill.promptPerson.exists, "the tense line stays")
        let window = app.windows.firstMatch.frame
        if texts.language == "ar" {
            XCTAssertGreaterThan(drill.promptTense.frame.maxX, window.maxX - 40, "RTL: the tense line starts on the right")
        }
        attachScreenshot("typed drill question (\(texts.language))")

        // A text that is no form: wrong, with the right answer and the typed line.
        run.type("xyz")
        XCTAssertEqual(run.waitForFeedback(), "wrong")
        XCTAssertTrue(run.feedbackText.contains(texts.rightAnswer), run.feedbackText)
        XCTAssertFalse(run.feedbackText.contains("Right answer"), "no English left: \(run.feedbackText)")
        XCTAssertFalse(run.youChose.exists, "a typed answer has no You chose line")
        XCTAssertTrue(run.typedDiff.waitForExistence(timeout: TestData.Timeouts.short), "the typed line")
        let line = run.typedDiff.label
        XCTAssertTrue(line.contains("xyz"), line)
        XCTAssertTrue(line.contains(texts.youTyped), "the typed line in the UI language: \(line)")
        XCTAssertFalse(line.contains("%") || line.contains("You typed") || line.contains("differ"), line)
        if texts.language == "ar" {
            XCTAssertEqual(line.unicodeScalars.first, "\u{200F}", "Arabic starts with U+200F: \(line)")
            XCTAssertTrue(run.feedbackText.contains("\u{200F}" + texts.rightAnswer), "Arabic line starts with U+200F: \(run.feedbackText)")
        }
        attachScreenshot("typed drill, wrong answer (\(texts.language))")
        run.tapContinue()

        // The right form is right, with no typed line.
        XCTAssertTrue(drill.waitForQuestion(), "question 2")
        XCTAssertEqual(run.answerField.placeholderValue, texts.placeholder)
        run.typeExpected()
        XCTAssertEqual(run.waitForFeedback(), "right")
        XCTAssertFalse(run.typedDiff.exists, "a right answer has no typed line")
        XCTAssertTrue(drill.tenseTable.waitForExistence(timeout: TestData.Timeouts.medium), "the whole tense")
    }

    func testTypedQuestionInRussian() throws { try checkTypedQuestion(Self.ru) }
    func testTypedQuestionInSpanish() throws { try checkTypedQuestion(Self.es) }
    func testTypedQuestionInGreek() throws { try checkTypedQuestion(Self.el) }
    func testTypedQuestionInArabic() throws { try checkTypedQuestion(Self.ar) }
}
