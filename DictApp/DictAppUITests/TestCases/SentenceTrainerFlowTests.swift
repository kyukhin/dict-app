import XCTest

/// 0408, #432: the Sentences trainer. English UI, `-resetData`, the sentences
/// fixture's six Greek words (a Greek pack with examples), Multiple choice (except `testTypedRun`) so
/// every question has options, `-learningAnswerHints` (the right option's
/// value is `answer`).
final class SentenceTrainerFlowTests: XCTestCase {

    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = LibreDictApp()
        app.launchArguments = ["-disableReviewPrompt", "-resetData", "-learningAnswerHints", "-learningSeed", "159",
                               "-learningFixture", name.contains("testEnglishRun") ? "sentencesBilingual" : "sentences",
                               "-learning_answer_mode", name.contains("testTypedRun") ? "lenient" : "choice"]
            + (name.contains("testLargestTextSize")
               ? ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"] : [])
            + UITestHelpers.packArguments(name.contains("testEnglishRun") ? "ell,eng-lists" : "ell")
        app.launchEnvironment["OS_ACTIVITY_MODE"] = "disable"
        XCUIDevice.shared.orientation = .portrait
        app.launch()
    }

    /// A screenshot kept with the result, for the QA report.
    private func keepScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    override func tearDownWithError() throws {
        app = nil
    }

    /// A whole run: each question is a sentence with a gap ("blank" for
    /// VoiceOver), its translation under it, and options; no word is spoken,
    /// no new-word badge, no Example button. An answer, right or wrong, shows
    /// the full sentence (`example_1`) in the bar, and the run ends at its summary.
    func testOneRun() throws {
        let learnPage = TabBarPage(app: app).tapLearnTab()
        XCTAssertTrue(learnPage.waitForHome(timeout: TestData.Timeouts.long), "the Learn home")
        let run = learnPage.openSentences()
        var answered = 0
        var wrong = 0
        while run.waitForGapQuestionOrSummary(), !run.summary.exists, answered < 12 {
            XCTAssertTrue(run.gapSentence.waitForExistence(timeout: TestData.Timeouts.medium), "a sentence with a gap")
            XCTAssertTrue(run.gapTitle.exists, "Fill the gap")
            XCTAssertTrue(run.gapSentence.label.contains("blank"), run.gapSentence.label)
            XCTAssertTrue(run.gapHint.exists, "the translation or the meaning")
            XCTAssertGreaterThan(run.gapHint.frame.minY, run.gapSentence.frame.minY, "under the sentence")
            XCTAssertFalse(run.newBadge.exists, "no new word in this run")
            XCTAssertFalse(run.prompt.exists, "a gap has no word prompt, so nothing is spoken")
            XCTAssertGreaterThanOrEqual(run.options.count, 2, "options")
            if answered == 0 { keepScreenshot("greek-question") }
            // Answer the second question wrong, the rest right.
            let right = answered != 1
            if !right { wrong += 1 }
            run.choose(right: right)
            XCTAssertEqual(run.waitForFeedback(), right ? "right" : "wrong")
            XCTAssertTrue(run.example(1).waitForExistence(timeout: TestData.Timeouts.medium), "the full sentence in the bar")
            XCTAssertFalse(run.exampleButton.exists, "no Example button")
            XCTAssertFalse(run.exampleSheet.exists, "no example sheet")
            run.tapContinue()
            answered += 1
        }
        XCTAssertGreaterThan(answered, 0, "at least one question")
        XCTAssertTrue(run.summary.waitForExistence(timeout: TestData.Timeouts.medium), "the summary")
        // A wrong word is not asked again: one answer per question.
        XCTAssertEqual(run.summaryValue(AccessibilityIdentifiers.Exercise.summaryExercises), String(answered))
        XCTAssertEqual(wrong, answered > 1 ? 1 : 0)
        run.tapDone()
        XCTAssertTrue(learnPage.waitForHome(timeout: TestData.Timeouts.medium), "back on the Learn home")
    }

    /// Lenient mode: a rung 1 or higher question has a field. The hidden
    /// `exercise_expected` is the form the sentence shows (0408, #432), which
    /// `typeExpected()` types: right for every question, an inflected form for some.
    func testTypedRun() throws {
        let learnPage = TabBarPage(app: app).tapLearnTab()
        XCTAssertTrue(learnPage.waitForHome(timeout: TestData.Timeouts.long), "the Learn home")
        let run = learnPage.openSentences()
        let headwords = Set(ExerciseFlowTests.greekMeanings.keys)
        var typedAnswers: [String] = []
        var answered = 0
        while run.waitForGapQuestionOrSummary(), !run.summary.exists, answered < 12 {
            if !run.option(0).exists, run.answerField.waitForExistence(timeout: TestData.Timeouts.medium) {
                typedAnswers.append(run.typeExpected())
            } else {
                run.choose(right: true)
            }
            XCTAssertEqual(run.waitForFeedback(), "right", "the hint is the form the sentence shows")
            run.tapContinue()
            answered += 1
        }
        XCTAssertGreaterThan(typedAnswers.count, 0, "a typed question")
        XCTAssertFalse(headwords.isSuperset(of: typedAnswers), "a typed answer is an inflected form, not the headword: \(typedAnswers)")
        XCTAssertTrue(run.summary.waitForExistence(timeout: TestData.Timeouts.medium), "the summary")
    }

    /// An English question, in the English tab of `sentencesBilingual`
    /// (English via English: the hint line is the word's meaning). The same
    /// screen as Greek's: a gap, a hint, options, the sentence in the bar.
    func testEnglishRun() throws {
        let learnPage = TabBarPage(app: app).tapLearnTab()
        XCTAssertTrue(learnPage.waitForHome(timeout: TestData.Timeouts.long), "the Learn home")
        learnPage.selectLanguage(named: "English")
        let run = learnPage.openSentences()
        XCTAssertTrue(run.waitForGapQuestionOrSummary(), "a question or the summary")
        XCTAssertTrue(run.gapSentence.waitForExistence(timeout: TestData.Timeouts.medium), "a sentence with a gap")
        XCTAssertTrue(run.gapSentence.label.contains("blank"), run.gapSentence.label)
        XCTAssertTrue(run.gapHint.exists, "the word's meaning as the hint line")
        XCTAssertGreaterThanOrEqual(run.options.count, 2, "options")
        keepScreenshot("english-question")
        run.choose(right: true)
        XCTAssertEqual(run.waitForFeedback(), "right")
        XCTAssertTrue(run.example(1).waitForExistence(timeout: TestData.Timeouts.medium), "the full sentence in the bar")
    }

    /// The largest accessibility size: the sentence wraps inside the window,
    /// an option can be answered, and Continue stays reachable under the sentence in the bar.
    func testLargestTextSize() throws {
        let learnPage = TabBarPage(app: app).tapLearnTab()
        XCTAssertTrue(learnPage.waitForHome(timeout: TestData.Timeouts.long), "the Learn home")
        let run = learnPage.openSentences()
        XCTAssertTrue(run.waitForGapQuestionOrSummary(), "a question")
        XCTAssertTrue(run.gapSentence.waitForExistence(timeout: TestData.Timeouts.medium), "a sentence with a gap")
        let window = app.windows.firstMatch.frame
        XCTAssertLessThanOrEqual(run.gapSentence.frame.maxX, window.maxX + 0.5, "the sentence wraps inside the window")
        XCTAssertGreaterThanOrEqual(run.gapSentence.frame.minX, window.minX - 0.5)
        XCTAssertTrue(run.gapHint.exists, "the translation")
        run.choose(right: true)
        XCTAssertEqual(run.waitForFeedback(), "right")
        XCTAssertTrue(run.example(1).waitForExistence(timeout: TestData.Timeouts.medium), "the full sentence in the bar")
        XCTAssertTrue(run.continueButton.waitForExistence(timeout: TestData.Timeouts.short), "Continue")
        XCTAssertTrue(run.continueButton.isHittable, "Continue is reachable")
    }
}
