import XCTest

/// Thrown after `XCTFail` when the typed question never shows.
struct TypedQuestionMissing: Error {}

/// 0408, #442: the marks of a typed answer, "Almost" and the second try, and
/// the retype step, in the Production trainer. English UI, `-resetData`,
/// `-learningFixture due` (Lenient: a familiar production card is typed) and
/// a fixed `-learningSeed`. A slip is a word of the fixture with its last two
/// letters swapped, built here, never a word typed from memory.
final class TypedAnswerFlowTests: XCTestCase {

    var app: XCUIApplication!
    var tabBarPage: TabBarPage!
    var learnPage: LearnPage!

    /// The fixture's words by meaning (Greek A1's translations, #465).
    private static let meanings = ["to write": "γράφω", "house, residence; (family) home": "σπίτι", "water": "νερό",
                                   "good": "καλός", "to be; I am": "είμαι", "book": "βιβλίο"]

    private var extraArguments: [String] {
        if name.contains("testRetypeBeforeContinue") { return ["-learning_retype", "1"] }
        if name.contains("testLargestTextSize") {
            return ["-learning_retype", "1", "-UIPreferredContentSizeCategoryName",
                    "UICTContentSizeCategoryAccessibilityXXXL"]
        }
        return []
    }

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = LibreDictApp()
        app.launchArguments = ["-disableReviewPrompt", "-resetData", "-learningAnswerHints", "-learningSeed", "442",
                               "-learningFixture", "due"] + extraArguments + UITestHelpers.packArguments("all")
        app.launchEnvironment["OS_ACTIVITY_MODE"] = "disable"
        XCUIDevice.shared.orientation = .portrait
        app.launch()
        tabBarPage = TabBarPage(app: app)
        learnPage = tabBarPage.tapLearnTab()
        XCTAssertTrue(learnPage.waitForHome(timeout: TestData.Timeouts.long), "the Learn home")
    }

    override func tearDownWithError() throws {
        app = nil
        tabBarPage = nil
        learnPage = nil
    }

    // MARK: - Helpers

    /// The word of the typed question shown, once it is there and its prompt is
    /// not `previous`.
    private func askedWord(_ run: ExercisePage, after previous: String? = nil) throws -> String {
        let deadline = Date().addingTimeInterval(TestData.Timeouts.long)
        repeat {
            if run.prompt.exists, !run.feedback.exists, run.isTyped, run.prompt.label != previous,
               let word = Self.meanings[run.prompt.label] { return word }
            Thread.sleep(forTimeInterval: 0.15)
        } while Date() < deadline
        // CR #452: no typed question is a failure (Production fell back to choices), never a skip.
        XCTFail("no typed question")
        throw TypedQuestionMissing()
    }

    /// Answers right until the question's word has 5 letters or more; returns it.
    private func askLongWord(_ run: ExercisePage) throws -> String {
        var word = try askedWord(run)
        for _ in 0..<6 where word.count < 5 {
            let previous = run.prompt.label
            run.type(word)
            XCTAssertEqual(run.waitForFeedback(), "right", word)
            run.tapContinue()
            word = try askedWord(run, after: previous)
        }
        XCTAssertGreaterThanOrEqual(word.count, 5, "a word of 5 letters or more")
        return word
    }

    /// The word with its last two letters swapped: a slip.
    private func slip(of word: String) -> String {
        String(word.dropLast(2)) + String(word.suffix(2).reversed())
    }

    // MARK: - Tests

    /// A wrong typed answer: the bar shows "You typed: …" with the places that
    /// differ; the label counts them, so VoiceOver reads them. The answer is
    /// another word of the fixture, so no slip.
    func testWrongAnswerShowsTheMarks() throws {
        let run = learnPage.openTrainer(production: true)
        let word = try askedWord(run)
        let other = try XCTUnwrap(Self.meanings.values.first { $0 != word && $0.count >= 4 })
        run.type(other)
        XCTAssertEqual(run.waitForFeedback(), "wrong")
        XCTAssertTrue(run.typedDiff.waitForExistence(timeout: TestData.Timeouts.short), "the typed line")
        XCTAssertTrue(run.typedDiff.label.hasPrefix("You typed:"), run.typedDiff.label)
        XCTAssertTrue(run.typedDiff.label.contains(other), run.typedDiff.label)
        XCTAssertTrue(run.typedDiff.label.contains("differ"), "the count of letters: \(run.typedDiff.label)")
        XCTAssertFalse(run.almost.exists, "no slip")
    }

    /// #472: a punctuation mark around a typed answer does not count. Two questions: the word in
    /// guillemets with a mark after it, then an opening Spanish mark before the next word.
    func testPunctuationAroundTheAnswerDoesNotCount() throws {
        let run = learnPage.openTrainer(production: true)
        let first = try askedWord(run)
        let previous = run.prompt.label
        run.type("\u{00AB}" + first + "\u{00BB}!")
        XCTAssertEqual(run.waitForFeedback(), "right", "marks around \(first)")
        XCTAssertFalse(run.typedDiff.exists, "a right answer has no typed line")
        run.tapContinue()
        let second = try askedWord(run, after: previous)
        run.type("\u{00BF}" + second + "?")
        XCTAssertEqual(run.waitForFeedback(), "right", "marks around \(second)")
    }

    /// A slip: "Almost", the typed line with its marks, the field keeps the
    /// text, Check and "Don't know" stay, Continue does not show. The right
    /// word then is right.
    func testSlipThenSecondTry() throws {
        let run = learnPage.openTrainer(production: true)
        let word = try askLongWord(run)
        let typed = slip(of: word)
        run.type(typed)
        XCTAssertTrue(run.almost.waitForExistence(timeout: TestData.Timeouts.medium), "Almost")
        XCTAssertTrue(run.almost.staticTexts["Almost. Check the marked letters and try once more."].exists,
                      "the bar's text")
        XCTAssertFalse(run.feedback.exists, "no answer yet")
        XCTAssertFalse(run.continueButton.exists, "no Continue")
        XCTAssertTrue(run.typedDiff.exists, "the typed line")
        XCTAssertTrue(run.typedDiff.label.contains("2 letters differ"), run.typedDiff.label)
        XCTAssertTrue(run.checkButton.exists && run.dontKnowButton.exists, "Check and Don't know stay")
        XCTAssertEqual(run.answerField.value as? String, typed, "the field keeps the text")

        run.replaceAnswer(with: word, current: typed)
        XCTAssertTrue(run.checkButton.waitForExistence(timeout: TestData.Timeouts.short), "Check")
        run.checkButton.tap()
        XCTAssertEqual(run.waitForFeedback(), "right", "the second try")
        XCTAssertFalse(run.almost.exists)
        XCTAssertFalse(run.typedDiff.exists, "a right answer has no typed line")
    }

    /// #473: a word of the Greek list with the asked meaning gets one more try. σπίτι asks
    /// "house, home, habitation", and οίκος ("house", a B1 list word, not in learning) shares
    /// "house": "Another word with this meaning", which VoiceOver reads, no typed line, the field
    /// keeps the text, Check and "Don't know" stay, no Continue. The right word then is right.
    func testSynonymThenSecondTry() throws {
        let run = learnPage.openTrainer(production: true)
        var word = try askedWord(run)
        for _ in 0..<6 where word != "σπίτι" {
            let previous = run.prompt.label
            run.type(word)
            XCTAssertEqual(run.waitForFeedback(), "right", word)
            run.tapContinue()
            word = try askedWord(run, after: previous)
        }
        XCTAssertEqual(word, "σπίτι", "the run asks σπίτι")
        let synonym = "οίκος"
        run.type(synonym)
        XCTAssertTrue(run.synonym.waitForExistence(timeout: TestData.Timeouts.medium), "Another word with this meaning")
        XCTAssertTrue(run.synonym.staticTexts["Another word with this meaning"].exists, "the bar's text")
        XCTAssertFalse(run.almost.exists, "no slip")
        XCTAssertFalse(run.typedDiff.exists, "no typed line")
        XCTAssertFalse(run.feedback.exists, "no answer yet")
        XCTAssertFalse(run.continueButton.exists, "no Continue")
        XCTAssertTrue(run.checkButton.exists && run.dontKnowButton.exists, "Check and Don't know stay")
        XCTAssertEqual(run.answerField.value as? String, synonym, "the field keeps the text")

        run.replaceAnswer(with: word, current: synonym)
        XCTAssertTrue(run.checkButton.waitForExistence(timeout: TestData.Timeouts.short), "Check")
        run.checkButton.tap()
        XCTAssertEqual(run.waitForFeedback(), "right", "the second try")
        XCTAssertFalse(run.synonym.exists)
    }

    /// The setting on: after a wrong answer the field "Type the right answer
    /// once to go on." shows and Continue waits for the right word.
    func testRetypeBeforeContinue() throws {
        let run = learnPage.openTrainer(production: true)
        let word = try askedWord(run)
        run.type("xyz")
        XCTAssertEqual(run.waitForFeedback(), "wrong")
        XCTAssertTrue(run.retypeField.waitForExistence(timeout: TestData.Timeouts.short), "the retype field")
        XCTAssertTrue(app.staticTexts["Type the right answer once to go on."].exists)
        XCTAssertFalse(run.continueButton.exists, "Continue waits")
        run.retypeField.typeText("xyz")
        XCTAssertFalse(run.continueButton.exists, "a wrong word is not enough")
        run.retypeField.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 3) + word)
        XCTAssertTrue(run.continueButton.waitForExistence(timeout: TestData.Timeouts.short), "the right word: Continue")
        run.continueButton.tap()
        XCTAssertTrue(run.prompt.waitForExistence(timeout: TestData.Timeouts.medium), "the next question")
        XCTAssertFalse(run.retypeField.exists, "the next question has none")
    }

    /// The largest text size: the typed line and the retype field stay
    /// reachable (the bar scrolls) and Continue comes after the right word.
    func testLargestTextSize() throws {
        // At this size the Trainers rows are below the first screen.
        XCTAssertTrue(app.scrollToElement(learnPage.trainerProduction), "the Production row")
        let run = learnPage.openTrainer(production: true)
        let word = try askedWord(run)
        run.type("xyz")
        XCTAssertEqual(run.waitForFeedback(), "wrong")
        XCTAssertTrue(run.retypeField.waitForExistence(timeout: TestData.Timeouts.medium), "the retype field")
        XCTAssertTrue(run.retypeField.isHittable, "the field is reachable")
        run.retypeField.typeText(word)
        XCTAssertTrue(run.continueButton.waitForExistence(timeout: TestData.Timeouts.short), "Continue")
        XCTAssertTrue(run.continueButton.isHittable, "Continue is reachable")
        XCTAssertTrue(run.typedDiff.exists, "the typed line")
    }
}
