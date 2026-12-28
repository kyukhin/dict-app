import XCTest

/// 0132, #168: the conjugation drill's screens. The Learn home's
/// Conjugation row (Greek only), the Conjugation screen (the checked Greek
/// lists' verbs, "Tenses up to", the tenses, Start; Choose lists; the Greek
/// download), the run (the question, the passive note, the whole tense
/// after each answer, the summary by tense) and Practise on a Greek verb's
/// Definition, with "Learn Greek via English?" first while Greek is not
/// learned. English UI, `-resetData`, `-learningAnswerHints` (the right
/// option's value is `answer`), a fixed `-learningSeed`, and the Greek pack
/// installed from the committed assets unless a test removes it. Most tests
/// answer a few questions (`-drillLength`); `testSessionOfFifteen` answers
/// the default 15. Rule after an answer opens the grammar topic of the
/// question's tense in a sheet (0133, #174). The ⓘ after the tense line
/// explains the form in a popover, and the person has its own line (#329).
final class ConjugationDrillFlowTests: XCTestCase {

    private typealias IDs = AccessibilityIdentifiers.Conjugation

    var app: XCUIApplication!
    var tabBarPage: TabBarPage!

    /// The A1 tenses' titles (Kirill's terms, 0133).
    static let a1Titles = ["Present", "Aorist", "Future: simple form", "Imperative: simple form",
                           "Subjunctive: simple form"]
    static let a1Tenses = ["present", "aorist", "future", "imperativeSimple", "subjunctiveSimple"]

    /// Launch arguments after `-resetData`, per test.
    private var learningArguments: [String] {
        let greekA1 = ["-learningLanguages", "ell", "-learningLists", "ky-ell-a1"]
        if name.contains("testA1DrillAsksA1Tenses") { return greekA1 + ["-drillLength", "5"] }
        if name.contains("testNoCheckedListOffersChooseLists") { return ["-learningLanguages", "ell"] }
        if name.contains("testTensesUpToIsRemembered") { return greekA1 + ["-drillLength", "4"] }
        if name.contains("testWholeTenseAfterEachAnswer") { return greekA1 + ["-drillLength", "3"] }
        if name.contains("testWrongFormShowsItsSlot") { return greekA1 + ["-drillLength", "3"] }
        if name.contains("testDrillSpeaksItsVerb") { return greekA1 + ["-drillLength", "2"] }
        if name.contains("testTenseInfoExplainsTheForm") { return greekA1 + ["-drillLength", "2"] }
        if name.contains("testSessionOfFifteen") { return greekA1 }
        // 0408, #413: the gap question (before testGapQuestion, whose name this one contains) at the largest accessibility text size.
        if name.contains("testGapQuestionAtTheLargestTextSize") {
            return greekA1 + ["-drillLength", "1", "-drillPlan", "κάνω|imperativeSimple.active|2sg", "-drillGaps",
                              "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        }
        // 0408, #408: the gap question in a typed answer mode.
        if name.contains("testTypedGapQuestion") {
            return greekA1 + ["-drillLength", "1", "-drillPlan", "κάνω|imperativeSimple.active|2sg", "-drillGaps"]
        }
        // 0408, #413: κάνω's imperative εσύ as a gap question on a new card (`-drillGaps`).
        if name.contains("testGapQuestion") {
            return greekA1 + ["-drillLength", "1", "-drillPlan", "κάνω|imperativeSimple.active|2sg", "-drillGaps"]
        }
        // #386: σβήνω's present εγώ, from Greek A1, under its new gloss.
        if name.contains("testDrillShowsTheNewGloss") {
            return greekA1 + ["-drillLength", "1", "-drillPlan", "σβήνω|present.active|1sg"]
        }
        // #364: Practise on κάνω asks the imperative εσύ twice; the open cell is a B2 passive.
        if name.contains("testAnswerShowsTheCellsExample") {
            let plan = "κάνω|imperativeSimple.active|2sg;κάνω|imperativeSimple.active|2sg"
            return ["-learningLanguages", "ell", "-drillLength", "2", "-drillPlan", plan]
        }
        // #364: κάνω's Tatoeba sentence; #385: then the corpus cell, its provenance under the sentence.
        if name.contains("testDrillExampleAtTheLargestTextSize") {
            return greekA1 + ["-drillLength", "2", "-drillPlan", "κάνω|imperativeSimple.active|2sg;\(Self.corpusCell)",
                              "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        }
        // #385: a cell that shows a sentence from an openly licensed corpus.
        if name.contains("testCorpusExampleNamesItsSource") {
            return ["-learningLanguages", "ell", "-drillLength", "1", "-drillPlan", Self.corpusCell]
        }
        // #365: a cell whose only sentence is generated, from the data file.
        if name.contains("testGeneratedExampleSaysSo") {
            return ["-learningLanguages", "ell", "-drillLength", "1", "-drillPlan", Self.generatedCell ?? ""]
        }
        if name.contains("testCellWithoutSentenceShowsNoExample") {
            return ["-learningLanguages", "ell", "-drillLength", "1", "-drillPlan", "γράφω|futurePerfect.passive|1sg"]
        }
        // #363: παίρνω's simple imperative (πάρε) is irregular, its present is not.
        if name.contains("testIrregularNote") {
            return ["-learningLanguages", "ell", "-drillLength", "2", "-drillPlan",
                    "παίρνω|imperativeSimple.active|2sg;παίρνω|present.active|2sg"]
        }
        // #389, #388: κλέβω's aorist passive 3pl, twice (a right and a wrong answer).
        if name.contains("testDrillAsksTheSecondFormWhenTheExampleShowsIt") {
            let cell = "κλέβω|aorist.passive|3pl"
            return ["-learningLanguages", "ell", "-drillLength", "2", "-drillPlan", "\(cell);\(cell)"]
        }
        // #363: ήρθα has the passive and the irregular note, two lines, at the largest text size.
        if name.contains("testPassiveAndIrregularNotesAreTwoLines") {
            return ["-learningLanguages", "ell", "-learningLists", "ky-ell-a1", "-drillLength", "1", "-drillPlan",
                    "έρχομαι|aorist.passive|1sg",
                    "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        }
        if name.contains("testPassiveNote") || name.contains("testPractiseFromDefinition") {
            return ["-learningLanguages", "ell", "-drillLength", "3"]
        }
        if name.contains("testPractiseAsksLearnGreekFirst") { return ["-drillLength", "3"] }
        if name.contains("testRuleOpensTheTensesTopic") { return ["-learningLanguages", "ell", "-drillLength", "2"] }
        // #362: Practise on έρχομαι asks έλα, its simple imperative εσύ.
        if name.contains("testErchomaiImperativeShowsRule") {
            return ["-learningLanguages", "ell", "-drillLength", "1", "-drillPlan", "έρχομαι|imperativeSimple.passive|2sg"]
        }
        // #373: πίνω's simple passive imperative is no cell any more; the plan's second cell is asked.
        if name.contains("testNoPassiveImperativeOfAnActiveVerb") {
            return ["-learningLanguages", "ell", "-drillLength", "1", "-drillPlan",
                    "πίνω|imperativeSimple.passive|2pl;πίνω|present.active|2sg"]
        }
        if name.contains("testNoRuleWithoutATopic") {
            return ["-learningLanguages", "ell", "-learningLists", "ky-ell-b1", "-drillLength", "15"]
        }
        if name.contains("testRowOnlyForGreek") { return ["-learningFixture", "bilingual"] }
        // 0408, #408: typed answers (Strict), Multiple choice and Practise (Lenient).
        if name.contains("testTypedRunUnderStrict") { return greekA1 + ["-drillLength", "6"] }
        if name.contains("testChoiceModeKeepsOptions") { return greekA1 + ["-drillLength", "2"] }
        if name.contains("testPractiseTyped") { return ["-learningLanguages", "ell", "-drillLength", "3"] }
        // Largest text size: έγραψα's cell (an A1 aorist), twice (a slip, then the right form).
        if name.contains("testTypedFieldAtLargestTextSize") {
            let cell = "γράφω|aorist.active|1sg"
            return greekA1 + ["-drillLength", "2", "-drillPlan", "\(cell);\(cell)",
                              "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        }
        return []
    }

    /// 0408, #408: the drill follows the answer mode. The tests that tap options run in Multiple choice.
    private var answerModeArguments: [String] {
        if name.contains("testTypedRunUnderStrict") || name.contains("testTypedFieldAtLargestTextSize")
            || name.contains("testTypedGapQuestion") {
            return ["-learning_answer_mode", "strict"]
        }
        if name.contains("testPractiseTyped") { return ["-learning_answer_mode", "lenient"] }
        return ["-learning_answer_mode", "choice"]
    }

    /// `testNeedsTheGreekPack` starts with no pack and downloads Greek from
    /// the committed assets; the others install it at launch.
    private var packArguments: [String] {
        if name.contains("testNeedsTheGreekPack") {
            return ["-resetPacks", UITestHelpers.skipWelcome, "-learningLanguages", "ell", "-learningLists", "ky-ell-a1"]
                + UITestHelpers.downloadArguments("ok")
        }
        return UITestHelpers.packArguments("ell")
    }

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = LibreDictApp()
        app.launchArguments = ["-disableReviewPrompt", "-resetData", "-learningAnswerHints", "-learningSeed", "168"]
            + answerModeArguments + learningArguments + packArguments
        app.launchEnvironment["OS_ACTIVITY_MODE"] = "disable"
        // iOS 26 "Enable Dictation?" springboard alert on the first search.
        addUIInterruptionMonitor(withDescription: "Enable Dictation alert") { alert in
            for label in ["Not Now", "Cancel", "Don't Enable", "Don't Allow"] {
                let button = alert.buttons[label]
                if button.exists {
                    button.tap()
                    return true
                }
            }
            return false
        }
        // Sim orientation persists across sessions; landscape breaks swipes.
        XCUIDevice.shared.orientation = .portrait
        app.launch()
        tabBarPage = TabBarPage(app: app)
    }

    override func tearDownWithError() throws {
        app = nil
        tabBarPage = nil
    }

    // MARK: - Helpers

    /// The Learn home, then the Conjugation screen.
    private func openConjugation() -> ConjugationPage {
        let learnPage = tabBarPage.tapLearnTab()
        XCTAssertTrue(learnPage.waitForHome(timeout: TestData.Timeouts.long), "the Learn home")
        return learnPage.openConjugation()
    }

    /// Answers every question right (or as `right(n)` says, n from 0) until
    /// the summary; returns each question's form name and verb.
    @discardableResult
    private func answerAll(_ drill: ConjugationPage, limit: Int = 20, right: (Int) -> Bool = { _ in true },
                           each: (Int) -> Void = { _ in }) -> [(tense: String, verb: String)] {
        var asked: [(tense: String, verb: String)] = []
        while asked.count < limit, drill.waitForQuestion() {
            asked.append((drill.promptTense.label, drill.promptVerb.label))
            each(asked.count - 1)
            let isRight = right(asked.count - 1)
            XCTAssertEqual(drill.answer(right: isRight), isRight ? "right" : "wrong", "question \(asked.count)")
            drill.run.tapContinue()
        }
        return asked
    }

    /// Searches `word` and opens its El–En · FD Definition.
    private func openDefinition(_ word: String, expectsTable: Bool = true) -> ConjugationPage {
        let search = tabBarPage.tapSearchTab()
        _ = InflectionTablePage.open(word, source: "freedict-ell-eng", from: search, app: app, expectsTable: expectsTable)
        return ConjugationPage(app: app)
    }

    // MARK: - Tests

    /// Greek A1 checked, `-drillLength 5`: the row reads A1; the screen
    /// names Greek A1, starts at A1 and lists the 5 A1 tenses; every
    /// question's tense is one of them; the summary shows the run by tense.
    func testA1DrillAsksA1Tenses() throws {
        let learnPage = tabBarPage.tapLearnTab()
        XCTAssertTrue(learnPage.waitForHome(timeout: TestData.Timeouts.long), "the Learn home")
        XCTAssertTrue(app.scrollToElement(learnPage.trainerConjugation), "the Conjugation row")
        XCTAssertEqual(learnPage.trainerConjugation.value as? String, "A1")
        let drill = learnPage.openConjugation()
        XCTAssertTrue(drill.lists.waitForExistence(timeout: TestData.Timeouts.long), "the verbs line")
        XCTAssertEqual(drill.lists.label, "Verbs from Greek A1")
        XCTAssertTrue(drill.verbCount.label.hasSuffix(" verbs"), drill.verbCount.label)
        XCTAssertEqual(drill.segmentLabels, ["A1", "A2", "B1", "B2"])
        XCTAssertTrue(drill.segment("A1").isSelected, "Tenses up to: A1")
        for tense in Self.a1Tenses {
            XCTAssertTrue(drill.tense(tense).exists, "\(tense) is listed")
        }
        XCTAssertFalse(drill.tense("imperfect").exists, "the imperfect is B1's")

        drill.start()
        let asked = answerAll(drill)
        XCTAssertEqual(asked.count, 5)
        for item in asked {
            XCTAssertTrue(Self.a1Titles.contains(item.tense), "an A1 tense: \(item.tense)")
        }
        XCTAssertTrue(drill.run.summary.waitForExistence(timeout: TestData.Timeouts.medium), "the summary")
        XCTAssertEqual(drill.run.summaryValue(AccessibilityIdentifiers.Exercise.summaryExercises), "5")
        XCTAssertFalse(app.descendants(matching: .any)[AccessibilityIdentifiers.Exercise.summaryNewWords].exists,
                       "a drill has no new words row")
        let scores = Self.a1Tenses.filter { drill.summaryTense($0).exists }
        XCTAssertFalse(scores.isEmpty, "the run by tense")
        let total = scores.compactMap { (drill.summaryTense($0).value as? String)?.split(separator: "/").last }
            .compactMap { Int($0) }.reduce(0, +)
        XCTAssertEqual(total, 5, "the tenses' questions add up to the run")
        drill.run.tapDone()
        XCTAssertTrue(drill.waitForScreen(), "Done returns to the Conjugation screen")
    }

    /// Greek learned, no list: "Choose Greek lists…" and Choose lists, no
    /// Start; Choose lists opens New words from; Greek A2 checked, the
    /// screen offers Start, from A2.
    func testNoCheckedListOffersChooseLists() throws {
        let drill = openConjugation()
        XCTAssertTrue(drill.noLists.waitForExistence(timeout: TestData.Timeouts.medium), "no Greek list")
        XCTAssertEqual(drill.noLists.label, "Choose Greek lists to practise their verbs.")
        XCTAssertFalse(drill.startButton.exists, "no Start")
        XCTAssertFalse(drill.tensesPicker.exists, "no Tenses up to")
        drill.chooseLists.tap()
        let lists = WordListsPage(app: app)
        XCTAssertTrue(lists.waitForNewWordsFrom(), "Choose lists opens New words from")
        let a2 = lists.newWordsFromRow("ky-ell-a2")
        XCTAssertTrue(app.scrollToElement(a2), "Greek A2 on New words from")
        a2.tap()
        XCTAssertTrue(lists.wait(for: a2, selected: true), "Greek A2 checked")
        lists.goBack()
        XCTAssertTrue(drill.startButton.waitForExistence(timeout: TestData.Timeouts.long), "Start once a list is checked")
        XCTAssertFalse(drill.noLists.exists)
        XCTAssertEqual(drill.lists.label, "Verbs from Greek A2")
        XCTAssertEqual(drill.segmentLabels, ["A2", "B1", "B2"], "levels below the highest checked list are not offered")
        XCTAssertTrue(drill.segment("A2").isSelected)
    }

    /// "Tenses up to" B2 lists the perfect, is remembered across launches,
    /// the Learn home's row reads it, and Start drills at it.
    func testTensesUpToIsRemembered() throws {
        var drill = openConjugation()
        XCTAssertTrue(drill.tensesPicker.waitForExistence(timeout: TestData.Timeouts.long), "Tenses up to")
        XCTAssertFalse(drill.tense("perfect").exists)
        drill.segment("B2").tap()
        XCTAssertTrue(drill.tense("perfect").waitForExistence(timeout: TestData.Timeouts.medium), "B2 lists the perfect")
        XCTAssertTrue(drill.tense("imperfect").exists, "and B1's tenses")

        app.terminate()
        app.launchArguments.removeAll { $0 == "-resetData" }
        app.launch()
        XCTAssertTrue(app.waitForDictionariesReady(), "Search screen after the relaunch")
        let learnPage = tabBarPage.tapLearnTab()
        XCTAssertTrue(learnPage.waitForHome(timeout: TestData.Timeouts.long), "the Learn home")
        XCTAssertTrue(app.scrollToElement(learnPage.trainerConjugation), "the Conjugation row")
        XCTAssertEqual(learnPage.trainerConjugation.value as? String, "B2", "the row reads the level")
        drill = learnPage.openConjugation()
        XCTAssertTrue(drill.tensesPicker.waitForExistence(timeout: TestData.Timeouts.long))
        XCTAssertTrue(drill.segment("B2").isSelected, "remembered")
        XCTAssertTrue(drill.tense("perfect").exists)

        // QA (#168): Start drills at the remembered level, beyond A1's tenses.
        drill.start()
        let asked = answerAll(drill)
        XCTAssertEqual(asked.count, 4)
        XCTAssertTrue(asked.contains { item in
            item.tense.hasSuffix(", passive") || !Self.a1Titles.contains(item.tense)
        }, "a B2 drill asks a tense or voice beyond A1: \(asked.map(\.tense))")
    }

    /// One right and one wrong answer: after each, the whole tense with
    /// the asked person marked, then Continue.
    func testWholeTenseAfterEachAnswer() throws {
        let drill = openConjugation()
        drill.start()
        for (index, right) in [true, false].enumerated() {
            XCTAssertTrue(drill.waitForQuestion(), "question \(index + 1)")
            let asked = try XCTUnwrap(drill.askedPerson, "the person of '\(drill.promptTense.label)'")
            XCTAssertFalse(drill.tenseTable.exists, "the tense waits for the answer")
            XCTAssertEqual(drill.answer(right: right), right ? "right" : "wrong")
            XCTAssertTrue(drill.tenseTable.waitForExistence(timeout: TestData.Timeouts.medium), "the whole tense")
            let row = drill.tenseRow(asked)
            XCTAssertTrue(row.exists, "the asked row \(asked)")
            XCTAssertEqual(row.value as? String, "asked")
            XCTAssertTrue(row.isSelected, "VoiceOver reads the asked row as selected")
            let pronoun = try XCTUnwrap(ConjugationPage.persons.first { $0.value == asked }?.key)
            XCTAssertTrue(row.label.hasPrefix(pronoun + ", "), "a row reads 'pronoun, forms': \(row.label)")
            let others = ConjugationPage.persons.values.filter { $0 != asked && drill.tenseRow($0).exists }
            XCTAssertFalse(others.isEmpty, "the other persons of the tense")
            for person in others {
                XCTAssertNotEqual(drill.tenseRow(person).value as? String, "asked", person)
            }
            // QA (#168): left to right, the pronoun (secondary ink) is left of
            // the forms; Arabic checks the mirror image.
            let columns = try XCTUnwrap(drill.inkColumns(of: drill.tenseRow(others.sorted()[0])), "the row's text")
            XCTAssertGreaterThan(columns.strong.lowerBound - columns.ink.lowerBound, 10,
                                 "the pronoun column left of the forms: \(columns)")
            if !right {
                XCTAssertTrue(drill.run.feedbackText.contains("Right answer:"), drill.run.feedbackText)
            }
            drill.run.tapContinue()
        }
    }

    /// #299: a wrong form shows "You chose: <form> · <tense> · <pronoun>"; a right one shows none.
    func testWrongFormShowsItsSlot() throws {
        let drill = openConjugation()
        drill.start()
        XCTAssertTrue(drill.waitForQuestion(), "question 1")
        XCTAssertEqual(drill.answer(right: false), "wrong")
        let line = drill.run.youChose
        XCTAssertTrue(line.waitForExistence(timeout: TestData.Timeouts.short), "the You chose line")
        XCTAssertTrue(line.label.hasPrefix("You chose:"), line.label)
        XCTAssertTrue(ConjugationPage.persons.keys.contains { line.label.contains($0) }, "a Greek pronoun: \(line.label)")
        drill.run.tapContinue()
        XCTAssertTrue(drill.waitForQuestion(), "question 2")
        XCTAssertEqual(drill.answer(right: true), "right")
        XCTAssertFalse(drill.run.youChose.exists, "a right answer shows none")
    }

    /// #329: the person on its own line, under the form's name; ⓘ after
    /// the name ("About Aorist") opens a popover by the button with what
    /// the form is for, a Greek example and its English translation.
    /// Closing it leaves the same question: the verb, the options, the person.
    func testTenseInfoExplainsTheForm() throws {
        let drill = openConjugation()
        drill.start()
        XCTAssertTrue(drill.waitForQuestion(), "a question")
        let tense = drill.promptTense.label
        XCTAssertTrue(Self.a1Titles.contains(tense), "the form's name alone: \(tense)")
        let person = drill.promptPerson
        XCTAssertTrue(person.exists, "the person's line")
        XCTAssertNotNil(drill.askedPerson, "a Greek pronoun: \(person.label)")
        XCTAssertGreaterThanOrEqual(person.frame.minY, drill.promptTense.frame.maxY - 2, "under the form's name")
        let info = drill.tenseInfoButton
        XCTAssertTrue(info.exists, "the ⓘ")
        XCTAssertEqual(info.label, "About " + tense)
        XCTAssertGreaterThan(info.frame.midX, drill.promptTense.frame.maxX, "after the name")
        let verb = drill.promptVerb.label
        let options = (0..<4).map { drill.run.option($0).label }
        let asked = person.label

        drill.openTenseInfo()
        XCTAssertFalse(drill.tenseInfoText.label.isEmpty, "what the form is for")
        XCTAssertTrue(drill.tenseInfoExample.exists, "a Greek example")
        XCTAssertTrue(drill.tenseInfoExample.label.unicodeScalars.contains { (0x0370...0x03FF).contains($0.value) },
                      drill.tenseInfoExample.label)
        XCTAssertTrue(drill.tenseInfoTranslation.exists, "its English translation")
        let popover = drill.tenseInfoPopover.frame
        XCTAssertTrue(abs(popover.minY - info.frame.maxY) < 60 || abs(info.frame.minY - popover.maxY) < 60,
                      "a popover by the ⓘ: \(popover) and \(info.frame)")
        attachScreenshot("conjugation tense info")
        drill.closeTenseInfo()

        XCTAssertFalse(drill.run.feedback.exists, "closing answers nothing")
        XCTAssertEqual(drill.promptVerb.label, verb, "the same question")
        XCTAssertEqual((0..<4).map { drill.run.option($0).label }, options, "the same options")
        XCTAssertEqual(drill.promptPerson.label, asked, "the person shows")
        XCTAssertEqual(drill.answer(right: true), "right")
    }

    private func attachScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// No `-drillLength`: 15 questions, then the summary with the run by tense.
    func testSessionOfFifteen() throws {
        let drill = openConjugation()
        drill.start()
        var last = ""
        let asked = answerAll(drill, each: { _ in last = drill.run.progress.label })
        XCTAssertEqual(asked.count, 15)
        XCTAssertEqual(last, "Question 15 of 15")
        XCTAssertTrue(drill.run.summary.waitForExistence(timeout: TestData.Timeouts.medium), "the summary")
        XCTAssertEqual(drill.run.summaryValue(AccessibilityIdentifiers.Exercise.summaryExercises), "15")
        XCTAssertTrue(Self.a1Tenses.contains { drill.summaryTense($0).exists }, "the run by tense")
        XCTAssertFalse(asked.indices.dropFirst().contains { asked[$0].verb == asked[$0 - 1].verb },
                       "the same verb is not asked twice in a row: \(asked.map(\.verb))")
    }

    /// Practise on έρχομαι: every question carries the "passive" note; on
    /// γράφω none does.
    func testPassiveNote() throws {
        var drill = openDefinition("έρχομαι")
        drill.practise()
        let erchomai = answerAll(drill, each: { _ in
            XCTAssertTrue(drill.passiveNote.exists, "the passive note")
            XCTAssertEqual(drill.passiveNote.label, "passive")
        })
        XCTAssertEqual(erchomai.count, 3)
        XCTAssertTrue(erchomai.allSatisfy { $0.verb == "έρχομαι" })
        drill.run.tapDone()

        tabBarPage.tapSearchTab()
        drill = openDefinition("γράφω")
        drill.practise()
        let grafo = answerAll(drill, each: { _ in
            XCTAssertFalse(drill.passiveNote.exists, "no note")
            XCTAssertFalse(drill.irregularNote.exists, "γράφω is not irregular (#363)")
        })
        XCTAssertEqual(grafo.count, 3)
    }

    /// #363 (0132): Practise on παίρνω, `-drillPlan` its simple imperative
    /// then its present: the first question shows the "irregular" note, the
    /// second none; neither has the "passive" note.
    func testIrregularNote() throws {
        let drill = openDefinition("παίρνω")
        drill.practise()
        XCTAssertTrue(drill.waitForQuestion(), "the imperative question")
        XCTAssertTrue(drill.promptTense.label.hasPrefix("Imperative: simple form"), drill.promptTense.label)
        XCTAssertTrue(drill.irregularNote.waitForExistence(timeout: TestData.Timeouts.medium), "the irregular note")
        XCTAssertEqual(drill.irregularNote.label, "irregular")
        XCTAssertFalse(drill.passiveNote.exists, "παίρνω has an active voice")
        XCTAssertEqual(drill.answer(right: true), "right")
        XCTAssertFalse(drill.run.feedback.descendants(matching: .any)[IDs.irregularNote].exists,
                       "no second note in the feedback bar")
        drill.run.tapContinue()
        XCTAssertTrue(drill.waitForQuestion(), "the present question")
        XCTAssertEqual(drill.promptTense.label, "Present")
        XCTAssertFalse(drill.irregularNote.exists, "παίρνεις is regular")
    }

    /// #389 (0132), #388: the cell of κλέβω's aorist passive 3pl holds κλάπηκαν
    /// (first since #388) and κλέφτηκαν, and its Tatoeba sentence (11225511)
    /// shows κλέφτηκαν. The drill asks κλέφτηκαν (the right option's label),
    /// never offers κλάπηκαν, and the answer panel shows the sentence and the
    /// form in the tense table.
    func testDrillAsksTheSecondFormWhenTheExampleShowsIt() throws {
        let drill = openDefinition("κλέβω")
        drill.practise()
        for right in [true, false] {
            XCTAssertTrue(drill.waitForQuestion(), "question")
            let labels = drill.run.options.map { $0.label.precomposedStringWithCanonicalMapping }
            XCTAssertEqual(labels.count, 4, "\(labels)")
            let answer = try XCTUnwrap(drill.run.rightOption, "an option marked as the answer")
            XCTAssertEqual(answer.label.precomposedStringWithCanonicalMapping, "κλέφτηκαν", "\(labels)")
            XCTAssertFalse(labels.contains("κλάπηκαν"), "the cell's first form is not offered: \(labels)")
            XCTAssertEqual(drill.answer(right: right), right ? "right" : "wrong")
            XCTAssertTrue(drill.example.waitForExistence(timeout: TestData.Timeouts.medium), "the example")
            let exampleWords = drill.example.label.precomposedStringWithCanonicalMapping.lowercased()
                .components(separatedBy: CharacterSet.letters.inverted).filter { !$0.isEmpty }
            XCTAssertTrue(exampleWords.contains("κλέφτηκαν"), drill.example.label)
            XCTAssertFalse(exampleWords.contains("κλάπηκαν"), drill.example.label)
            let row = drill.tenseRow("3pl")
            XCTAssertTrue(row.waitForExistence(timeout: TestData.Timeouts.medium), "the asked row")
            let rowLabel = row.label.precomposedStringWithCanonicalMapping
            let words = rowLabel.components(separatedBy: CharacterSet(charactersIn: " ,/\u{2068}\u{2069}\u{200F}"))
                .filter { !$0.isEmpty }
            XCTAssertTrue(words.contains("κλέφτηκαν"), "the row holds the asked form: \(rowLabel)")
            if !right {
                // The bar isolates the form (U+2068, U+2069) for right-to-left text.
                let bar = drill.run.feedbackText.precomposedStringWithCanonicalMapping
                let named = bar.range(of: "Right answer: \u{2068}[^\u{2069}]+\u{2069}", options: .regularExpression)
                    .map { String(bar[$0]) }
                XCTAssertEqual(named, "Right answer: \u{2068}κλέφτηκαν\u{2069}", bar)
            }
            attachScreenshot("κλέβω asks κλέφτηκαν, \(right ? "right" : "wrong")")
            drill.run.tapContinue()
        }
    }

    /// #363: ήρθα, at the largest text size: "passive" then "irregular", on
    /// two lines, the second under the first and both on screen.
    func testPassiveAndIrregularNotesAreTwoLines() throws {
        let drill = openConjugation()
        drill.start()
        XCTAssertTrue(drill.waitForQuestion(), "the aorist question")
        XCTAssertTrue(drill.irregularNote.waitForExistence(timeout: TestData.Timeouts.medium), "the irregular note")
        XCTAssertTrue(drill.passiveNote.exists, "the passive note")
        XCTAssertEqual(drill.passiveNote.label, "passive")
        XCTAssertEqual(drill.irregularNote.label, "irregular")
        XCTAssertGreaterThanOrEqual(drill.irregularNote.frame.minY, drill.passiveNote.frame.maxY - 2,
                                    "irregular under passive")
        let screen = app.windows.firstMatch.frame
        XCTAssertGreaterThan(drill.irregularNote.frame.minX, screen.minX - 1)
        XCTAssertLessThanOrEqual(drill.irregularNote.frame.maxX, screen.maxX + 1, "not cut off")
        attachScreenshot("ήρθα, passive and irregular at the largest text size")
    }

    /// Greek learned: Practise under γράφω's table starts its drill at once;
    /// every question asks γράφω, "to write". σπίτι, a noun, has no Practise.
    func testPractiseFromDefinition() throws {
        let drill = openDefinition("γράφω")
        XCTAssertTrue(drill.practiseButton.waitForExistence(timeout: TestData.Timeouts.long), "Practise")
        let table = app.descendants(matching: .any)[AccessibilityIdentifiers.Inflection.table].firstMatch
        XCTAssertGreaterThan(drill.practiseButton.frame.minY, table.frame.minY, "under the table")
        XCTAssertEqual(drill.practiseButton.label, "Practise conjugating \u{2068}γράφω\u{2069}", "the verb isolated (#119)")
        drill.practise()
        XCTAssertTrue(drill.run.view.waitForExistence(timeout: TestData.Timeouts.medium), "the run")
        XCTAssertFalse(app.alerts.firstMatch.exists, "Greek is learned: no alert")
        let asked = answerAll(drill, each: { _ in
            XCTAssertEqual(drill.promptTranslation.label, "write", "El–En · FD's first sense")
        })
        XCTAssertEqual(asked.count, 3)
        XCTAssertTrue(asked.allSatisfy { $0.verb == "γράφω" }, "\(asked.map(\.verb))")
        drill.run.tapDone()
        XCTAssertTrue(drill.practiseButton.waitForExistence(timeout: TestData.Timeouts.medium), "back on Definition")

        tabBarPage.tapSearchTab()
        let spiti = openDefinition("σπίτι")
        XCTAssertFalse(spiti.practiseButton.waitForExistence(timeout: TestData.Timeouts.short), "a noun has no Practise")
    }

    /// #364: κάνω, imperative εσύ: after a right and after a wrong answer the
    /// panel shows the sentence with Κάνε, its translation and the byline,
    /// under the tense table; the same example both times.
    func testAnswerShowsTheCellsExample() throws {
        let drill = openDefinition("κάνω")
        drill.practise()
        var labels: [String] = []
        for right in [true, false] {
            XCTAssertTrue(drill.waitForQuestion(), "question")
            XCTAssertFalse(drill.example.exists, "the example waits for the answer")
            XCTAssertEqual(drill.answer(right: right), right ? "right" : "wrong")
            XCTAssertTrue(drill.tenseTable.waitForExistence(timeout: TestData.Timeouts.medium), "the whole tense")
            XCTAssertTrue(drill.example.waitForExistence(timeout: TestData.Timeouts.medium), "the example")
            XCTAssertGreaterThanOrEqual(drill.example.frame.minY, drill.tenseTable.frame.maxY - 2, "under the table")
            XCTAssertTrue(drill.run.feedback.descendants(matching: .any)[IDs.example].exists, "in the answer panel")
            labels.append(drill.example.label)
            attachScreenshot("drill example, \(right ? "right" : "wrong")")
            drill.run.tapContinue()
        }
        let label = labels[0]
        XCTAssertTrue(label.contains("Κάνε"), label)
        // The byline ("From Tatoeba: …") is Latin too: look before it only.
        let byline = try XCTUnwrap(label.range(of: " From Tatoeba: "), "the byline: \(label)")
        let sentenceAndTranslation = String(label[..<byline.lowerBound])
        XCTAssertNotNil(sentenceAndTranslation.range(of: "[A-Za-z]{3}", options: .regularExpression),
                        "a Latin-script translation: \(label)")
        XCTAssertEqual(labels[1], label, "the asked cell's, after a wrong answer too")
    }

    /// The first generated row of `Scripts/data/drill-examples/ell.tsv`
    /// (columns by its header: `source`, `cell`, ...): a cell whose only
    /// sentence is generated, since the generator fills the cells nothing
    /// else covers. Nil when the file or a generated row is missing.
    private static var generatedCell: String? {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let file = root.appendingPathComponent("Scripts/data/drill-examples/ell.tsv")
        guard let text = try? String(contentsOf: file, encoding: .utf8) else { return nil }
        let lines = text.split(separator: "\n")
        guard let header = lines.first?.split(separator: "\t", omittingEmptySubsequences: false),
              let source = header.firstIndex(of: "source"), let cell = header.firstIndex(of: "cell") else { return nil }
        for line in lines.dropFirst() {
            let columns = line.split(separator: "\t", omittingEmptySubsequences: false)
            if columns.count > max(source, cell), columns[source] == "generated", !columns[cell].isEmpty {
                return String(columns[cell])
            }
        }
        return nil
    }

    /// #365: a cell whose only sentence is generated says so in the panel: the
    /// byline reads "LibreDict, generated" and VoiceOver "Generated by LibreDict".
    func testGeneratedExampleSaysSo() throws {
        let generated = Self.generatedCell
        try XCTSkipIf(generated == nil, "the data file has no generated row yet")
        let cell = try XCTUnwrap(generated)
        let verb = String(try XCTUnwrap(cell.split(separator: "|").first))
        let drill = openDefinition(verb)
        drill.practise()
        XCTAssertTrue(drill.waitForQuestion(), "question")
        XCTAssertEqual(drill.answer(right: true), "right")
        XCTAssertTrue(drill.example.waitForExistence(timeout: TestData.Timeouts.medium), "the example of \(cell)")
        XCTAssertTrue(drill.example.label.hasSuffix("Generated by LibreDict"), drill.example.label)
        let byline = app.staticTexts["example_byline_1"].firstMatch
        XCTAssertTrue(byline.waitForExistence(timeout: TestData.Timeouts.short), "the byline")
        XCTAssertEqual(byline.label, "LibreDict, generated")
        attachScreenshot("drill example, generated")
    }

    /// #385 (0134, "Corpus sentences"): έρχομαι's imperfect passive εμείς
    /// shows "Όταν ερχόμασταν, κάναμε πολλές ώρες.", a transcript line of the
    /// Babiniotis archive (CLARIN:EL, CC BY-NC 4.0) whose punctuation
    /// LibreDict changed.
    static let corpusCell = "έρχομαι|imperfect.passive|1pl"
    static let corpusByline = "Babiniotis archive · CLARIN:EL · CC BY-NC 4.0 · adapted · translation: LibreDict, generated"

    /// #385: a corpus sentence names its document, collection and licence,
    /// "adapted" and the translation's source, in small print under the
    /// sentence and its translation; VoiceOver reads it last.
    func testCorpusExampleNamesItsSource() throws {
        let drill = openDefinition("έρχομαι")
        drill.practise()
        XCTAssertTrue(drill.waitForQuestion(), "question")
        XCTAssertEqual(drill.answer(right: true), "right")
        XCTAssertTrue(drill.example.waitForExistence(timeout: TestData.Timeouts.medium), "the example of \(Self.corpusCell)")
        let label = UITestHelpers.visible(drill.example.label)
        XCTAssertTrue(label.hasPrefix("Όταν ερχόμασταν, κάναμε πολλές ώρες."), label)
        for part in ["Babiniotis archive", "CLARIN:EL", "CC BY-NC 4.0", "adapted", "translation generated by LibreDict"] {
            XCTAssertTrue(label.contains(part), "\(part): \(label)")
        }
        XCTAssertTrue(label.hasSuffix("From Babiniotis archive, CLARIN:EL, CC BY-NC 4.0, adapted; translation generated by LibreDict"),
                      "the provenance last: \(label)")
        let byline = app.staticTexts["example_byline_1"].firstMatch
        XCTAssertTrue(byline.waitForExistence(timeout: TestData.Timeouts.short), "the byline")
        XCTAssertEqual(UITestHelpers.visible(byline.label), Self.corpusByline)
        let sentence = app.staticTexts["example_sentence_1"].firstMatch
        if sentence.exists {
            XCTAssertGreaterThan(byline.frame.minY, sentence.frame.minY, "the provenance under the sentence")
        }
        attachScreenshot("drill example, corpus")
    }

    /// 0408, #413 (`-drillGaps`): κάνω's imperative εσύ shows its sentence with
    /// a gap, "blank" for VoiceOver, the verb in brackets and the translation
    /// under it. The tense line, ⓘ and person wait for the answer; then they
    /// show with the whole tense and the full sentence, as today.
    func testGapQuestion() throws {
        let drill = openConjugation()
        drill.start()
        XCTAssertTrue(drill.waitForGapQuestion(), "a gap question")
        let label = drill.gapSentence.label
        XCTAssertTrue(label.contains("blank"), label)
        XCTAssertTrue(label.hasSuffix("κάνω"), "the citation last: \(label)")
        XCTAssertFalse(label.contains("Κάνε"), "the form is left out: \(label)")
        XCTAssertTrue(drill.gapHint.exists, "the translation")
        XCTAssertNotNil(drill.gapHint.label.range(of: "[A-Za-z]{3}", options: .regularExpression), drill.gapHint.label)
        XCTAssertGreaterThan(drill.gapHint.frame.minY, drill.gapSentence.frame.minY, "under the sentence")
        XCTAssertEqual(drill.run.options.count, 4, "the options as today")
        for hidden in [drill.promptTense, drill.promptPerson, drill.tenseInfoButton, drill.promptVerb, drill.passiveNote] {
            XCTAssertFalse(hidden.exists, "\(hidden.identifier) waits for the answer")
        }
        attachScreenshot("gap question")
        XCTAssertEqual(drill.answer(right: true), "right")
        XCTAssertTrue(drill.promptTense.waitForExistence(timeout: TestData.Timeouts.medium), "the tense line")
        XCTAssertEqual(drill.promptTense.label, "Imperative: simple form")
        XCTAssertTrue(drill.promptPerson.exists, "the person")
        XCTAssertEqual(drill.askedPerson, "2sg")
        XCTAssertTrue(drill.tenseInfoButton.exists, "ⓘ")
        XCTAssertTrue(drill.tenseTable.waitForExistence(timeout: TestData.Timeouts.medium), "the whole tense")
        XCTAssertTrue(drill.example.waitForExistence(timeout: TestData.Timeouts.medium), "the full sentence")
        XCTAssertTrue(drill.example.label.contains("Κάνε"), drill.example.label)
        XCTAssertGreaterThan(drill.promptTense.frame.minY, drill.gapSentence.frame.maxY - 2, "under the sentence")
        attachScreenshot("gap question, answered")
    }

    /// 0408, #408 (`-drillGaps`, Strict): the gap question shows a field instead of the four
    /// options; the sentence keeps its gap and the translation. The right form is right, the tense
    /// line and the full sentence show after it.
    func testTypedGapQuestion() throws {
        let drill = openConjugation()
        drill.start()
        XCTAssertTrue(drill.waitForGapQuestion(), "a gap question")
        XCTAssertTrue(drill.run.answerField.waitForExistence(timeout: TestData.Timeouts.medium), "the field")
        XCTAssertEqual(drill.run.options.count, 0, "no options")
        XCTAssertTrue(drill.gapHint.exists, "the translation")
        XCTAssertFalse(drill.promptTense.exists, "the tense waits for the answer")
        attachScreenshot("typed gap question")
        XCTAssertEqual(drill.answer(right: true), "right")
        XCTAssertTrue(drill.promptTense.waitForExistence(timeout: TestData.Timeouts.medium), "the tense line")
        XCTAssertTrue(drill.example.waitForExistence(timeout: TestData.Timeouts.medium), "the full sentence")
        XCTAssertTrue(drill.example.label.contains("Κάνε"), drill.example.label)
    }

    /// 0408, #413: at the largest accessibility text size the gap question
    /// shows its whole sentence (it wraps inside the window, the gap mark and
    /// the citation in it) with the translation under it, and every option
    /// scrolls into reach; the tense line still waits for the answer.
    func testGapQuestionAtTheLargestTextSize() throws {
        let drill = openConjugation()
        drill.start()
        XCTAssertTrue(drill.waitForGapQuestion(), "a gap question")
        let window = app.windows.firstMatch.frame
        XCTAssertTrue(drill.gapTitle.exists, "Fill the gap")
        XCTAssertGreaterThanOrEqual(drill.gapSentence.frame.minX, window.minX - 0.5, "the sentence is not cut on the left")
        XCTAssertLessThanOrEqual(drill.gapSentence.frame.maxX, window.maxX + 0.5, "the sentence wraps inside the window")
        let label = drill.gapSentence.label
        XCTAssertTrue(label.contains("blank") && label.hasSuffix("κάνω"), label)
        XCTAssertTrue(drill.gapHint.exists, "the translation")
        XCTAssertLessThanOrEqual(drill.gapHint.frame.maxX, window.maxX + 0.5, "the translation wraps inside the window")
        XCTAssertGreaterThan(drill.gapHint.frame.minY, drill.gapSentence.frame.minY, "under the sentence")
        XCTAssertFalse(drill.promptTense.exists, "the tense waits for the answer")
        attachScreenshot("gap question, largest text size")
        let options = drill.run.options
        XCTAssertEqual(options.count, 4, "the four options")
        for option in options {
            XCTAssertTrue(app.scrollToElement(option), "option \(option.label) scrolls into reach")
            XCTAssertLessThanOrEqual(option.frame.maxX, window.maxX + 0.5, "the option wraps inside the window")
        }
        XCTAssertEqual(drill.answer(right: true), "right")
        XCTAssertTrue(drill.promptTense.waitForExistence(timeout: TestData.Timeouts.medium), "the tense line")
        XCTAssertTrue(drill.example.waitForExistence(timeout: TestData.Timeouts.medium), "the full sentence")
        attachScreenshot("gap question, answered, largest text size")
    }

    /// #364: a cell without a sentence (a B2 tense) shows the panel as before.
    func testCellWithoutSentenceShowsNoExample() throws {
        let drill = openDefinition("γράφω")
        drill.practise()
        XCTAssertTrue(drill.waitForQuestion(), "question")
        XCTAssertEqual(drill.answer(right: true), "right")
        XCTAssertTrue(drill.tenseTable.waitForExistence(timeout: TestData.Timeouts.medium), "the whole tense")
        XCTAssertFalse(drill.example.waitForExistence(timeout: TestData.Timeouts.short), "no example")
    }

    /// #364: at the largest text size the bar scrolls to the example and
    /// Continue stays hittable. #385: so it does for a corpus sentence, whose
    /// label starts with the sentence and ends with its provenance, which
    /// wraps rather than crowd the sentence out.
    func testDrillExampleAtTheLargestTextSize() throws {
        let drill = openConjugation()
        drill.start()
        XCTAssertTrue(drill.waitForQuestion(), "question")
        XCTAssertEqual(drill.answer(right: true), "right")
        XCTAssertTrue(drill.example.waitForExistence(timeout: TestData.Timeouts.medium), "the example")
        XCTAssertTrue(app.scrollToElement(drill.example), "the bar scrolls to the example")
        XCTAssertTrue(drill.run.continueButton.isHittable, "Continue stays hittable")
        drill.run.tapContinue()

        XCTAssertTrue(drill.waitForQuestion(), "the corpus cell's question")
        XCTAssertEqual(drill.answer(right: true), "right")
        XCTAssertTrue(drill.example.waitForExistence(timeout: TestData.Timeouts.medium), "the corpus example")
        XCTAssertTrue(app.scrollToElement(drill.example), "the bar scrolls to the corpus example")
        let label = UITestHelpers.visible(drill.example.label)
        XCTAssertTrue(label.hasPrefix("Όταν ερχόμασταν"), "the sentence first: \(label)")
        XCTAssertTrue(label.hasSuffix("translation generated by LibreDict"), "the provenance last: \(label)")
        let window = app.windows.firstMatch.frame
        XCTAssertLessThanOrEqual(drill.example.frame.maxX, window.maxX + 0.5, "the example wraps inside the window")
        XCTAssertTrue(drill.run.continueButton.isHittable, "Continue stays hittable")
        attachScreenshot("drill example, corpus, largest text size")

        // The provenance itself, scrolled into the bar: whole, wrapped inside the window, under the sentence.
        let byline = app.staticTexts["example_byline_1"].firstMatch
        XCTAssertTrue(byline.waitForExistence(timeout: TestData.Timeouts.short), "the provenance")
        let bar = app.descendants(matching: .any)[AccessibilityIdentifiers.Exercise.feedback].scrollViews.firstMatch
        XCTAssertTrue(bar.exists, "the feedback bar's scroll view")
        for _ in 0..<8 where byline.frame.maxY > bar.frame.maxY + 0.5 {
            bar.swipeUp()
        }
        XCTAssertLessThanOrEqual(byline.frame.maxY, bar.frame.maxY + 0.5, "the bar scrolls to the provenance")
        XCTAssertEqual(UITestHelpers.visible(byline.label), Self.corpusByline, "the whole provenance")
        XCTAssertLessThanOrEqual(byline.frame.maxX, window.maxX + 0.5, "the provenance wraps inside the window")
        let sentence = app.staticTexts["example_sentence_1"].firstMatch
        if sentence.exists {
            XCTAssertGreaterThan(byline.frame.minY, sentence.frame.minY, "the provenance under the sentence")
        }
        XCTAssertTrue(drill.run.continueButton.isHittable, "Continue stays hittable")
        attachScreenshot("drill example, corpus provenance, largest text size")
    }

    // MARK: - Typed answers (0408, #408)

    /// A form without its accents: what Strict calls wrong and Lenient calls right.
    private func plain(_ form: String) -> String {
        form.folding(options: .diacriticInsensitive, locale: nil)
    }

    /// Strict accents: every question shows a field, not the options, and the tense line stays. The
    /// right form is right, the form without its accents is wrong with "Mind the accent" and the
    /// typed line, "Don't know" is wrong; none has a "You chose" line. The bar keeps the tense table.
    func testTypedRunUnderStrict() throws {
        let drill = openConjugation()
        drill.start()
        let run = drill.run
        XCTAssertTrue(drill.waitForQuestion(), "question 1")
        XCTAssertTrue(run.answerField.waitForExistence(timeout: TestData.Timeouts.medium), "the field")
        XCTAssertEqual(run.answerField.placeholderValue, "Type the form")
        XCTAssertTrue(run.options.isEmpty, "no options")
        XCTAssertTrue(drill.promptTense.exists && drill.promptPerson.exists, "the tense line stays")
        XCTAssertTrue(run.checkButton.exists && run.dontKnowButton.exists, "Check and Don't know")
        XCTAssertEqual(run.typeExpected().isEmpty, false)
        XCTAssertEqual(run.waitForFeedback(), "right", "the right form")
        XCTAssertTrue(drill.tenseTable.waitForExistence(timeout: TestData.Timeouts.medium), "the whole tense")
        XCTAssertFalse(run.youChose.exists, "a typed answer has no You chose line")
        XCTAssertFalse(run.typedDiff.exists, "a right answer has no typed line")
        run.tapContinue()

        // The form without its accents, from the first question that has an accent.
        var sawAccent = false
        for number in 2...5 where !sawAccent {
            XCTAssertTrue(drill.waitForQuestion(), "question \(number)")
            XCTAssertTrue(run.answerField.waitForExistence(timeout: TestData.Timeouts.medium), "the field")
            let expected = run.expectedAnswer
            if plain(expected) == expected {
                run.type(expected)
                XCTAssertEqual(run.waitForFeedback(), "right", expected)
            } else {
                sawAccent = true
                run.type(plain(expected))
                XCTAssertEqual(run.waitForFeedback(), "wrong", "Strict: a missing accent is wrong")
                XCTAssertTrue(run.feedbackText.contains("Mind the accent"), run.feedbackText)
                XCTAssertTrue(run.typedDiff.waitForExistence(timeout: TestData.Timeouts.short), "the typed line")
                XCTAssertFalse(run.youChose.exists, "no You chose line")
            }
            run.tapContinue()
        }
        XCTAssertTrue(sawAccent, "a form with an accent")

        XCTAssertTrue(drill.waitForQuestion(), "the next question")
        XCTAssertTrue(run.dontKnowButton.waitForExistence(timeout: TestData.Timeouts.medium), "Don't know")
        run.dontKnowButton.tap()
        XCTAssertEqual(run.waitForFeedback(), "wrong", "Don't know is wrong")
        XCTAssertFalse(run.typedDiff.exists, "no typed line for Don't know")
        XCTAssertFalse(run.youChose.exists, "no You chose line")
        XCTAssertTrue(drill.tenseTable.exists, "the whole tense")
    }

    /// Multiple choice: the options show as before and there is no field.
    func testChoiceModeKeepsOptions() throws {
        let drill = openConjugation()
        drill.start()
        XCTAssertTrue(drill.waitForQuestion(), "a question")
        XCTAssertEqual(drill.run.options.count, 4, "four options")
        XCTAssertFalse(drill.run.answerField.exists, "no field")
        XCTAssertEqual(drill.answer(right: true), "right")
    }

    /// Practise on γράφω follows the mode: Lenient, a field; the form without its accents counts as
    /// right (`accent`, "Mind the accent" under "Right!").
    func testPractiseTyped() throws {
        let drill = openDefinition("γράφω")
        drill.practise()
        let run = drill.run
        var accents = 0
        for number in 1...3 {
            XCTAssertTrue(drill.waitForQuestion(), "question \(number)")
            XCTAssertTrue(run.answerField.waitForExistence(timeout: TestData.Timeouts.medium), "the field")
            XCTAssertTrue(run.options.isEmpty, "no options")
            let expected = run.expectedAnswer
            if plain(expected) == expected {
                run.type(expected)
                XCTAssertEqual(run.waitForFeedback(), "right", expected)
            } else {
                accents += 1
                run.type(plain(expected))
                XCTAssertEqual(run.waitForFeedback(), "accent", "Lenient: a missing accent counts as right")
                XCTAssertTrue(run.feedbackText.contains("Mind the accent"), run.feedbackText)
            }
            run.tapContinue()
        }
        XCTAssertGreaterThan(accents, 0, "a form with an accent")
        XCTAssertTrue(run.summary.waitForExistence(timeout: TestData.Timeouts.medium), "the summary")
    }

    /// The largest text size, with the keyboard open: the field is whole, on the screen, above the
    /// keyboard and under the header. After a slip, "Almost" shows its typed line whole and above the
    /// keyboard, with the field above it. Run on iPhone SE and iPhone 17.
    func testTypedFieldAtLargestTextSize() throws {
        let drill = openConjugation()
        XCTAssertTrue(app.scrollToElement(drill.startButton), "Start")
        drill.start()
        let run = drill.run
        XCTAssertTrue(drill.waitForQuestion(), "question 1")
        XCTAssertTrue(run.answerField.waitForExistence(timeout: TestData.Timeouts.medium), "the field")
        let screen = app.windows.firstMatch.frame
        let keyboard = app.keyboards.firstMatch
        let header = app.buttons["exercise_close"].firstMatch
        _ = keyboard.waitForExistence(timeout: TestData.Timeouts.short)
        // The view settles: the field scrolls above the keyboard (animated).
        func settle(_ element: XCUIElement) {
            let deadline = Date().addingTimeInterval(TestData.Timeouts.short)
            while Date() < deadline, element.frame.maxY > (keyboard.exists ? keyboard.frame.minY : screen.maxY) {
                Thread.sleep(forTimeInterval: 0.2)
            }
        }
        settle(run.answerField)
        var field = run.answerField.frame
        attachScreenshot("typed drill field, accessibility XXXL")
        XCTAssertTrue(screen.contains(field), "the field is on the screen: \(field) in \(screen)")
        XCTAssertGreaterThanOrEqual(field.minY, header.frame.maxY - 1, "the field is not under the header")
        if keyboard.exists {
            XCTAssertLessThanOrEqual(field.maxY, keyboard.frame.minY, "the field is above the keyboard: \(field)")
        }

        let expected = run.expectedAnswer
        XCTAssertGreaterThanOrEqual(expected.count, 5, "a form of 5 letters or more")
        let typed = String(expected.dropLast(2)) + String(expected.suffix(2).reversed())
        run.type(typed)
        XCTAssertTrue(run.almost.waitForExistence(timeout: TestData.Timeouts.medium), "Almost")
        XCTAssertTrue(run.typedDiff.waitForExistence(timeout: TestData.Timeouts.short), "the typed line")
        settle(run.typedDiff)
        let line = run.typedDiff.frame
        field = run.answerField.frame
        attachScreenshot("typed drill, Almost, accessibility XXXL")
        XCTAssertTrue(screen.contains(line), "the typed line is on the screen: \(line) in \(screen)")
        XCTAssertGreaterThan(line.height, 20, "the typed line has a height")
        XCTAssertTrue(run.typedDiff.label.contains(typed), run.typedDiff.label)
        XCTAssertTrue(screen.contains(field), "the field is on the screen: \(field)")
        XCTAssertGreaterThanOrEqual(field.minY, header.frame.maxY - 1, "the field is not under the header")
        XCTAssertLessThanOrEqual(field.maxY, line.minY + 1, "the field is above the typed line")
        if keyboard.exists {
            XCTAssertLessThanOrEqual(line.maxY, keyboard.frame.minY, "the typed line is above the keyboard: \(line)")
            XCTAssertLessThanOrEqual(field.maxY, keyboard.frame.minY, "the field is above the keyboard: \(field)")
        }
        XCTAssertEqual(run.answerField.value as? String, typed, "the field keeps the text")
    }

    /// No learned language: Practise asks "Learn Greek via English?"; No
    /// stays on Definition; Yes starts the drill; then the Learn tab shows
    /// Greek's home, not the picker.
    func testPractiseAsksLearnGreekFirst() throws {
        let drill = openDefinition("γράφω")
        drill.practise()
        let alert = app.alerts["Learn Greek via English?"]
        XCTAssertTrue(alert.waitForExistence(timeout: TestData.Timeouts.medium), "the alert")
        alert.buttons["No"].tap()
        XCTAssertFalse(drill.run.view.waitForExistence(timeout: TestData.Timeouts.short), "No: no drill")
        XCTAssertTrue(drill.practiseButton.exists, "still on Definition")

        drill.practise()
        XCTAssertTrue(alert.waitForExistence(timeout: TestData.Timeouts.medium), "the alert again")
        alert.buttons["Yes"].tap()
        XCTAssertTrue(drill.run.view.waitForExistence(timeout: TestData.Timeouts.medium), "Yes: the drill")
        XCTAssertTrue(drill.waitForQuestion(), "a question")
        XCTAssertEqual(drill.promptVerb.label, "γράφω")
        drill.run.closeButton.tap()
        XCTAssertTrue(drill.practiseButton.waitForExistence(timeout: TestData.Timeouts.medium), "back on Definition")

        let learnPage = tabBarPage.tapLearnTab()
        XCTAssertTrue(learnPage.waitForHome(timeout: TestData.Timeouts.long), "Greek is learned: its home")
        XCTAssertFalse(learnPage.picker.exists, "not the picker")
    }

    /// `-learningFixture bilingual`: the row with Greek chosen, none with English.
    func testRowOnlyForGreek() throws {
        let learnPage = tabBarPage.tapLearnTab()
        XCTAssertTrue(learnPage.waitForHome(timeout: TestData.Timeouts.long), "the Learn home")
        XCTAssertTrue(app.scrollToElement(learnPage.trainerConjugation), "Greek: the Conjugation row")
        learnPage.selectLanguage(named: "English")
        XCTAssertTrue(learnPage.trainerConjugation.waitForNonExistence(timeout: TestData.Timeouts.medium),
                      "English: no Conjugation row")
        XCTAssertTrue(learnPage.trainerRecognition.exists, "the other trainers stay")
        learnPage.selectLanguage(named: "Greek")
        // Sentences (0408, #432) pushes the row down: the lazy List builds it once scrolled to.
        XCTAssertTrue(app.scrollToElement(learnPage.trainerConjugation), "Greek again: the row")
    }

    /// The topic Rule opens for γράφω, by the tense line's start (English).
    private static let grafoTopics: [(tense: String, id: String, title: String)] = [
        ("Present", "ell-present-1", "Present tense: first conjugation"),
        ("Aorist", "ell-aorist-regular", "The aorist of regular verbs and the augment"),
        ("Future: simple form", "ell-future", "The future with θα"),
        ("Subjunctive: simple form", "ell-na-perfective", "να + the simple form"),
        ("Imperative", "ell-imperative", "The imperative"),
    ]

    /// Practise on γράφω: after the answer, Rule opens the topic of the
    /// question's tense in a sheet, with no Practise; a word there opens its
    /// Definition, also without Practise. Done returns to the same answer's
    /// feedback, and Continue goes on.
    func testRuleOpensTheTensesTopic() throws {
        let drill = openDefinition("γράφω")
        drill.practise()
        XCTAssertTrue(drill.waitForQuestion(), "a question")
        let grammar = GrammarPage(app: app)
        XCTAssertFalse(grammar.ruleButton.exists, "no Rule before the answer")
        let line = drill.promptTense.label
        let topic = try XCTUnwrap(Self.grafoTopics.first { line.hasPrefix($0.tense) }, "a topic for '\(line)'")
        XCTAssertEqual(drill.answer(right: true), "right")
        XCTAssertTrue(grammar.ruleButton.waitForExistence(timeout: TestData.Timeouts.medium), "Rule beside Continue")
        XCTAssertTrue(grammar.ruleButton.label.hasPrefix("Grammar rule: "), grammar.ruleButton.label)
        XCTAssertTrue(drill.run.continueButton.exists)
        grammar.ruleButton.tap()

        // The Definition the run covers stays in the hierarchy: look inside the sheet.
        let sheet = grammar.sheet
        XCTAssertTrue(sheet.waitForExistence(timeout: TestData.Timeouts.medium), "the sheet")
        XCTAssertTrue(grammar.waitForTopic(), "the topic")
        XCTAssertTrue(sheet.descendants(matching: .any)[AccessibilityIdentifiers.Grammar.title].exists, "in the sheet")
        XCTAssertEqual(grammar.title.label, topic.title, "the topic of '\(line)'")
        XCTAssertFalse(grammar.practiseButton.exists, "no Practise in the sheet")
        XCTAssertTrue(grammar.sheetDone.exists, "Done")

        // γράφω's word link, on this topic or on a related one.
        if !grammar.word("γράφω").exists {
            let related = ["ell-aorist-regular", "ell-imperative"].map(grammar.related).first { $0.exists }
            grammar.tapOnTopic(try XCTUnwrap(related, "a related topic with γράφω"), "a related topic")
            XCTAssertTrue(grammar.word("γράφω").waitForExistence(timeout: TestData.Timeouts.medium), "γράφω's row")
            XCTAssertFalse(grammar.practiseButton.exists, "no Practise on a related topic in the sheet")
        }
        grammar.tapOnTopic(grammar.word("γράφω"), "γράφω's row")
        XCTAssertTrue(sheet.descendants(matching: .any)[AccessibilityIdentifiers.Inflection.table].firstMatch
            .waitForExistence(timeout: TestData.Timeouts.long), "γράφω's Definition with its table, in the sheet")
        XCTAssertFalse(sheet.buttons[AccessibilityIdentifiers.Conjugation.practiseButton].firstMatch
            .waitForExistence(timeout: TestData.Timeouts.short), "no Practise on a Definition in the sheet")
        XCTAssertTrue(sheet.descendants(matching: .any)[AccessibilityIdentifiers.Grammar.definitionSection].exists,
                      "its Grammar section still shows")

        // Back to the sheet's root, then Done.
        while !grammar.sheetDone.exists, app.navigationBars.firstMatch.buttons.count > 0 {
            grammar.goBack()
            _ = grammar.sheetDone.waitForExistence(timeout: TestData.Timeouts.short)
        }
        grammar.sheetDone.tap()
        XCTAssertTrue(grammar.sheet.waitForNonExistence(timeout: TestData.Timeouts.medium), "the sheet closes")
        XCTAssertTrue(drill.run.feedback.exists, "the same answer's feedback")
        XCTAssertEqual(drill.run.feedback.value as? String, "right")
        XCTAssertTrue(grammar.ruleButton.exists, "Rule stays")
        drill.run.tapContinue()
        XCTAssertTrue(drill.waitForQuestion(), "Continue goes on")
        XCTAssertFalse(grammar.ruleButton.exists)
    }

    /// #362 (0133): the imperative topic lists έρχομαι, so its imperative
    /// question (έλα) shows Rule, which opens "The imperative".
    func testErchomaiImperativeShowsRule() throws {
        let drill = openDefinition("έρχομαι")
        drill.practise()
        XCTAssertTrue(drill.waitForQuestion(), "a question")
        XCTAssertTrue(drill.promptTense.label.hasPrefix("Imperative: simple form"), drill.promptTense.label)
        let grammar = GrammarPage(app: app)
        XCTAssertFalse(grammar.ruleButton.exists, "no Rule before the answer")
        XCTAssertEqual(drill.answer(right: true), "right")
        XCTAssertTrue(grammar.ruleButton.waitForExistence(timeout: TestData.Timeouts.medium), "Rule beside Continue")
        grammar.ruleButton.tap()
        XCTAssertTrue(grammar.sheet.waitForExistence(timeout: TestData.Timeouts.medium), "the sheet")
        XCTAssertTrue(grammar.waitForTopic(), "the topic")
        XCTAssertEqual(grammar.title.label, "The imperative")
        attachScreenshot("έρχομαι, Rule: the imperative")
    }

    /// #373 (0132): Practise on πίνω, `-drillPlan` its simple passive
    /// imperative then its present: the imperative is no drill cell, so the
    /// present comes first, and no question reads "Imperative: simple form,
    /// passive".
    func testNoPassiveImperativeOfAnActiveVerb() throws {
        let drill = openDefinition("πίνω")
        drill.practise()
        XCTAssertTrue(drill.waitForQuestion(), "a question")
        XCTAssertEqual(drill.promptTense.label, "Present", "the present comes first")
        XCTAssertFalse(drill.promptTense.label.contains("passive"), drill.promptTense.label)
        XCTAssertEqual(drill.answer(right: true), "right")
        drill.run.tapContinue()
        drill.run.tapDone()
    }

    /// Tenses up to B1 (Greek B1 checked): Practise on γράφω asks tenses
    /// with no 2.0 topic (the imperfect, the continuous future and
    /// subjunctive, the passive of γράφω, a verb with both voices), which
    /// have no Rule; the others have it.
    func testNoRuleWithoutATopic() throws {
        let drill = openDefinition("γράφω")
        drill.practise()
        let grammar = GrammarPage(app: app)
        var without: [String] = []
        var with: [String] = []
        while without.isEmpty || with.isEmpty, with.count + without.count < 15, drill.waitForQuestion() {
            let line = drill.promptTense.label
            let hasTopic = !line.contains("passive") && !line.hasPrefix("Imperfect")
                && !line.hasPrefix("Future: continuous") && !line.hasPrefix("Subjunctive: continuous")
            XCTAssertEqual(drill.answer(right: true), "right", line)
            XCTAssertTrue(drill.run.continueButton.waitForExistence(timeout: TestData.Timeouts.medium))
            XCTAssertEqual(grammar.ruleButton.exists, hasTopic, "Rule for '\(line)'")
            if hasTopic { with.append(line) } else { without.append(line) }
            drill.run.tapContinue()
        }
        XCTAssertFalse(without.isEmpty, "a question without a topic; asked \(with)")
        XCTAssertFalse(with.isEmpty, "a question with a topic; asked \(without)")
    }

    /// #331: Speak words is on by default: each drill question speaks its
    /// verb as the prompt cites it (the verb's value is the word spoken).
    func testDrillSpeaksItsVerb() throws {
        let drill = openConjugation()
        drill.start()
        for n in 1...2 {
            XCTAssertTrue(drill.waitForQuestion(), "question \(n)")
            let verb = drill.promptVerb.label.precomposedStringWithCanonicalMapping
            XCTAssertFalse(verb.isEmpty)
            XCTAssertEqual(drill.spokenVerb, verb, "question \(n) speaks \(verb)")
            XCTAssertEqual(drill.answer(right: true), "right")
            drill.run.tapContinue()
        }
        XCTAssertTrue(drill.run.summary.waitForExistence(timeout: TestData.Timeouts.medium), "the summary")
    }

    /// #386 (0130, "Five verb glosses"): Greek A1 checked, the Conjugation
    /// row of Greek's Grammar section starts the drill, and its σβήνω
    /// question shows the new gloss under the verb.
    func testDrillShowsTheNewGloss() throws {
        let drill = openConjugation()
        drill.start()
        XCTAssertTrue(drill.waitForQuestion(), "the σβήνω question")
        XCTAssertEqual(drill.promptVerb.label.precomposedStringWithCanonicalMapping, "σβήνω")
        XCTAssertEqual(drill.promptTranslation.label, "to erase; to switch off, to put out (a fire)")
    }

    /// No Greek pack (`-resetPacks`): "Download Greek to practise
    /// conjugation." and Download, whose install (from the committed
    /// assets) brings Start.
    func testNeedsTheGreekPack() throws {
        let drill = openConjugation()
        XCTAssertTrue(drill.needsGreek.waitForExistence(timeout: TestData.Timeouts.medium), "the download first")
        XCTAssertEqual(drill.needsGreek.label, "Download Greek to practise conjugation.")
        XCTAssertFalse(drill.startButton.exists, "no Start")
        XCTAssertTrue(drill.downloadGreek.exists, "Download")
        XCTAssertTrue(drill.downloadGreek.label.hasPrefix("Download · "), drill.downloadGreek.label)
        drill.downloadGreek.tap()
        XCTAssertTrue(drill.startButton.waitForExistence(timeout: 180), "the Greek pack installed: Start")
        XCTAssertFalse(drill.needsGreek.exists)
        XCTAssertEqual(drill.lists.label, "Verbs from Greek A1")
    }
}
