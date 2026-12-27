import XCTest

/// 0408, #443: the Dictation trainer. English UI, `-resetData`, the sentences
/// fixture (six Greek words with answers, a Greek pack with examples),
/// Lenient, `-learningAnswerHints` (the hidden `exercise_expected` is the
/// sentence). Sounds are muted (`-muteSounds`); Replay and Slower count their
/// plays in their values.
final class DictationFlowTests: XCTestCase {

    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = LibreDictApp()
        app.launchArguments = ["-disableReviewPrompt", "-resetData", "-learningAnswerHints", "-learningSeed", "159",
                               "-learningFixture", "sentences", "-learning_answer_mode", "lenient"]
            + (name.contains("testLargestTextSize")
               ? ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"] : [])
            + UITestHelpers.packArguments("ell")
        app.launchEnvironment["OS_ACTIVITY_MODE"] = "disable"
        XCUIDevice.shared.orientation = .portrait
        app.launch()
    }

    override func tearDownWithError() throws {
        app = nil
    }

    /// The words of a sentence as a learner types them: the letters and digits
    /// of each run between spaces and hyphens.
    static func words(_ sentence: String) -> [String] {
        sentence.split { $0.isWhitespace || $0 == "-" || $0 == "\u{2010}" }
            .map { String($0.filter { $0.isLetter || $0.isNumber }) }.filter { !$0.isEmpty }
    }

    /// The hidden answer of the sentence shown once it is not `previous`.
    static func nextSentence(_ run: ExercisePage, after previous: String) -> String {
        let deadline = Date().addingTimeInterval(TestData.Timeouts.medium)
        while Date() < deadline {
            let sentence = run.expectedAnswer
            if !sentence.isEmpty, sentence != previous { return sentence }
            Thread.sleep(forTimeInterval: 0.2)
        }
        return run.expectedAnswer
    }

    /// The row, then one sentence typed right and one "Don't know", then the
    /// rest to the summary. The text stays hidden until the answer; it plays
    /// as the question appears, and Replay and Slower play it again. After
    /// the answer the bar shows the sentence (`dictation_result`, its value
    /// the words to check), "You typed: …" and the translation; Replay stays.
    /// "Don't know" shows the sentence with no marks and no "You typed" line
    /// (kyukhin, 2026-12-28).
    func testOneSentence() throws {
        let learnPage = TabBarPage(app: app).tapLearnTab()
        XCTAssertTrue(learnPage.waitForHome(timeout: TestData.Timeouts.long), "the Learn home")
        XCTAssertTrue(app.scrollToElement(learnPage.trainerDictation), "the Dictation row (a Greek voice on the device)")
        XCTAssertEqual(learnPage.trainerDictation.label, "Dictation")
        XCTAssertGreaterThan(learnPage.trainerDictation.frame.minY, learnPage.trainerSentences.frame.minY,
                             "after Sentences")
        let run = learnPage.openDictation()
        XCTAssertTrue(run.answerField.waitForExistence(timeout: TestData.Timeouts.long), "the field")
        XCTAssertEqual(run.answerField.placeholderValue, "Type what you hear")
        XCTAssertTrue(run.dictationReplay.exists, "Replay")
        XCTAssertTrue(run.dictationSlower.exists, "Slower")
        XCTAssertTrue(run.dontKnowButton.exists, "Don't know")
        XCTAssertTrue(app.staticTexts["No sound? Check the volume and the silent switch."].exists, "the sound hint")
        let first = Self.nextSentence(run, after: "")
        XCTAssertFalse(first.isEmpty, "the hidden answer")
        XCTAssertFalse(app.staticTexts[first].exists, "the text stays hidden until the answer")
        XCTAssertEqual(run.dictationReplay.value as? String, "1", "it played as the question appeared")
        run.dictationReplay.tap()
        XCTAssertEqual(run.dictationReplay.value as? String, "2", "Replay")
        run.dictationSlower.tap()
        XCTAssertEqual(run.dictationSlower.value as? String, "1", "Slower")
        keepScreenshot("dictation question")

        run.typeExpected()
        XCTAssertEqual(run.waitForFeedback(), "right")
        XCTAssertTrue(run.dictationResult.waitForExistence(timeout: TestData.Timeouts.medium), "the sentence shows")
        XCTAssertTrue(run.dictationResult.label.contains(first), run.dictationResult.label)
        XCTAssertEqual(run.dictationResult.value as? String, "0", "no word to check")
        XCTAssertTrue(run.typedDiff.exists, "You typed")
        XCTAssertTrue(run.dictationReplay.exists, "Replay stays")
        XCTAssertFalse(run.dictationSlower.exists, "Slower goes")
        var translations = run.dictationTranslation.exists ? 1 : 0
        keepScreenshot("dictation right")
        run.tapContinue()

        XCTAssertTrue(run.dontKnowButton.waitForExistence(timeout: TestData.Timeouts.medium), "the next sentence")
        let second = Self.nextSentence(run, after: first)
        XCTAssertNotEqual(second, first, "another sentence")
        run.dontKnowButton.tap()
        XCTAssertEqual(run.waitForFeedback(), "wrong")
        XCTAssertTrue(run.dictationResult.waitForExistence(timeout: TestData.Timeouts.medium), "the sentence shows")
        XCTAssertEqual(run.dictationResult.value as? String, "0", "no word marked")
        XCTAssertTrue(run.dictationResult.label.contains(second), run.dictationResult.label)
        XCTAssertFalse(run.dictationResult.label.contains("Words to check"), "VoiceOver reads the sentence only")
        XCTAssertFalse(run.typedDiff.exists, "no You typed line")
        translations += run.dictationTranslation.exists ? 1 : 0
        keepScreenshot("dictation don't know")
        run.tapContinue()

        var answered = 2
        while answered < 12, !run.summary.exists, run.dontKnowButton.waitForExistence(timeout: TestData.Timeouts.medium) {
            run.dontKnowButton.tap()
            XCTAssertEqual(run.waitForFeedback(), "wrong")
            translations += run.dictationTranslation.exists ? 1 : 0
            run.tapContinue()
            answered += 1
        }
        XCTAssertTrue(run.summary.waitForExistence(timeout: TestData.Timeouts.medium), "the summary")
        XCTAssertEqual(run.summaryValue(AccessibilityIdentifiers.Exercise.summaryExercises), String(answered),
                       "one answer per sentence")
        XCTAssertGreaterThan(translations, 0, "a sentence with its translation")
        run.tapDone()
        XCTAssertTrue(learnPage.waitForHome(timeout: TestData.Timeouts.medium), "back on the Learn home")
    }

    // MARK: QA (#443)

    /// The sentence typed without its first word and with a word added: wrong.
    /// The bar marks one word to check, names it for VoiceOver, and shows
    /// "You typed: …" with the added word.
    func testWrongWordsAreMarked() throws {
        let learnPage = TabBarPage(app: app).tapLearnTab()
        XCTAssertTrue(learnPage.waitForHome(timeout: TestData.Timeouts.long), "the Learn home")
        let run = learnPage.openDictation()
        XCTAssertTrue(run.answerField.waitForExistence(timeout: TestData.Timeouts.long), "the field")
        let sentence = Self.nextSentence(run, after: "")
        var words = Self.words(sentence)
        XCTAssertGreaterThanOrEqual(words.count, 3, sentence)
        let left = words.removeFirst()
        run.type((words + ["ζζζ"]).joined(separator: " "))
        XCTAssertEqual(run.waitForFeedback(), "wrong")
        XCTAssertTrue(run.dictationResult.waitForExistence(timeout: TestData.Timeouts.medium), "the sentence shows")
        let label = run.dictationResult.label
        XCTAssertEqual(run.dictationResult.value as? String, "1", "one word to check: \(label)")
        XCTAssertTrue(label.contains(sentence), label)
        XCTAssertTrue(label.contains("Words to check: \u{2068}\(left)"), label)
        XCTAssertTrue(run.typedDiff.exists, "You typed")
        XCTAssertTrue(run.typedDiff.label.hasPrefix("You typed:"), run.typedDiff.label)
        XCTAssertTrue(run.typedDiff.label.contains("ζζζ"), run.typedDiff.label)
        XCTAssertFalse(run.almost.exists, "a missing word: no Almost")
        keepScreenshot("dictation wrong")
    }

    /// One letter added to a long word, every other word right: "Almost". The
    /// field keeps the text, Check and "Don't know" stay, no Continue. The
    /// sentence typed right then is right.
    func testSlipThenSecondTry() throws {
        let learnPage = TabBarPage(app: app).tapLearnTab()
        XCTAssertTrue(learnPage.waitForHome(timeout: TestData.Timeouts.long), "the Learn home")
        let run = learnPage.openDictation()
        XCTAssertTrue(run.answerField.waitForExistence(timeout: TestData.Timeouts.long), "the field")
        var sentence = Self.nextSentence(run, after: "")
        for _ in 0..<6 where !Self.words(sentence).contains(where: { $0.count >= 5 }) {
            run.dontKnowButton.tap()
            XCTAssertEqual(run.waitForFeedback(), "wrong")
            run.tapContinue()
            sentence = Self.nextSentence(run, after: sentence)
        }
        let words = Self.words(sentence)
        let index = try XCTUnwrap(words.firstIndex { $0.count >= 5 }, "a word of 5 letters or more: \(sentence)")
        var slipped = words
        slipped[index] += "ξ"
        let typed = slipped.joined(separator: " ")
        run.type(typed)
        XCTAssertTrue(run.almost.waitForExistence(timeout: TestData.Timeouts.medium), "Almost: \(typed)")
        XCTAssertTrue(run.almost.staticTexts["Almost. Check the marked letters and try once more."].exists)
        XCTAssertTrue(run.typedDiff.label.contains("1 letter differs"), run.typedDiff.label)
        XCTAssertFalse(run.feedback.exists, "no answer yet")
        XCTAssertFalse(run.continueButton.exists, "no Continue")
        XCTAssertTrue(run.checkButton.exists && run.dontKnowButton.exists, "Check and Don't know stay")
        XCTAssertEqual(run.answerField.value as? String, typed, "the field keeps the text")
        keepScreenshot("dictation almost")

        run.replaceAnswer(with: words.joined(separator: " "), current: typed)
        XCTAssertTrue(run.checkButton.waitForExistence(timeout: TestData.Timeouts.short), "Check")
        run.checkButton.tap()
        XCTAssertEqual(run.waitForFeedback(), "right", "the second try")
        XCTAssertFalse(run.almost.exists)
        XCTAssertEqual(run.dictationResult.value as? String, "0")
    }

    /// The largest accessibility size: Replay, Slower and the field sit inside
    /// the window, and Slower works. A wrong answer shows the sentence inside
    /// the window, and Continue is reachable.
    func testLargestTextSize() throws {
        let learnPage = TabBarPage(app: app).tapLearnTab()
        XCTAssertTrue(learnPage.waitForHome(timeout: TestData.Timeouts.long), "the Learn home")
        let run = learnPage.openDictation()
        XCTAssertTrue(run.answerField.waitForExistence(timeout: TestData.Timeouts.long), "the field")
        let window = app.windows.firstMatch.frame
        for (element, name) in [(run.dictationReplay, "Replay"), (run.dictationSlower, "Slower"), (run.answerField, "the field")] {
            XCTAssertTrue(element.exists, name)
            XCTAssertGreaterThanOrEqual(element.frame.minX, window.minX - 0.5, name)
            XCTAssertLessThanOrEqual(element.frame.maxX, window.maxX + 0.5, name)
            XCTAssertTrue(window.contains(CGPoint(x: element.frame.midX, y: element.frame.midY)), name)
        }
        // A label that breaks letter by letter makes its button taller than wide.
        for (button, name) in [(run.dictationReplay, "Replay"), (run.dictationSlower, "Slower")] {
            XCTAssertGreaterThan(button.frame.width, button.frame.height, "\(name) keeps its label on one line")
        }
        keepScreenshot("dictation question, largest text")
        run.dictationSlower.tap()
        XCTAssertEqual(run.dictationSlower.value as? String, "1", "Slower works")
        run.type("ζζζ")
        XCTAssertEqual(run.waitForFeedback(), "wrong")
        XCTAssertTrue(run.dictationResult.waitForExistence(timeout: TestData.Timeouts.medium), "the sentence")
        XCTAssertGreaterThanOrEqual(run.dictationResult.frame.minX, window.minX - 0.5, "the sentence wraps inside the window")
        XCTAssertLessThanOrEqual(run.dictationResult.frame.maxX, window.maxX + 0.5, "the sentence wraps inside the window")
        XCTAssertTrue(run.continueButton.waitForExistence(timeout: TestData.Timeouts.short), "Continue")
        XCTAssertTrue(run.continueButton.isHittable, "Continue is reachable")
        keepScreenshot("dictation answer, largest text")
    }

    private func keepScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
