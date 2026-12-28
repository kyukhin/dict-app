import XCTest

/// 0131, #159: the Recognition and Production trainers, typed answers by
/// answer mode, instant feedback, and meanings in the pair's meanings
/// language. English UI, `-resetData`, `-learningAnswerHints` (the right
/// option's value is `answer`) and a fixed `-learningSeed`. Strict accents
/// is set in Settings → Learning (#162); Multiple choice, which only gives
/// the Production trainer its choices, through the `learning_answer_mode`
/// default.
final class ExerciseFlowTests: XCTestCase {

    var app: XCUIApplication!
    var tabBarPage: TabBarPage!
    var learnPage: LearnPage!

    /// `-learningFixture due` through Greek via English: each word's meaning
    /// is the translation of the same word in Greek A1 (#465, rule 1).
    static let greekMeanings = ["γράφω": "to write", "σπίτι": "house, residence; (family) home", "νερό": "water",
                                "καλός": "good", "είμαι": "to be; I am", "βιβλίο": "book"]

    /// Launch arguments after `-resetData`, per test.
    private var learningArguments: [String] {
        if name.contains("testRecognitionMeaningsFollowThePair") {
            return ["-learningFixture", "bilingual", "-learningLanguages", "ell,eng:spa"]
        }
        if name.contains("testLimitedPairMeaningsAreEnglish") {
            return ["-learningFixture", "due", "-learningLanguages", "ell:rus"]
        }
        if name.contains("testProductionTrainer") {
            return ["-learningFixture", "due", "-learning_answer_mode", "choice"]
        }
        if name.contains("testSpeakWordsOffSpeaksNothing") {
            return ["-learningFixture", "due", "-learningLists", "ky-ell-a1", "-drillLength", "2"]
        }
        // #337: no words in learning; the trainer starts the A2 list's 10 most frequent words.
        if name.contains("testRightAnswerShowsTheEndings") {
            return ["-learningLanguages", "ell", "-learningLists", "ky-ell-a2"]
        }
        // #418: no words in learning; the trainer starts English A1's most frequent words.
        if name.contains("testRecognitionShowsTheFormsOfBe") {
            return ["-learningLanguages", "eng", "-learningLists", "cefr-eng-a1"]
        }
        return ["-learningFixture", "due"]
    }

    /// The packs, from the committed assets: #418's English test needs the
    /// English lists only.
    private var packs: String { name.contains("testRecognitionShowsTheFormsOfBe") ? "eng-lists" : "all" }

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = LibreDictApp()
        // Issue #237: no first-launch sheet; the Greek and Spanish packs,
        // which hold the meanings, installed from the committed assets.
        app.launchArguments = ["-disableReviewPrompt", "-resetData", "-learningAnswerHints", "-learningSeed", "159"]
            + learningArguments + UITestHelpers.packArguments(packs)
        app.launchEnvironment["OS_ACTIVITY_MODE"] = "disable"
        // Sim orientation persists across sessions; landscape breaks swipes.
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

    /// Waits for a question whose prompt is not `previous`, or the summary;
    /// returns the prompt, nil at the summary.
    private func nextPrompt(_ run: ExercisePage, after previous: String?) -> String? {
        let deadline = Date().addingTimeInterval(TestData.Timeouts.long)
        repeat {
            if run.summary.exists { return nil }
            if run.prompt.exists, !run.feedback.exists, run.prompt.label != previous { return run.prompt.label }
            Thread.sleep(forTimeInterval: 0.15)
        } while Date() < deadline
        XCTFail("no next question after \(previous ?? "the start")")
        return nil
    }

    /// Answers every choice question right until the summary; returns the
    /// prompts and each right option's text.
    @discardableResult
    private func answerAllRight(_ run: ExercisePage, limit: Int = 12) -> [(prompt: String, answer: String)] {
        var asked: [(prompt: String, answer: String)] = []
        var previous: String?
        while asked.count < limit, let prompt = nextPrompt(run, after: previous) {
            XCTAssertFalse(run.isTyped, "a choice question")
            guard let answer = run.rightOption?.label else {
                XCTFail("no option marked as the answer for \(prompt)")
                return asked
            }
            run.choose(right: true)
            XCTAssertEqual(run.waitForFeedback(), "right", "\(prompt) answered right")
            asked.append((prompt, answer))
            previous = prompt
            run.tapContinue()
        }
        return asked
    }

    /// `word` without its accents: γράφω → γραφω.
    private func unaccented(_ word: String) -> String {
        word.folding(options: .diacriticInsensitive, locale: Locale(identifier: "el"))
    }

    // MARK: - Tests

    /// Recognition: the five due words, then βιβλίο as practice, each with 4
    /// English meanings; all right gives the summary. The progress bar
    /// reads "Question 1 of 6" to VoiceOver.
    func testRecognitionTrainer() throws {
        let run = learnPage.openTrainer()
        guard let first = nextPrompt(run, after: nil) else { return }
        XCTAssertEqual(run.options.count, 4, "\(first): four meanings")
        XCTAssertEqual(run.progress.label, "Question 1 of 6")
        let asked = answerAllRight(run)
        XCTAssertTrue(run.summary.waitForExistence(timeout: TestData.Timeouts.medium), "the summary")
        XCTAssertEqual(asked.count, 6, "5 due cards, then the practice card")
        XCTAssertEqual(Set(asked.map(\.prompt)), Set(Self.greekMeanings.keys))
        XCTAssertEqual(asked.last?.prompt, "βιβλίο", "practice after the due cards")
        for item in asked {
            XCTAssertEqual(item.answer, Self.greekMeanings[item.prompt], "\(item.prompt)'s meaning, in English")
        }
        run.tapDone()
        XCTAssertTrue(learnPage.waitForHome(), "Done closes the run")
    }

    /// Production as Multiple choice: each English meaning with 4 Greek words.
    func testProductionTrainer() throws {
        let run = learnPage.openTrainer(production: true)
        let asked = answerAllRight(run)
        XCTAssertTrue(run.summary.waitForExistence(timeout: TestData.Timeouts.medium), "the summary")
        XCTAssertEqual(asked.count, 6)
        for item in asked {
            XCTAssertEqual(Self.greekMeanings[item.answer], item.prompt, "the prompt is \(item.answer)'s meaning")
        }
    }

    /// Lenient: a familiar production card is typed; the word without its
    /// accents is right, with "Mind the accent".
    func testTypedLenientAccentWarning() throws {
        let run = learnPage.openTrainer(production: true)
        guard let prompt = nextPrompt(run, after: nil) else { return }
        XCTAssertTrue(run.isTyped, "rung 1 or higher: typed")
        let word = try XCTUnwrap(Self.greekMeanings.first { $0.value == prompt }?.key, "the word of \(prompt)")
        run.type(unaccented(word))
        XCTAssertEqual(run.waitForFeedback(), "accent")
        XCTAssertTrue(run.feedbackText.contains("Right!"), run.feedbackText)
        XCTAssertTrue(run.feedbackText.contains("Mind the accent"), run.feedbackText)
        XCTAssertTrue(run.feedbackText.contains(word), run.feedbackText)
    }

    /// #337: a word listed with its gender endings shows them in the result:
    /// Production with the A2 list's new words, which are choices; a wrong
    /// answer to τόσος, one of the 10 most frequent, reads "Right answer:
    /// τόσος, -η, -ο" (on the bar, and on the example sheet a new word
    /// opens). #339 split αυτός by gender, and A1's first gendered word
    /// (άλλος) is no longer among its first 10. Typed answers in another
    /// gender are unit-tested: no launch argument makes a list word's
    /// question typed.
    func testRightAnswerShowsTheEndings() throws {
        let run = learnPage.openTrainer(production: true)
        var previous: String?
        for _ in 0..<10 {
            guard let prompt = nextPrompt(run, after: previous) else { break }
            let answer = try XCTUnwrap(run.rightOption, "the answer hint for \(prompt)")
            guard answer.label.hasPrefix("τόσος") else {
                run.choose(right: true)
                XCTAssertEqual(run.waitForFeedback(), "right", prompt)
                previous = prompt
                run.tapContinue()
                continue
            }
            XCTAssertTrue(answer.label.contains("-η, -ο"), "the option shows the endings: \(answer.label)")
            run.choose(right: false)
            XCTAssertEqual(run.waitForFeedback(), "wrong", prompt)
            let result = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Right answer:"))
                .matching(NSPredicate(format: "label CONTAINS %@", "τόσος, -η, -ο")).firstMatch
            XCTAssertTrue(result.waitForExistence(timeout: TestData.Timeouts.medium),
                          "Right answer: τόσος, -η, -ο; the bar reads \(run.feedbackText)")
            return
        }
        XCTFail("τόσος was not asked among the 10 new words")
    }

    /// #418 (0131, "Forms of be, do and have"): the Recognition trainer on
    /// English A1, by frequency, reaches be among its new words (its rank is
    /// 3); its prompt shows be, with its forms line on its own line under it
    /// (kyukhin, 2026-12-06) and its part of speech as "verb", not be-verb;
    /// no prompt is a form of be, do or have alone.
    func testRecognitionShowsTheFormsOfBe() throws {
        let run = learnPage.openTrainer()
        let folded: Set<String> = ["'m", "'re", "'s", "am", "are", "is", "was", "were", "been",
                                   "did", "does", "doing", "done", "had", "has"]
        var previous: String?
        var sawBe = false
        for _ in 0..<10 {
            guard let prompt = nextPrompt(run, after: previous) else { break }
            let term = String(prompt.split(separator: " ").first ?? "")
            XCTAssertFalse(folded.contains(term), "a form asked alone: \(prompt)")
            if term == "be" {
                sawBe = true
                XCTAssertEqual(prompt, "be", "the word alone at its size")
                let forms = app.staticTexts[AccessibilityIdentifiers.Exercise.promptForms]
                XCTAssertTrue(forms.exists, "be's forms line under it")
                XCTAssertTrue(forms.label.hasPrefix("I am, you are"), "the forms line: \(forms.label)")
                XCTAssertTrue(app.staticTexts["verb"].exists, "the part of speech reads verb")
                XCTAssertFalse(app.staticTexts["be-verb"].exists, "never CEFR-J's tag")
            } else if term == "do" || term == "have" {
                XCTAssertEqual(prompt, term, "the word alone at its size")
                XCTAssertTrue(app.staticTexts[AccessibilityIdentifiers.Exercise.promptForms].exists, "\(term)'s forms line")
            } else {
                XCTAssertFalse(app.staticTexts[AccessibilityIdentifiers.Exercise.promptForms].exists,
                               "no forms line for \(prompt)")
            }
            run.choose(right: true)
            XCTAssertEqual(run.waitForFeedback(), "right", prompt)
            previous = prompt
            run.tapContinue()
        }
        XCTAssertTrue(sawBe, "be among the trainer's new words")
    }

    /// Strict, set in Settings: the word without its accents is wrong, with
    /// "Mind the accent".
    func testTypedStrictAccentIsWrong() throws {
        tabBarPage.tapSettingsTab()
        let settings = LearningSettingsPage(app: app)
        settings.choose("Strict accents", in: settings.answerMode)
        learnPage = tabBarPage.tapLearnTab()
        let run = learnPage.openTrainer(production: true)
        guard let prompt = nextPrompt(run, after: nil) else { return }
        XCTAssertTrue(run.isTyped)
        let word = try XCTUnwrap(Self.greekMeanings.first { $0.value == prompt }?.key, "the word of \(prompt)")
        run.type(unaccented(word))
        XCTAssertEqual(run.waitForFeedback(), "wrong")
        XCTAssertTrue(run.feedbackText.contains("Mind the accent"), run.feedbackText)
        XCTAssertTrue(run.feedbackText.contains(word), run.feedbackText)
    }

    /// The close button ends a run at any time and the answers given stay:
    /// the card answered right is no longer due, so the next run starts
    /// with another word and asks the first one last, as practice.
    func testCloseKeepsTheAnswersGiven() throws {
        var run = learnPage.openTrainer()
        guard let first = nextPrompt(run, after: nil) else { return }
        run.choose(right: true)
        XCTAssertEqual(run.waitForFeedback(), "right")
        XCTAssertTrue(run.closeButton.exists, "the close button")
        run.closeButton.tap()
        XCTAssertTrue(learnPage.waitForHome(), "closing returns to the Learn home")

        run = learnPage.openTrainer()
        guard let again = nextPrompt(run, after: nil) else { return }
        XCTAssertNotEqual(again, first, "\(first) was answered: not due any more")
        XCTAssertEqual(run.progress.label, "Question 1 of 6", "\(first) comes back as practice")
    }

    /// A wrong choice: the feedback at once, the right option marked
    /// Correct, the tapped one wrong, and "Right answer: …".
    func testWrongChoiceHighlightsTheRightOption() throws {
        let run = learnPage.openTrainer()
        guard let prompt = nextPrompt(run, after: nil) else { return }
        let right = try XCTUnwrap(run.rightOption, "the answer hint")
        let rightID = right.identifier
        let meaning = right.label
        let tapped = try XCTUnwrap(run.options.first { $0.identifier != rightID })
        let tappedID = tapped.identifier
        tapped.tap()
        XCTAssertEqual(run.waitForFeedback(timeout: TestData.Timeouts.short), "wrong", prompt)
        XCTAssertEqual(app.buttons[rightID].value as? String, "Correct")
        XCTAssertEqual(app.buttons[tappedID].value as? String, "Your answer: wrong")
        XCTAssertTrue(run.feedbackText.contains("Right answer:"), run.feedbackText)
        XCTAssertTrue(run.feedbackText.contains(meaning), run.feedbackText)
    }

    /// #299: a wrong choice shows "You chose: <meaning> · <word>" under the
    /// right answer; a right one and a typed wrong answer show none.
    func testWrongChoiceShowsWhatYouChose() throws {
        let run = learnPage.openTrainer()
        guard nextPrompt(run, after: nil) != nil else { return }
        let rightID = try XCTUnwrap(run.rightOption, "the answer hint").identifier
        try XCTUnwrap(run.options.first { $0.identifier != rightID }).tap()
        XCTAssertEqual(run.waitForFeedback(timeout: TestData.Timeouts.short), "wrong")
        XCTAssertTrue(run.youChose.waitForExistence(timeout: TestData.Timeouts.short), "the You chose line")
        XCTAssertTrue(run.youChose.label.hasPrefix("You chose:"), run.youChose.label)
        let words = Set(Self.greekMeanings.keys)
        XCTAssertTrue(words.contains { run.youChose.label.contains($0) }, "the chosen meaning's word: \(run.youChose.label)")
        run.tapContinue()
        guard nextPrompt(run, after: nil) != nil else { return }
        XCTAssertNotNil(run.choose(right: true))
        XCTAssertEqual(run.waitForFeedback(), "right")
        XCTAssertFalse(run.youChose.exists, "a right answer shows none")
    }

    /// English via Spanish (`-learningLanguages ell,eng:spa`): house and
    /// water are asked with their Spanish meanings, from En–Es · FD.
    func testRecognitionMeaningsFollowThePair() throws {
        learnPage.selectLanguage(named: "English")
        XCTAssertTrue(learnPage.waitForLabel(of: learnPage.dueCount, toBe: "2 words due"))
        let run = learnPage.openTrainer()
        let asked = answerAllRight(run)
        let spanish = ["house": "casalicio, casa", "water": "agua, aguacha, linfa, wata"]
        XCTAssertEqual(Set(asked.map(\.prompt)), Set(spanish.keys), "only English words")
        for item in asked {
            XCTAssertEqual(item.answer, spanish[item.prompt], "\(item.prompt)'s meaning, in Spanish")
        }
    }

    /// 0134, #178: a review opens no sheet by itself; the bar's Example
    /// button opens it with the word and its examples. A swipe down returns
    /// to the bar; the sheet's Continue shows the next question.
    func testExampleButtonOpensTheSheet() throws {
        let run = learnPage.openTrainer()
        guard let prompt = nextPrompt(run, after: nil) else { return }
        XCTAssertFalse(run.newBadge.exists, "a review")
        run.choose(right: true)
        XCTAssertEqual(run.waitForFeedback(), "right")
        XCTAssertFalse(run.waitForExampleSheet(timeout: TestData.Timeouts.short), "no sheet by itself")
        XCTAssertTrue(run.exampleButton.waitForExistence(timeout: TestData.Timeouts.medium), "\(prompt) has examples")
        XCTAssertEqual(run.exampleButton.label, "Example")
        run.exampleButton.tap()
        XCTAssertTrue(run.waitForExampleSheet(), "Example opens the sheet")
        XCTAssertTrue(run.exampleSheetWord.label.hasPrefix(prompt), "the word: \(run.exampleSheetWord.label)")
        XCTAssertTrue(run.example(1).waitForExistence(timeout: TestData.Timeouts.medium), "its first example")

        run.exampleSheet.swipeDown(velocity: .fast)
        XCTAssertTrue(run.exampleSheet.waitForNonExistence(timeout: TestData.Timeouts.medium), "swiped down")
        XCTAssertTrue(run.feedback.exists, "back to the bar")
        XCTAssertEqual(run.prompt.label, prompt, "the same question")

        run.exampleButton.tap()
        XCTAssertTrue(run.waitForExampleSheet(), "the sheet again")
        run.exampleSheetContinue.tap()
        XCTAssertTrue(run.exampleSheet.waitForNonExistence(timeout: TestData.Timeouts.medium), "Continue closes the sheet")
        XCTAssertNotNil(nextPrompt(run, after: prompt), "and shows the next question")
    }

    /// Greek via Russian, limited (`-learningLanguages ell:rus`): the
    /// meanings are English, as via English.
    func testLimitedPairMeaningsAreEnglish() throws {
        let run = learnPage.openTrainer()
        let asked = answerAllRight(run)
        XCTAssertEqual(asked.count, 6)
        for item in asked {
            XCTAssertEqual(item.answer, Self.greekMeanings[item.prompt], "\(item.prompt)'s meaning, in English")
        }
    }

    // MARK: - #331: Speak words

    /// Speak words is on by default: each Recognition question speaks its
    /// word as it appears (the prompt's value is the word spoken); a
    /// Production question speaks nothing.
    func testRecognitionSpeaksItsWord() throws {
        let run = learnPage.openTrainer()
        guard let first = nextPrompt(run, after: nil) else { return }
        XCTAssertEqual(run.spokenWord, first.precomposedStringWithCanonicalMapping, "\(first) is spoken")
        run.choose(right: true)
        XCTAssertEqual(run.waitForFeedback(), "right")
        run.tapContinue()
        guard let second = nextPrompt(run, after: first) else { return }
        XCTAssertEqual(run.spokenWord, second.precomposedStringWithCanonicalMapping, "the next word, \(second)")
        run.closeButton.tap()
        XCTAssertTrue(learnPage.waitForHome(), "closed")

        let production = learnPage.openTrainer(production: true)
        guard let meaning = nextPrompt(production, after: nil) else { return }
        XCTAssertEqual(production.spokenWord, "", "Production (\(meaning)) speaks nothing")
    }

    /// Settings → Learning → Speak words, on by default, turned off: neither
    /// a Recognition question nor a drill question speaks.
    func testSpeakWordsOffSpeaksNothing() throws {
        tabBarPage.tapSettingsTab()
        let settings = LearningSettingsPage(app: app)
        settings.reveal(settings.speakWords)
        XCTAssertEqual(settings.speakWords.label, "Speak words")
        XCTAssertEqual(settings.speakWords.value as? String, "1", "on by default")
        settings.speakWords.switches.firstMatch.tap()
        let off = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == '0'"), object: settings.speakWords)
        XCTAssertEqual(XCTWaiter.wait(for: [off], timeout: TestData.Timeouts.medium), .completed, "Speak words off")

        learnPage = tabBarPage.tapLearnTab()
        XCTAssertTrue(learnPage.waitForHome(), "the Learn home")
        let run = learnPage.openTrainer()
        guard let word = nextPrompt(run, after: nil) else { return }
        XCTAssertEqual(run.spokenWord, "", "Recognition (\(word)) speaks nothing")
        run.closeButton.tap()
        XCTAssertTrue(learnPage.waitForHome(), "closed")

        let drill = learnPage.openConjugation()
        drill.start()
        XCTAssertTrue(drill.waitForQuestion(), "a drill question")
        XCTAssertEqual(drill.spokenVerb, "", "the drill (\(drill.promptVerb.label)) speaks nothing")
    }
}
