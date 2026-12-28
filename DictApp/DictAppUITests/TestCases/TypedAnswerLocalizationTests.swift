import XCTest

/// 0408, #442: the marks of a typed answer in every UI language (el, ru, es,
/// ar) and at the largest text size. The learned language is Greek, so the
/// typed line mixes the UI language with Greek letters (right to left in
/// Arabic). Screenshots stay in the result bundle for a human check.
final class TypedAnswerLocalizationTests: XCTestCase {

    var app: XCUIApplication!
    var learnPage: LearnPage!

    /// The fixture's words by meaning (Greek A1's translations, #465).
    private static let meanings = ["to write": "γράφω", "house, residence; (family) home": "σπίτι", "water": "νερό",
                                   "good": "καλός", "to be; I am": "είμαι", "book": "βιβλίο"]

    /// The UI language of the test, from its name.
    private var uiLanguage: String {
        for code in ["El", "Ru", "Es", "Ar"] where name.contains("In\(code)") { return code.lowercased() }
        return "en"
    }

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = LibreDictApp()
        var arguments = ["-disableReviewPrompt", "-resetData", "-learningAnswerHints", "-learningSeed", "442",
                         "-learningFixture", "due"] + UITestHelpers.packArguments("all")
        if uiLanguage != "en" {
            arguments += ["-AppleLanguages", "(\(uiLanguage))", "-AppleLocale", uiLanguage]
        }
        if name.contains("AtLargestTextSize") {
            arguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        }
        app.launchArguments = arguments
        app.launchEnvironment["OS_ACTIVITY_MODE"] = "disable"
        XCUIDevice.shared.orientation = .portrait
        app.launch()
        learnPage = TabBarPage(app: app).tapLearnTab()
        XCTAssertTrue(learnPage.waitForHome(timeout: TestData.Timeouts.long), "the Learn home")
    }

    override func tearDownWithError() throws {
        // A persisted language must not bleed into the next suite.
        if uiLanguage != "en", let app {
            app.terminate()
            let cleanup = LibreDictApp()
            cleanup.launchArguments += ["-disableReviewPrompt", "-AppleLanguages", "(en)", "-resetData"]
            cleanup.launch()
            cleanup.terminate()
        }
        app = nil
        learnPage = nil
    }

    // MARK: - Helpers

    private func openRun() throws -> ExercisePage {
        if name.contains("AtLargestTextSize") {
            XCTAssertTrue(app.scrollToElement(learnPage.trainerProduction), "the Production row")
        }
        return learnPage.openTrainer(production: true)
    }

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

    private func slip(of word: String) -> String {
        String(word.dropLast(2)) + String(word.suffix(2).reversed())
    }

    private func attachScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// Almost, with the marks, then a wrong answer with the marks of an accent.
    private func runTheMarks(_ language: String) throws {
        let run = try openRun()
        let word = try askLongWord(run)
        let typed = slip(of: word)
        run.type(typed)
        XCTAssertTrue(run.almost.waitForExistence(timeout: TestData.Timeouts.medium), "Almost (\(language))")
        XCTAssertTrue(run.typedDiff.waitForExistence(timeout: TestData.Timeouts.short), "the typed line (\(language))")
        let label = run.typedDiff.label
        XCTAssertTrue(label.contains(typed), "the label spells the typed Greek word: \(label)")
        XCTAssertFalse(label.contains("%"), "no format placeholder left: \(label)")
        if language == "ar" {
            XCTAssertEqual(label.unicodeScalars.first, "\u{200F}", "Arabic starts with U+200F: \(label)")
        }
        XCTAssertFalse(label.contains("letters differ") || label.contains("letter differs"),
                       "the count is in the UI language: \(label)")
        attachScreenshot("Almost, \(language)")

        // The accent is a letter: the word without its accents is an accent answer in Lenient mode.
        run.dontKnowButton.tap()
        XCTAssertEqual(run.waitForFeedback(), "wrong")
        run.tapContinue()
        let next = try askedWord(run)
        let plain = next.folding(options: .diacriticInsensitive, locale: nil)
        XCTAssertNotEqual(plain, next, "\(next) has an accent")
        run.type(plain)
        let outcome = run.waitForFeedback()
        XCTAssertEqual(outcome, "accent", "the accent answer")
        XCTAssertTrue(run.typedDiff.waitForExistence(timeout: TestData.Timeouts.short), "the typed line of an accent answer")
        let accentLabel = run.typedDiff.label
        XCTAssertTrue(accentLabel.contains(plain), accentLabel)
        XCTAssertTrue(accentLabel.contains("1") || accentLabel.contains("\u{0661}"), "one place differs (the accent): \(accentLabel)")
        attachScreenshot("Accent answer, \(language)")
    }

    /// #473: answers right until the run asks σπίτι ("house, home, habitation"), then types
    /// οίκος ("house", a word of the Greek list): the synonym bar.
    private func typeASynonym(_ run: ExercisePage) throws {
        var word = try askedWord(run)
        for _ in 0..<6 where word != "σπίτι" {
            let previous = run.prompt.label
            run.type(word)
            XCTAssertEqual(run.waitForFeedback(), "right", word)
            run.tapContinue()
            word = try askedWord(run, after: previous)
        }
        XCTAssertEqual(word, "σπίτι", "the run asks σπίτι")
        run.type("οίκος")
        XCTAssertTrue(run.synonym.waitForExistence(timeout: TestData.Timeouts.medium), "the synonym bar")
    }

    /// #473: "Another word with this meaning" in the UI language, as a text VoiceOver reads. Arabic
    /// reads right to left: the line starts at the right edge.
    private func runTheSynonym(_ language: String, _ text: String) throws {
        let run = try openRun()
        try typeASynonym(run)
        let line = run.synonym.staticTexts[text]
        XCTAssertTrue(line.exists, "\(language): \(run.synonym.staticTexts.allElementsBoundByIndex.map(\.label))")
        XCTAssertFalse(run.typedDiff.exists, "no typed line")
        if language == "ar" {
            let bar = run.synonym.frame
            XCTAssertGreaterThan(line.frame.midX, bar.midX, "right to left: the line is on the right, \(line.frame) in \(bar)")
        }
        attachScreenshot("Synonym, \(language)")
    }

    // MARK: - Tests

    func testSynonymInEl() throws { try runTheSynonym("el", "Άλλη λέξη με αυτή τη σημασία") }
    func testSynonymInRu() throws { try runTheSynonym("ru", "Другое слово с этим значением") }
    func testSynonymInEs() throws { try runTheSynonym("es", "Otra palabra con este significado") }
    func testSynonymInAr() throws { try runTheSynonym("ar", "كلمة أخرى بهذا المعنى") }

    /// #473: at the largest accessibility size the synonym line shows under the field, on the screen
    /// and above the keyboard, and Check stays reachable.
    func testSynonymAtLargestTextSize() throws {
        let run = try openRun()
        try typeASynonym(run)
        let line = run.synonym.staticTexts["Another word with this meaning"]
        XCTAssertTrue(line.exists, "the text")
        let screen = app.windows.firstMatch.frame
        let keyboard = app.keyboards.firstMatch
        // The view scrolls the line to the foot of the room above the keyboard (animated).
        let deadline = Date().addingTimeInterval(TestData.Timeouts.short)
        while Date() < deadline, line.frame.maxY > (keyboard.exists ? keyboard.frame.minY : screen.maxY) {
            Thread.sleep(forTimeInterval: 0.2)
        }
        attachScreenshot("Synonym, accessibility XXXL")
        XCTAssertTrue(screen.contains(line.frame), "the line is on the screen: \(line.frame) in \(screen)")
        XCTAssertGreaterThan(line.frame.height, 20, "the line has a height")
        XCTAssertLessThanOrEqual(run.answerField.frame.maxY, run.synonym.frame.minY + 1,
                                 "the field is above the line: \(run.answerField.frame) / \(run.synonym.frame)")
        if keyboard.exists {
            XCTAssertLessThanOrEqual(line.frame.maxY, keyboard.frame.minY,
                                     "the line is not under the keyboard: \(line.frame) / \(keyboard.frame)")
        }
        XCTAssertTrue(app.scrollToElement(run.checkButton), "Check is reachable")
    }

    func testMarksInEl() throws { try runTheMarks("el") }
    func testMarksInRu() throws { try runTheMarks("ru") }
    func testMarksInEs() throws { try runTheMarks("es") }
    func testMarksInAr() throws { try runTheMarks("ar") }

    /// At the largest accessibility size the typed line of "Almost" stays whole
    /// and on the screen, and Check stays reachable.
    func testAlmostAtLargestTextSize() throws {
        let run = try openRun()
        let word = try askLongWord(run)
        let typed = slip(of: word)
        run.type(typed)
        XCTAssertTrue(run.almost.waitForExistence(timeout: TestData.Timeouts.medium), "Almost")
        XCTAssertTrue(run.typedDiff.waitForExistence(timeout: TestData.Timeouts.short), "the typed line")
        let screen = app.windows.firstMatch.frame
        let keyboard = app.keyboards.firstMatch
        let header = app.buttons["exercise_close"].firstMatch
        // The view scrolls the typed line to the foot of the room above the keyboard (animated).
        let deadline = Date().addingTimeInterval(TestData.Timeouts.short)
        while Date() < deadline, run.typedDiff.frame.maxY > (keyboard.exists ? keyboard.frame.minY : screen.maxY) {
            Thread.sleep(forTimeInterval: 0.2)
        }
        let line = run.typedDiff.frame
        let field = run.answerField.frame
        attachScreenshot("Almost, accessibility XXXL")
        XCTAssertTrue(screen.contains(line), "the typed line is on the screen: \(line) in \(screen)")
        XCTAssertGreaterThan(line.height, 20, "the typed line has a height")
        XCTAssertTrue(run.typedDiff.label.contains(typed), run.typedDiff.label)
        XCTAssertTrue(screen.contains(field), "the answer field is on the screen: \(field)")
        XCTAssertGreaterThanOrEqual(field.minY, header.frame.maxY - 1, "the field is not under the header: \(field) / \(header.frame)")
        XCTAssertLessThanOrEqual(field.maxY, line.minY + 1, "the field is above the typed line: \(field) / \(line)")
        if keyboard.exists {
            XCTAssertLessThanOrEqual(line.maxY, keyboard.frame.minY,
                                     "the typed line is not under the keyboard: \(line) / \(keyboard.frame)")
            XCTAssertLessThanOrEqual(field.maxY, keyboard.frame.minY, "the field is above the keyboard: \(field)")
        }
        XCTAssertLessThanOrEqual(field.maxY, run.almost.frame.minY + 1,
                                 "the field is not under the Almost block: \(field) / \(run.almost.frame)")
    }
}
