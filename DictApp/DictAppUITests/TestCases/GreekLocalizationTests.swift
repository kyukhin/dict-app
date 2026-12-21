import XCTest

/// UI coverage for Issue #88: the app presents a fully localized **Greek**
/// interface. Tabs are reached through `app.tabButton(_:)`: by index in a tab
/// bar (Search 0, Learn 1, History 2, Settings 3; Greek is LTR), by SF
/// Symbol on the iPadOS 26 tab strip, as in `SpanishLocalizationTests`.
///
/// Launch path: `-AppleLanguages (el) -resetData`. `-resetData` drops any
/// persisted in-app language inside `LocalizationManager.init` (#74), so the
/// device language decides and the launch is deterministic. With the process
/// language Greek, system chrome (search Cancel, back buttons) is Greek too,
/// so the English leak sweep covers it. Only `testLanguagePickerOffersGreek`
/// persists a language, and it restores English in a teardown block.
///
/// - No `TabBarPage.tap*Tab` (each tap checks the Greek label and title here)
///   and no `SearchPage` helpers that match English system labels.
/// - Section headers are matched after folding case, accents and final sigma:
///   iOS uppercases grouped-list headers and Greek uppercase drops the tonos.
/// - Screenshots of every main screen are attached (`.keepAlways`) for the
///   truncation / overlap review.
final class GreekLocalizationTests: XCTestCase {

    private var app: XCUIApplication!

    /// Pinned Greek tab labels (DESIGN_DOC.md §4b).
    enum GreekTab {
        static let search = "Αναζήτηση"
        static let learn = "Μάθηση"
        static let history = "Ιστορικό"
        static let settings = "Ρυθμίσεις"
    }

    /// The shared tabs (index 0–3); Greek labels and titles in the extension
    /// at the end of this file.
    private typealias Tab = TabBarPage.Tab

    /// English UI values of the screens under test (en catalog), plus the
    /// system words a Greek process must not show. Compared case-insensitively
    /// and exactly, so a gloss such as "dog" never trips it.
    private static let englishDenylist: Set<String> = [
        "search", "learn", "history", "settings", "dictionary", "recent", "search words...",
        "interface language", "language", "result sorting", "sort by", "relevance", "preferred dictionary first",
        "dictionaries", "dictionary order", "manage dictionaries", "about", "offline dictionary",
        "support", "report a bug", "write a review", "credits", "version",
        "no history", "clear", "direction", "source id", "entries", "license",
        "turn on reading mode", "turn off reading mode", "speak word", "stop learning", "remove from my words",
        "which language do you want to learn?", "with word lists", "today", "my words", "learning language",
        "choose lists or tap learn on a word", "greek", "english",
        "loading dictionary...", "loading…", "back", "cancel", "greek – english",
    ]

    /// An untranslated key rendering as itself (`settings.title`,
    /// `dictionary.entries.count 5`).
    private static let rawKeyPattern = try? NSRegularExpression(pattern: #"^[a-z][A-Za-z]*(\.[A-Za-z]+)+( .*)?$"#)

    /// "147.229" / "1.234": `el` groups thousands with a dot.
    private static let greekGroupedNumber = #"\d{1,3}(\.\d{3})+"#

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = LibreDictApp()
        app.launchArguments.append("-disableReviewPrompt")
        // Issue #237: every language pack, installed from the committed assets.
        app.launchArguments += UITestHelpers.packArguments()
        app.launchArguments.append("-resetData")
        app.launchArguments += ["-AppleLanguages", "(el)"]
        app.launchArguments += ["-AppleLocale", "el"]
        // The Greek (i) detail carries two ~9 KB Apache texts: silence the
        // app's os_log so XCTest's log volume cannot crash it (iOS 17.5).
        app.launchEnvironment["OS_ACTIVITY_MODE"] = "disable"

        // iOS 26 "Enable Dictation?" alert: dismiss instead of XCUI's default
        // (which opens a blocking privacy sheet). Springboard alerts follow the
        // device language; in-app ones follow Greek.
        addUIInterruptionMonitor(withDescription: "Enable Dictation alert") { alert in
            for label in ["Not Now", "Cancel", "Don't Enable", "Don't Allow",
                          "Όχι τώρα", "Ακύρωση", "Να μην επιτρέπεται", "Να μην ενεργοποιηθεί"] {
                let button = alert.buttons[label]
                if button.exists {
                    button.tap()
                    return true
                }
            }
            return false
        }

        // 0130, #154: Greek and English learned, their lists in the packs,
        // with the fixture's imported lists.
        if name.contains("testWordListsInGreek") {
            app.launchArguments += ["-learningLanguages", "ell,eng", "-wordListFixture", "lists"]
        }
        // 0134, #417: the examples are in the learned language; with none
        // learned, a Greek UI shows γράφω's English ones.
        if name.contains("testExamplesInGreek") {
            app.launchArguments += ["-learningLanguages", "ell"]
        }
        // 0132, #168: Greek A1's verbs, a two-question drill.
        if name.contains("testConjugationDrillInGreek") {
            app.launchArguments += ["-learningLanguages", "ell", "-learningLists", "ky-ell-a1", "-drillLength", "2",
                                    "-learningAnswerHints", "-learningSeed", "168", "-learning_answer_mode", "choice"]
        }
        // 0132, #364: the drill example in Greek.
        if name.contains("testDrillExampleInGreek") {
            app.launchArguments += ["-learningLanguages", "ell", "-learningLists", "ky-ell-a1", "-drillLength", "2",
                                    "-learningAnswerHints", "-learningSeed", "168", "-learning_answer_mode", "choice",
                                    "-drillPlan", "κάνω|imperativeSimple.active|2sg;κάνω|imperativeSimple.active|2sg"]
        }
        // 0131, #181: words due, typed answers.
        if name.contains("testTypedAnswerInGreek") {
            app.launchArguments += ["-learningFixture", "due", "-learningAnswerHints", "-learningSeed", "161",
                                    "-learning_answer_mode", "lenient"]
        }

        // Sim orientation persists across sessions; landscape breaks swipes.
        XCUIDevice.shared.orientation = .portrait
        app.launch()
        waitForColdSeed()
    }

    override func tearDownWithError() throws {
        app = nil
    }

    // MARK: - Tests

    /// AC1, AC2: the tab bar reads Αναζήτηση / Μάθηση / Ιστορικό /
    /// Ρυθμίσεις in that order, and no English tab label is left.
    func testAppLaunchesInGreek() throws {
        for tab in Tab.allCases {
            let button = tabButton(tab)
            XCTAssertTrue(button.waitForExistence(timeout: TestData.Timeouts.long), "tab \(tab.rawValue) must exist")
            XCTAssertEqual(button.label, tab.greekLabel, "tab \(tab.rawValue) must read its Greek label")
        }
        let gone = NSPredicate(format: "exists == FALSE")
        for english in ["Search", "Learn", "History", "Settings"] {
            expectation(for: gone, evaluatedWith: app.tabButton(labeled: english), handler: nil)
        }
        waitForExpectations(timeout: TestData.Timeouts.medium) { error in
            XCTAssertNil(error, "English tab labels must not appear in the Greek UI")
        }
        XCTAssertTrue(app.navigationBars["Λεξικό"].waitForExistence(timeout: TestData.Timeouts.medium),
                      "the app opens on the Search tab, titled 'Λεξικό'")
    }

    /// AC1, picker path: five options with their native names, Greek checked;
    /// switching to English and back flips the whole UI each way.
    func testLanguagePickerOffersGreek() throws {
        // This test persists a language: leave English behind for other suites.
        addTeardownBlock {
            let cleanup = LibreDictApp()
            cleanup.launchArguments += ["-disableReviewPrompt", "-resetData", "-AppleLanguages", "(en)"]
            cleanup.launch()
            cleanup.terminate()
        }

        openLanguagePicker()
        XCTAssertTrue(app.navigationBars["Γλώσσα"].waitForExistence(timeout: TestData.Timeouts.medium),
                      "picker title is 'Γλώσσα'")
        // Localized name (in Greek) + native name per option.
        let expected: [(code: String, greekName: String, nativeName: String)] = [
            ("en", "Αγγλικά", "English"), ("ru", "Ρωσικά", "Русский"), ("es", "Ισπανικά", "Español"),
            ("ar", "Αραβικά", "العربية"), ("el", "Ελληνικά", "Ελληνικά"),
        ]
        var previousY = -CGFloat.infinity
        for row in expected {
            let option = languageOption(row.code)
            XCTAssertTrue(option.waitForExistence(timeout: TestData.Timeouts.medium), "picker must offer '\(row.code)'")
            let texts = option.staticTexts.allElementsBoundByIndex.map(\.label)
            XCTAssertTrue(texts.contains(row.greekName) || option.label.contains(row.greekName),
                          "'\(row.code)' must show its Greek name '\(row.greekName)'; got \(texts) / '\(option.label)'")
            XCTAssertTrue(texts.contains(row.nativeName) || option.label.contains(row.nativeName),
                          "'\(row.code)' must show its native name '\(row.nativeName)'")
            XCTAssertGreaterThan(option.frame.minY, previousY, "options follow the manifest order")
            previousY = option.frame.minY
        }
        attachScreenshot("10-language-picker")
        // The English option's native name "English" is meant to be there
        // (checked above, with its Greek name): sweep the other rows only.
        try assertNoEnglishLeak(on: "language picker", skippingIdentifierPrefixes: ["ui_language_option_en"])

        // Re-picking the current language only pops back: no rebuild, the UI
        // stays Greek and on the Settings tab.
        languageOption("el").tap()
        XCTAssertTrue(languageOption("el").waitForNonExistence(timeout: TestData.Timeouts.medium),
                      "re-picking Ελληνικά must close the picker")
        XCTAssertTrue(app.navigationBars[GreekTab.settings].waitForExistence(timeout: TestData.Timeouts.medium),
                      "and return to Settings, not to a rebuilt Search tab")
        XCTAssertEqual(tabButton(.settings).label, GreekTab.settings)
        openLanguagePicker()

        // Greek → English.
        languageOption("en").tap()
        XCTAssertTrue(tabButtonLabeled("Settings").waitForExistence(timeout: TestData.Timeouts.long),
                      "after picking English the tab bar must read 'Settings'")
        XCTAssertTrue(tabButtonLabeled(GreekTab.settings).waitForNonExistence(timeout: TestData.Timeouts.medium),
                      "'Ρυθμίσεις' must disappear in the English UI")

        // English → Greek: the root rebuilt (.id(code)), so reopen Settings.
        openLanguagePicker(expectingTitle: "Settings")
        languageOption("el").tap()
        XCTAssertTrue(tabButtonLabeled(GreekTab.settings).waitForExistence(timeout: TestData.Timeouts.long),
                      "after picking Ελληνικά the tab bar must read 'Ρυθμίσεις'")
        XCTAssertTrue(tabButtonLabeled("Settings").waitForNonExistence(timeout: TestData.Timeouts.medium),
                      "'Settings' must disappear in the Greek UI")
        for tab in Tab.allCases {
            XCTAssertEqual(tabButton(tab).label, tab.greekLabel)
        }
        openTab(.settings)
        let link = app.descendants(matching: .any)["ui_language_link"]
        XCTAssertTrue(app.scrollToElement(link), "language row must be reachable")
        XCTAssertTrue(link.label.contains("Ελληνικά") || link.staticTexts["Ελληνικά"].exists,
                      "the language row shows the Greek choice; got '\(link.label)'")
    }

    /// AC2: Settings title, rows, headers and footers in Greek, top to bottom,
    /// with the English / raw-key sweep at both ends.
    func testSettingsScreenIsLocalizedInGreek() throws {
        openTab(.settings)

        let link = app.descendants(matching: .any)["ui_language_link"]
        XCTAssertTrue(link.waitForExistence(timeout: TestData.Timeouts.medium))
        XCTAssertTrue(link.label.contains("Γλώσσα") || link.staticTexts["Γλώσσα"].exists,
                      "language row label 'Γλώσσα'; got '\(link.label)'")
        XCTAssertTrue(link.label.contains("Ελληνικά") || link.staticTexts["Ελληνικά"].exists,
                      "language row value 'Ελληνικά'; got '\(link.label)'")
        for header in ["Γλώσσα διεπαφής", "Ταξινόμηση αποτελεσμάτων", "Λεξικά"] {
            XCTAssertTrue(waitForText(header), "Settings must show the header '\(header)'")
        }
        XCTAssertTrue(waitForText("Ταξινόμηση κατά"), "sort row label")
        XCTAssertTrue(waitForText("Συνάφεια", matchingValues: true), "default sort mode reads 'Συνάφεια'")
        XCTAssertTrue(waitForText("Σειρά λεξικών"), "Dictionary order row")
        XCTAssertTrue(waitForText("Διαχείριση λεξικών"), "Manage dictionaries row")
        attachScreenshot("05-settings-top")
        try assertNoEnglishLeak(on: "Settings (top)")

        for text in ["Υποστήριξη", "Αναφορά σφάλματος",
                     "Γράψτε μια κριτική", "Συντελεστές", "Πληροφορίες", "Λεξικό εκτός σύνδεσης", "Έκδοση"] {
            XCTAssertTrue(scrollAndFind(text), "Settings must show '\(text)'")
        }
        XCTAssertTrue(app.scrollToElement(app.descendants(matching: .any)["version_value"].firstMatch),
                      "the version row must be reachable")
        attachScreenshot("06-settings-bottom")
        try assertNoEnglishLeak(on: "Settings (bottom)")
    }

    /// #87 interplay, AC3: Greek pair first, titled "Ελληνικά – Αγγλικά",
    /// every caption a `.`-grouped "… λήμματα", (i) "Λεπτομέρειες: …".
    func testDictionaryOrderPutsGreekPairFirstWithGreekTitles() throws {
        openTab(.settings)
        let settings = SettingsPage(app: app)
        XCTAssertTrue(settings.openDictionaryOrder(), "Dictionary order must open")
        XCTAssertTrue(app.navigationBars["Σειρά λεξικών"].waitForExistence(timeout: TestData.Timeouts.medium))

        let greek = TestData.Pairs.greek
        let greekRow = app.staticTexts[AccessibilityIdentifiers.Settings.dictionaryOrderRow(pair: greek)].firstMatch
        XCTAssertTrue(greekRow.waitForExistence(timeout: TestData.Timeouts.long))
        XCTAssertEqual(settings.currentOrder(of: TestData.Pairs.all).first, greek,
                       "a fresh Greek install lists the Greek pair first")

        let titles: [String: String] = [
            TestData.Pairs.greek: "Ελληνικά – Αγγλικά", TestData.Pairs.english: "Αγγλικά",
            TestData.Pairs.russian: "Ρωσικά – Αγγλικά", TestData.Pairs.spanish: "Ισπανικά – Αγγλικά",
            TestData.Pairs.arabic: "Αραβικά – Αγγλικά",
        ]
        let captions = try orderRowCaptions()
        for pair in TestData.Pairs.all {
            let row = app.staticTexts[AccessibilityIdentifiers.Settings.dictionaryOrderRow(pair: pair)].firstMatch
            XCTAssertTrue(app.scrollToElement(row), "row '\(pair)' must be reachable")
            XCTAssertEqual(row.label, titles[pair], "row '\(pair)' title")
            let caption = try XCTUnwrap(captions[pair], "row '\(pair)' has no caption")
            XCTAssertNotNil(caption.range(of: "^\(Self.greekGroupedNumber) λήμματα$", options: .regularExpression),
                            "row '\(pair)' caption must be a '.'-grouped Greek count; got '\(caption)'")
        }
        XCTAssertTrue(app.scrollToElement(greekRow))
        let info = app.buttons[AccessibilityIdentifiers.Settings.dictionaryInfoButton(pair: greek)].firstMatch
        XCTAssertTrue(info.waitForExistence(timeout: TestData.Timeouts.medium))
        XCTAssertEqual(info.label, "Λεπτομέρειες: Ελληνικά – Αγγλικά")
        attachScreenshot("03-dictionary-order")
        try assertNoEnglishLeak(on: "Dictionary order")
    }

    /// AC2, AC3: the (i) detail of `ell-eng` — Greek title, directions and row
    /// labels, `.`-grouped entry counts, untranslated brand headers.
    func testGreekPairInfoDetailIsLocalized() throws {
        openTab(.settings)
        let page = SettingsPage(app: app).openInfo(pair: TestData.Pairs.greek)
        XCTAssertTrue(page.view.exists, "(i) must push the info detail")
        XCTAssertTrue(app.navigationBars["Ελληνικά – Αγγλικά"].waitForExistence(timeout: TestData.Timeouts.medium))

        let ids = AccessibilityIdentifiers.DictionaryInfo.self
        XCTAssertEqual(page.element(ids.sourceHeader(TestData.Sources.freedictEllEng)).label, "FreeDict",
                       "brand headers are not translated")
        XCTAssertEqual(page.element(ids.direction(TestData.Sources.freedictEllEng)).label, "Ελληνικά → Αγγλικά")
        for label in ["Κατεύθυνση", "Αναγνωριστικό πηγής", "Έκδοση", "Λήμματα"] {
            XCTAssertTrue(waitForText(label), "the detail must show the row label '\(label)'")
        }
        attachScreenshot("04-greek-pair-info")
        try assertNoEnglishLeak(on: "(i) detail", skippingIdentifierPrefixes: [
            "dictionary_info_license_", "dictionary_info_version_", "dictionary_info_source_id_",
        ])

        let expected: [(source: String, brand: String, direction: String)] = [
            (TestData.Sources.freedictEllEng, "FreeDict", "Ελληνικά → Αγγλικά"),
            (TestData.Sources.wordnetEllEng, "WordNet", "Ελληνικά → Αγγλικά"),
            (TestData.Sources.freedictEngEll, "FreeDict", "Αγγλικά → Ελληνικά"),
            (TestData.Sources.wordnetEngEll, "WordNet", "Αγγλικά → Ελληνικά"),
        ]
        for block in expected {
            XCTAssertTrue(page.revealElement(ids.sourceHeader(block.source)), "block for \(block.source)")
            XCTAssertEqual(page.element(ids.sourceHeader(block.source)).label, block.brand)
            XCTAssertTrue(page.revealElement(ids.direction(block.source)))
            XCTAssertEqual(page.element(ids.direction(block.source)).label, block.direction, block.source)
            XCTAssertTrue(page.revealElement(ids.entries(block.source)))
            let entries = page.element(ids.entries(block.source)).label
            XCTAssertNotNil(entries.range(of: "^\(Self.greekGroupedNumber)$", options: .regularExpression),
                            "\(block.source) entries must be '.'-grouped (all Greek sources exceed 999); got '\(entries)'")
            XCTAssertTrue(page.revealElement(ids.license(block.source)), "\(block.source) license")
            // A long license's label row can sit above the fold once its body is centred.
            XCTAssertTrue(waitForText("Άδεια χρήσης", onScreenOnly: false, timeout: TestData.Timeouts.short),
                          "the license row is labeled 'Άδεια χρήσης'")
        }
    }

    /// AC2 and 0131 #158 (`testLearnTabInGreek`): Search root, the empty
    /// History, the Learn tab's pair picker, a Greek search for "σκύλος",
    /// its definition and Learn with "Learn Greek via English?", then History, the Learn
    /// home and My words listing it.
    func testSearchHistoryLearnAreLocalizedInGreek() throws {
        // Search root.
        XCTAssertTrue(app.navigationBars["Λεξικό"].waitForExistence(timeout: TestData.Timeouts.long))
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: TestData.Timeouts.long))
        XCTAssertEqual(field.placeholderValue, "Αναζήτηση λέξεων…")
        let readingMode = app.buttons[AccessibilityIdentifiers.ReadingMode.toggle].firstMatch
        XCTAssertTrue(readingMode.waitForExistence(timeout: TestData.Timeouts.medium))
        XCTAssertEqual(readingMode.label, "Ενεργοποίηση λειτουργίας ανάγνωσης")
        try assertNoEnglishLeak(on: "Search root")

        // Empty states (-resetData cleared both).
        openTab(.history)
        XCTAssertTrue(waitForText("Χωρίς ιστορικό"), "History empty title")
        XCTAssertTrue(waitForText("Οι λέξεις που αναζητάτε θα εμφανίζονται εδώ."), "History empty description")
        attachScreenshot("07a-history-empty")
        try assertNoEnglishLeak(on: "History (empty)")
        openTab(.learn)
        XCTAssertTrue(waitForText("Ποια γλώσσα θέλετε να μάθετε;"), "the language picker asks in Greek")
        XCTAssertTrue(waitForText("Με λίστες λέξεων"), "the languages with lists are captioned in Greek")
        let learnPage = LearnPage(app: app)
        XCTAssertEqual(learnPage.pickerRow("ell", via: "eng").label, "Ελληνικά από τα αγγλικά")
        XCTAssertEqual(learnPage.pickerRow("eng", via: "ell").label, "Αγγλικά από τα ελληνικά",
                       "a Greek UI learns English via Greek by default")
        attachScreenshot("08a-learn-picker")
        try assertNoEnglishLeak(on: "Learn (picker)")

        // Greek search.
        openTab(.search)
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: TestData.Timeouts.long))
        search.tap()
        dismissSiriPrivacyNoticeIfPresent()
        app.searchFields.firstMatch.typeText("σκύλος")
        let typed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", "σκύλος"),
                                              object: app.searchFields.firstMatch)
        XCTAssertEqual(XCTWaiter.wait(for: [typed], timeout: TestData.Timeouts.medium), .completed,
                       "search field must contain the typed term (hardware keyboard must be off)")
        let results = app.collectionViews.firstMatch
        let greekCell = results.cells
            .containing(.any, identifier: AccessibilityIdentifiers.Search.sourceBadge(source: TestData.Sources.freedictEllEng))
            .containing(NSPredicate(format: "label == %@", "σκύλος"))
            .firstMatch
        XCTAssertTrue(greekCell.waitForExistence(timeout: TestData.Timeouts.long),
                      "'σκύλος' must list the FreeDict Greek → English entry")
        let badge = greekCell.descendants(matching: .any)[
            AccessibilityIdentifiers.Search.sourceBadge(source: TestData.Sources.freedictEllEng)].firstMatch
        XCTAssertEqual(badge.label, "Ελληνικά προς Αγγλικά, FreeDict", "badge VoiceOver label is Greek")
        dismissKeyboardIfPresent()
        attachScreenshot("01-search-results-skylos")

        // Definition.
        greekCell.tap()
        let definition = app.descendants(matching: .any)[AccessibilityIdentifiers.Definition.definitionView].firstMatch
        XCTAssertTrue(definition.waitForExistence(timeout: TestData.Timeouts.long), "definition must open")
        XCTAssertTrue(app.navigationBars["σκύλος"].waitForExistence(timeout: TestData.Timeouts.medium))
        XCTAssertTrue(definition.buttons["Εκφώνηση λέξης"].waitForExistence(timeout: TestData.Timeouts.medium),
                      "speaker button is labeled 'Εκφώνηση λέξης'")
        let learn = app.buttons[AccessibilityIdentifiers.Definition.learnButton].firstMatch
        XCTAssertTrue(learn.waitForExistence(timeout: TestData.Timeouts.medium))
        XCTAssertTrue(waitForLabel(of: learn, toBe: "Μάθηση"), "the Learn button reads 'Μάθηση'; got '\(learn.label)'")
        let content = app.descendants(matching: .any)[AccessibilityIdentifiers.Definition.definitionContent].firstMatch
        XCTAssertTrue(content.label.contains("dog"), "definition shows the English gloss; got '\(content.label.prefix(80))'")
        attachScreenshot("02-definition-skylos")
        try assertNoEnglishLeak(on: "Definition", skippingIdentifierPrefixes: ["definition_content"])
        learn.tap()
        let alert = app.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: TestData.Timeouts.medium), "Learn on a Greek word asks first")
        XCTAssertTrue(alert.staticTexts["Να μάθετε ελληνικά από τα αγγλικά;"].exists,
                      "the alert reads 'Να μάθετε ελληνικά από τα αγγλικά;'")
        XCTAssertTrue(alert.buttons["Όχι"].exists, "No reads 'Όχι'")
        attachScreenshot("02a-learn-greek-alert")
        alert.buttons["Ναι"].tap()
        XCTAssertTrue(waitForLabel(of: learn, toBe: "Διακοπή μάθησης"),
                      "after Learn the button reads 'Διακοπή μάθησης'; got '\(learn.label)'")

        // History lists the lookup.
        openTab(.history)
        let historyItem = app.descendants(matching: .any)[AccessibilityIdentifiers.History.historyItem(word: "σκύλος")].firstMatch
        XCTAssertTrue(historyItem.waitForExistence(timeout: TestData.Timeouts.long), "History must list σκύλος")
        XCTAssertTrue(app.navigationBars["Ιστορικό"].buttons["Εκκαθάριση"].waitForExistence(timeout: TestData.Timeouts.medium),
                      "History toolbar button reads 'Εκκαθάριση'")
        attachScreenshot("07-history")
        try assertNoEnglishLeak(on: "History", skippingCellContent: true)

        // The Learn home: Greek learned, σκύλος new.
        openTab(.learn)
        XCTAssertTrue(learnPage.waitForHome(), "Yes learned Greek: the home")
        XCTAssertTrue(waitForText("Σήμερα"), "the Today section")
        XCTAssertTrue(waitForLabel(of: learnPage.newCount, toBe: "Απομένει 1 νέα λέξη σήμερα"),
                      "one new word; got '\(learnPage.newCount.label)'")
        XCTAssertEqual(learnPage.dueCount.label, "0 λέξεις για επανάληψη")
        attachScreenshot("08b-learn-home")
        try assertNoEnglishLeak(on: "Learn (home)")

        // My words lists the word.
        let myWords = learnPage.tapMyWords()
        XCTAssertTrue(app.navigationBars["Οι λέξεις μου"].waitForExistence(timeout: TestData.Timeouts.medium))
        XCTAssertTrue(myWords.waitForWord("σκύλος"), "My words must list σκύλος")
        attachScreenshot("08-my-words")
        try assertNoEnglishLeak(on: "My words", skippingCellContent: true)
    }

    /// 0130, #154, #295: the list screens in Greek. "Όλες οι λίστες" opens
    /// "Λίστες" for Greek's tab: "Ελληνικά Α1" with "749 λέξεις" for Α2, then
    /// "Οι λίστες μου", and no English section (it is on English's tab); a
    /// list's screen reads "Μάθετε αυτή τη λίστα"; the Greek import heads
    /// its levels Α1 and Α2 in Greek letters; "Επιλογή λιστών" opens "Μάθηση
    /// από". No English is left.
    func testWordListsInGreek() throws {
        openTab(.learn)
        let learnPage = LearnPage(app: app)
        XCTAssertTrue(learnPage.waitForHome(timeout: TestData.Timeouts.long), "Greek learned: the home")
        try assertNoEnglishLeak(on: "Learn (home, lists)")
        let page = learnPage.tapAllLists()
        XCTAssertTrue(app.navigationBars["Λίστες"].waitForExistence(timeout: TestData.Timeouts.medium))
        let greekA1 = page.row("ky-ell-a1")
        XCTAssertTrue(greekA1.waitForExistence(timeout: TestData.Timeouts.medium), "Greek first")
        XCTAssertFalse(page.row("cefr-eng-a1").exists, "English's lists are on English's tab")
        XCTAssertFalse(app.staticTexts["Αγγλικά Α1"].exists, "no English section")
        attachScreenshot("10-lists")
        try assertNoEnglishLeak(on: "Lists", skippingCellContent: true)
        XCTAssertTrue(app.staticTexts["Ελληνικά Α1"].exists)
        XCTAssertTrue(app.scrollToElement(page.row("ky-ell-a2")))
        XCTAssertEqual(page.count("ky-ell-a2").label, "749 λέξεις")
        XCTAssertTrue(app.scrollToElement(page.row("user-fixture-greek")), "My lists")
        XCTAssertTrue(waitForText("Οι λίστες μου"), "the My lists section")
        XCTAssertEqual(page.count("user-fixture-greek").label, "5 λέξεις")

        page.openList("ky-ell-a2")
        XCTAssertTrue(app.navigationBars["Ελληνικά Α2"].waitForExistence(timeout: TestData.Timeouts.medium))
        XCTAssertEqual(page.learnButton.label, "Μάθετε αυτή τη λίστα")
        page.learnButton.tap()
        XCTAssertTrue(waitForLabel(of: page.learnButton, toBe: "Μαθαίνετε αυτή τη λίστα"))
        attachScreenshot("11-list")
        try assertNoEnglishLeak(on: "List", skippingCellContent: true)
        page.learnButton.tap()
        page.goBack()

        XCTAssertTrue(app.scrollToElement(page.row("user-fixture-greek")))
        page.openList("user-fixture-greek")
        XCTAssertTrue(waitForText("Α1") && waitForText("Α2"), "levels in Greek letters")
        XCTAssertFalse(app.staticTexts["A1"].exists, "not the Latin A1")
        page.goBack()
        page.goBack()

        let newWordsFrom = learnPage.tapChooseLists()
        XCTAssertTrue(app.navigationBars["Μάθηση από"].waitForExistence(timeout: TestData.Timeouts.medium))
        attachScreenshot("12-new-words-from")
        XCTAssertTrue(app.scrollToElement(newWordsFrom.noneChecked), "the footer, under the lists")
        XCTAssertEqual(newWordsFrom.noneChecked.label,
                       "Δεν έχει επιλεγεί λίστα. Οι νέες λέξεις έρχονται μόνο από όσες προσθέτετε με το «Μάθηση».")
        try assertNoEnglishLeak(on: "Learning from", skippingCellContent: true)
    }

    /// 0133, #172: grammar in a Greek UI: the row and the screen in Greek,
    /// the level written Α1, Greek headings and Practise, the topics in
    /// English (Greek via English explains in English) with no note.
    func testGrammarInGreek() throws {
        app.terminate()
        app.launchArguments += ["-learningLanguages", "ell"]
        app.launch()
        XCTAssertTrue(app.waitForDictionariesReady(), "Search screen after launch")
        openTab(.learn)
        let learnPage = LearnPage(app: app)
        XCTAssertTrue(learnPage.waitForHome(timeout: TestData.Timeouts.long), "Greek learned: the home")
        let page = GrammarPage(app: app)
        XCTAssertTrue(app.scrollToElement(page.learnRow), "the Grammar row")
        XCTAssertTrue(page.learnRow.label.contains("Θέματα"), page.learnRow.label)
        XCTAssertEqual(page.learnRowValue, "17 θέματα")
        XCTAssertTrue(page.openGrammar())
        XCTAssertTrue(app.navigationBars["Γραμματική"].waitForExistence(timeout: TestData.Timeouts.medium))
        let subtitle = page.element(AccessibilityIdentifiers.Grammar.subtitle)
        XCTAssertTrue(subtitle.waitForExistence(timeout: TestData.Timeouts.medium))
        XCTAssertTrue(subtitle.label.hasSuffix("Α1"), "Greek certificate letters; got '\(subtitle.label)'")
        XCTAssertFalse(page.levelHeader("A1").exists, "one level: no header")
        XCTAssertFalse(page.englishNote.exists)
        XCTAssertTrue(page.topicRow("ell-alphabet").label.hasPrefix("The alphabet"), "topics in English")
        let soon = page.element(AccessibilityIdentifiers.Grammar.comingSoon)
        XCTAssertTrue(app.scrollToElement(soon), "the Coming soon row")
        XCTAssertTrue(soon.label.contains("Α2"), "the next level in Greek letters; got '\(soon.label)'")
        attachScreenshot("17-grammar")

        XCTAssertTrue(page.openTopic("ell-aorist-regular"))
        XCTAssertEqual(page.title.label, "The aorist of regular verbs and the augment")
        XCTAssertEqual(page.level.label, "Α1")
        XCTAssertFalse(page.englishNote.exists, "Greek via English: no note")
        // The topic is not lazy: its headings exist below the fold too.
        for (heading, name) in [("Παραδείγματα", "Examples"), ("Προσοχή", "Watch out"), ("Λέξεις", "Words"),
                                ("Σχετικά θέματα", "Related topics")] {
            XCTAssertTrue(app.staticTexts[heading].firstMatch.exists, name)
        }
        XCTAssertEqual(page.practiseButton.label, "Εξάσκηση · Αόριστος")
        attachScreenshot("18-grammar-topic")
    }

    /// Issue #144: the inflection table of γράφω in Greek: its title, the
    /// "All forms" button and the VoiceOver label of each cell ("αόριστος,
    /// εγώ, έγραψα"), with no English left.
    func testInflectionLabelsInGreek() throws {
        typealias IDs = AccessibilityIdentifiers.Inflection
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: TestData.Timeouts.long))
        field.tap()
        dismissSiriPrivacyNoticeIfPresent()
        app.searchFields.firstMatch.typeText("γράφω")
        let row = app.collectionViews.firstMatch.cells
            .containing(.any, identifier: AccessibilityIdentifiers.Search.sourceBadge(source: TestData.Sources.freedictEllEng))
            .containing(NSPredicate(format: "label == %@", "γράφω"))
            .firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: TestData.Timeouts.long), "'γράφω' must list the FreeDict entry")
        dismissKeyboardIfPresent()
        row.tap()
        let page = InflectionTablePage(app: app)
        XCTAssertTrue(page.table.waitForExistence(timeout: TestData.Timeouts.long), "γράφω must show its table")
        XCTAssertTrue(page.table.staticTexts["Κλίση ρήματος"].exists, "the title reads 'Κλίση ρήματος'")
        XCTAssertTrue(page.table.staticTexts["Τύποι: Wiktionary, CC BY-SA 4.0"].exists, "the source line is Greek")
        XCTAssertEqual(page.cell(IDs.verbCell(slot: "aorist", person: "1sg")).label, "αόριστος, εγώ, έγραψα")
        XCTAssertEqual(page.cell(IDs.verbCell(slot: "future", person: "1sg")).label, "μέλλοντας, εγώ, θα γράψω")
        XCTAssertEqual(page.cell(IDs.verbCell(slot: "imperative_continuous", person: "2sg")).label,
                       "προστακτική, εξακολουθητική, εσύ, γράφε")
        XCTAssertTrue(page.table.staticTexts["Προστακτική"].exists, "the imperative block is titled 'Προστακτική'")
        XCTAssertEqual(page.allFormsButton.label, "Όλοι οι τύποι")
        XCTAssertTrue(page.reveal(page.cell(IDs.verbCell(slot: "present", person: "1sg"))))
        attachScreenshot("13-inflection-grafo")
        try assertNoEnglishLeak(on: "Inflection table", skippingIdentifierPrefixes: ["definition_content"])

        page.tapAllForms()
        let passive = page.cell(IDs.verbCell(voice: "passive", slot: "aorist", person: "1sg"))
        XCTAssertTrue(passive.waitForExistence(timeout: TestData.Timeouts.medium))
        XCTAssertEqual(passive.label, "παθητική φωνή, αόριστος, εγώ, γράφτηκα / γράφηκα")
        XCTAssertEqual(page.cell(IDs.verbCell(slot: "perfect", person: "1sg")).label, "παρακείμενος, εγώ, έχω γράψει")
        XCTAssertTrue(page.table.staticTexts["Παθητική φωνή"].exists, "the passive is headed 'Παθητική φωνή'")
        XCTAssertTrue(page.table.staticTexts["Υποτακτική"].exists)
        XCTAssertEqual(page.allFormsButton.label, "Κύριοι τύποι")
        XCTAssertTrue(page.reveal(passive))
        attachScreenshot("14-inflection-grafo-all-forms")
        try assertNoEnglishLeak(on: "Inflection table, all forms", skippingIdentifierPrefixes: ["definition_content"])
    }

    /// 0134, #178: γράφω's examples in Greek: the title "Παραδείγματα", the
    /// More button, and the English translation (a Greek UI shows the
    /// English one of a Greek sentence), with "Από το Tatoeba: Zeus και CH".
    func testExamplesInGreek() throws {
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: TestData.Timeouts.long))
        field.tap()
        dismissSiriPrivacyNoticeIfPresent()
        app.searchFields.firstMatch.typeText("γράφω")
        let row = app.collectionViews.firstMatch.cells
            .containing(.any, identifier: AccessibilityIdentifiers.Search.sourceBadge(source: TestData.Sources.freedictEllEng))
            .containing(NSPredicate(format: "label == %@", "γράφω"))
            .firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: TestData.Timeouts.long), "'γράφω' must list the FreeDict entry")
        dismissKeyboardIfPresent()
        row.tap()
        let page = DefinitionPage(app: app)
        XCTAssertTrue(page.waitForExamples(timeout: TestData.Timeouts.long), "γράφω has examples")
        XCTAssertEqual(page.examplesTitle.label, "Παραδείγματα")
        XCTAssertEqual(page.example(1).label, "Έγραψε ένα γράμμα. She wrote a letter. Από το Tatoeba: Zeus και CH")
        XCTAssertTrue(InflectionTablePage(app: app).reveal(page.examplesMoreButton))
        XCTAssertEqual(page.examplesMoreButton.label, "Περισσότερα παραδείγματα")
        attachScreenshot("15-examples-grafo")
        try assertNoEnglishLeak(on: "Examples", skippingIdentifierPrefixes: ["definition_content", "example_"])
    }

    /// Issue #145: the Search chips in Greek. "All" reads "Όλα τα λεξικά",
    /// the Greek pair comes first (the #88 default), and with every chip off
    /// a query shows the Greek hint.
    func testChipsAreLocalizedInGreek() throws {
        let search = SearchPage(app: app)
        XCTAssertTrue(search.waitForChips(), "the chips row must show on Search")
        XCTAssertEqual(search.allChip.label, "Όλα τα λεξικά")
        XCTAssertEqual(search.chipsRow.label, "Λεξικά", "the row is a container named 'Λεξικά'")
        XCTAssertEqual(search.chipOrder(of: TestData.Pairs.all).first, TestData.Pairs.greek,
                       "a fresh Greek install lists the Greek pair first")
        XCTAssertEqual(search.chip(TestData.Pairs.greek).label, "Ελληνικά – Αγγλικά")
        XCTAssertEqual(search.chip(TestData.Pairs.english).label, "Αγγλικά")

        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: TestData.Timeouts.long))
        field.tap()
        dismissSiriPrivacyNoticeIfPresent()
        app.searchFields.firstMatch.typeText("σκύλος")
        for pair in TestData.Pairs.all {
            search.tapChip(pair)
        }
        XCTAssertTrue(search.waitForNoDictionariesHint(), "every chip off: the hint shows")
        XCTAssertTrue(waitForText("Επιλέξτε λεξικό"), "hint title in Greek")
        XCTAssertTrue(waitForText("Ενεργοποιήστε τουλάχιστον ένα λεξικό παραπάνω."), "hint description in Greek")
        dismissKeyboardIfPresent()
        attachScreenshot("09-search-chips-all-off")
        try assertNoEnglishLeak(on: "Search, every chip off")
    }

    /// 0166, #164: the ring and Statistics in Greek: the title, Today's
    /// "22 από 20", the streak in days, the chart's and the tenses' VoiceOver
    /// summaries, the tense titles.
    func testStatisticsInGreek() throws {
        app.terminate()
        app.launchArguments += ["-learningFixture", "stats"]
        app.launch()
        XCTAssertTrue(app.waitForDictionariesReady(), "Search screen after launch")
        openTab(.learn)
        let learnPage = LearnPage(app: app)
        XCTAssertTrue(learnPage.waitForHome(timeout: TestData.Timeouts.long), "the Learn home")
        XCTAssertTrue(learnPage.goalRing.waitForExistence(timeout: TestData.Timeouts.medium))
        XCTAssertEqual(learnPage.goalRing.label, "Ημερήσιος στόχος: 22 από 20 ασκήσεις")
        XCTAssertTrue(app.scrollToElement(learnPage.statisticsRow), "the Statistics row, below the Lists")
        XCTAssertEqual(learnPage.statisticsRow.label, "Στατιστικά")
        let stats = learnPage.openStatistics()
        let ids = AccessibilityIdentifiers.Statistics.self
        XCTAssertTrue(app.navigationBars["Στατιστικά"].waitForExistence(timeout: TestData.Timeouts.medium))
        XCTAssertEqual(stats.label(ids.todayExercises), "22 από 20")
        XCTAssertEqual(stats.label(ids.streakCurrent), "9 ημέρες")
        XCTAssertEqual(stats.label(ids.streakBest), "12 ημέρες")
        attachScreenshot("15-statistics")
        XCTAssertTrue(stats.label(ids.chart30d).hasPrefix("Τελευταίες 30 ημέρες: 434 ασκήσεις σε 21 ημέρες."),
                      stats.chart.label)
        XCTAssertTrue(stats.reveal(ids.tenseChart))
        XCTAssertTrue(stats.tenseChart.label.hasPrefix("Κλίση ρημάτων, τελευταίες 30 ημέρες: ενεστώτας 75"),
                      stats.tenseChart.label)
        XCTAssertTrue(stats.reveal(ids.tense("aorist")))
        XCTAssertTrue(waitForText("Αόριστος"), "the tense titled 'Αόριστος'")
        attachScreenshot("16-statistics-conjugation")
    }

    /// 0132, #168: the drill in Greek. The row and "Tenses up to" write the
    /// levels in Greek letters (Α1), the tenses carry their Greek titles
    /// (Kirill's terms), the question's tense line starts with one, and the
    /// summary reads "Ανά χρόνο"; no English is left on the screens.
    func testConjugationDrillInGreek() throws {
        openTab(.learn)
        let learnPage = LearnPage(app: app)
        XCTAssertTrue(learnPage.waitForHome(timeout: TestData.Timeouts.long), "the Learn home")
        XCTAssertTrue(app.scrollToElement(learnPage.trainerConjugation), "the Conjugation row")
        XCTAssertEqual(learnPage.trainerConjugation.label, "Κλίση ρημάτων")
        XCTAssertEqual(learnPage.trainerConjugation.value as? String, "Α1", "the level in Greek letters")
        let drill = learnPage.openConjugation()
        XCTAssertTrue(app.navigationBars["Κλίση ρημάτων"].waitForExistence(timeout: TestData.Timeouts.medium))
        XCTAssertTrue(drill.lists.waitForExistence(timeout: TestData.Timeouts.long), "the verbs line")
        XCTAssertEqual(drill.lists.label, "Ρήματα από Ελληνικά Α1")
        XCTAssertEqual(drill.segmentLabels, ["Α1", "Α2", "Β1", "Β2"])
        XCTAssertTrue(drill.segment("Α1").isSelected)
        XCTAssertEqual(drill.tense("aorist").label, "Αόριστος")
        XCTAssertEqual(drill.tense("future").label, "Μέλλοντας: στιγμιαία μορφή")
        XCTAssertEqual(drill.tense("subjunctiveSimple").label, "Υποτακτική: στιγμιαία μορφή")
        XCTAssertEqual(drill.startButton.label, "Έναρξη")
        attachScreenshot("17-conjugation")
        try assertNoEnglishLeak(on: "Conjugation")

        drill.start()
        XCTAssertTrue(drill.waitForQuestion(), "a question")
        let titles = ["Ενεστώτας", "Αόριστος", "Μέλλοντας: στιγμιαία μορφή", "Προστακτική: στιγμιαία μορφή",
                      "Υποτακτική: στιγμιαία μορφή"]
        XCTAssertTrue(titles.contains(drill.promptTense.label), drill.promptTense.label)
        XCTAssertNotNil(drill.askedPerson, "the person's own line (#329): \(drill.promptPerson.label)")
        attachScreenshot("18-conjugation-question")
        // #329: ⓘ reads "Πληροφορίες: <form>"; its popover explains the form
        // in Greek and shows the Greek example with no translation line.
        XCTAssertEqual(drill.tenseInfoButton.label, "Πληροφορίες: " + drill.promptTense.label)
        drill.openTenseInfo()
        XCTAssertFalse(drill.tenseInfoText.label.isEmpty, "the explanation")
        XCTAssertTrue(drill.tenseInfoExample.exists, "the Greek example")
        XCTAssertFalse(drill.tenseInfoTranslation.exists, "no translation in a Greek UI")
        attachScreenshot("18b-conjugation-tense-info")
        try assertNoEnglishLeak(on: "Conjugation tense info")
        drill.closeTenseInfo()
        drill.answer(right: true)
        XCTAssertTrue(drill.tenseTable.waitForExistence(timeout: TestData.Timeouts.medium), "the whole tense")
        attachScreenshot("19-conjugation-tense")
        // QA (0133, #174): Rule in Greek, read with the tense; its sheet's
        // Done reads "Τέλος".
        let grammar = GrammarPage(app: app)
        XCTAssertTrue(grammar.ruleButton.waitForExistence(timeout: TestData.Timeouts.medium), "Rule")
        XCTAssertTrue(titles.contains { grammar.ruleButton.label == "Γραμματικός κανόνας: " + $0 },
                      grammar.ruleButton.label)
        grammar.ruleButton.tap()
        XCTAssertTrue(grammar.sheet.waitForExistence(timeout: TestData.Timeouts.medium), "the Rule sheet")
        XCTAssertEqual(grammar.sheetDone.label, "Τέλος")
        grammar.sheetDone.tap()
        XCTAssertTrue(grammar.sheet.waitForNonExistence(timeout: TestData.Timeouts.medium), "Done closes it")
        drill.run.tapContinue()
        XCTAssertTrue(drill.waitForQuestion(), "the second question")
        drill.answer(right: false)
        drill.run.tapContinue()
        XCTAssertTrue(drill.run.summary.waitForExistence(timeout: TestData.Timeouts.medium), "the summary")
        XCTAssertTrue(waitForText("Ανά χρόνο"), "the run by tense")
        attachScreenshot("20-conjugation-summary")
        try assertNoEnglishLeak(on: "Conjugation summary")
    }

    /// 0132, #364: the drill's example in a Greek UI: the sentence with its
    /// English translation and the byline as on Definition ("Από το Tatoeba: …").
    func testDrillExampleInGreek() throws {
        openTab(.learn)
        let learnPage = LearnPage(app: app)
        XCTAssertTrue(learnPage.waitForHome(timeout: TestData.Timeouts.long), "the Learn home")
        let drill = learnPage.openConjugation()
        drill.start()
        XCTAssertTrue(drill.waitForQuestion(), "a question")
        drill.answer(right: true)
        XCTAssertTrue(drill.example.waitForExistence(timeout: TestData.Timeouts.medium), "the example")
        let label = drill.example.label
        XCTAssertTrue(label.hasPrefix("Κάνε "), label)
        XCTAssertTrue(label.contains("Από το Tatoeba: "), label)
        attachScreenshot("drill-example")
    }

    /// 0131, #181: a typed Production question in Greek. The field names the
    /// language in lower case, as running Greek text does ("στα ελληνικά",
    /// not "στα Ελληνικά"); Check and Don't know read Έλεγχος and Δεν ξέρω,
    /// and Don't know shows "Σωστή απάντηση: …".
    func testTypedAnswerInGreek() throws {
        openTab(.learn)
        let learnPage = LearnPage(app: app)
        XCTAssertTrue(learnPage.waitForHome(timeout: TestData.Timeouts.long), "the Learn home")
        XCTAssertEqual(learnPage.trainerProduction.label, "Παραγωγή")
        let run = learnPage.openTrainer(production: true)
        XCTAssertTrue(run.waitForQuestionOrSummary(), "a question")
        XCTAssertTrue(run.isTyped, "typed answers: a text field")
        XCTAssertEqual(run.answerField.placeholderValue, "Γράψτε τη λέξη στα ελληνικά")
        XCTAssertEqual(run.checkButton.label, "Έλεγχος")
        XCTAssertEqual(run.dontKnowButton.label, "Δεν ξέρω")
        attachScreenshot("21-typed-answer")
        run.dontKnowButton.tap()
        XCTAssertEqual(run.waitForFeedback(), "wrong", "Don't know counts as wrong")
        XCTAssertTrue(run.feedbackText.hasPrefix("Σωστή απάντηση: "), run.feedbackText)
        try assertNoEnglishLeak(on: "Typed answer")
    }

    // MARK: - Launch

    /// The one launch wait. While the loading screen shows (a few ms) it must
    /// be Greek; captured once if seen. Then waits for the Search screen,
    /// before any search or count.
    private func waitForColdSeed() {
        let tabBar = app.tabButton(.search)
        let greekLoading = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Φόρτωση λεξικού…")).firstMatch
        let englishLoading = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Loading dictionary...")).firstMatch
        let deadline = Date().addingTimeInterval(TabBarPage.coldSeedTimeout)
        var capturedLoading = false
        while !tabBar.exists && Date() < deadline {
            XCTAssertFalse(englishLoading.exists, "the cold-seed screen must not read 'Loading dictionary...'")
            if !capturedLoading && greekLoading.exists {
                capturedLoading = true
                attachScreenshot("00-loading")
            }
            Thread.sleep(forTimeInterval: 0.5)
        }
        XCTAssertTrue(tabBar.waitForExistence(timeout: 1), "tab bar after the cold seed")
        XCTAssertTrue(app.waitForDictionariesReady(),
                      "Search screen after launch")
    }

    // MARK: - Navigation

    private func tabButton(_ tab: Tab) -> XCUIElement {
        app.tabButton(tab)
    }

    private func tabButtonLabeled(_ label: String) -> XCUIElement {
        app.tabButton(labeled: label)
    }

    /// Taps a tab after checking its Greek label, then waits for its Greek
    /// root title. Coordinate tap (iOS 26 `scrollToVisible` failure, and the
    /// iPadOS 26 tab strip); on an iPad tab bar an element tap once the
    /// keyboard is gone (#76).
    private func openTab(_ tab: Tab, file: StaticString = #filePath, line: UInt = #line) {
        let button = tabButton(tab)
        XCTAssertTrue(button.waitForExistence(timeout: TestData.Timeouts.long), "tab \(tab.rawValue)", file: file, line: line)
        XCTAssertEqual(button.label, tab.greekLabel, "tab \(tab.rawValue) label", file: file, line: line)
        dismissKeyboardIfPresent()
        if UIDevice.current.userInterfaceIdiom == .pad && !app.usesFloatingTabStrip && button.isHittable {
            button.tap()
        } else {
            button.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }
        XCTAssertTrue(app.navigationBars[tab.greekTitle].waitForExistence(timeout: TestData.Timeouts.long),
                      "tab \(tab.rawValue) root must be titled '\(tab.greekTitle)'", file: file, line: line)
    }

    /// Settings → language row → picker.
    private func openLanguagePicker(expectingTitle title: String = GreekTab.settings) {
        let settings = app.tabButton(.settings)
        XCTAssertTrue(settings.waitForExistence(timeout: TestData.Timeouts.long))
        settings.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: TestData.Timeouts.long), "Settings '\(title)'")
        let link = app.descendants(matching: .any)["ui_language_link"]
        XCTAssertTrue(app.scrollToElement(link), "language row must be reachable")
        link.tap()
        XCTAssertTrue(languageOption("el").waitForExistence(timeout: TestData.Timeouts.medium), "picker must open")
    }

    private func languageOption(_ code: String) -> XCUIElement {
        app.descendants(matching: .any)["ui_language_option_\(code)"].firstMatch
    }

    /// Hides the software keyboard (it covers the tab bar). Key labels follow
    /// the process language, so try Greek and English, then a list drag.
    private func dismissKeyboardIfPresent() {
        let keyboard = app.keyboards.firstMatch
        guard keyboard.exists else { return }
        for label in ["Αναζήτηση", "αναζήτηση", "Search", "search", "Απόκρυψη πληκτρολογίου", "Hide keyboard"] {
            let key = keyboard.buttons[label].firstMatch
            if key.exists {
                key.tap()
                if keyboard.waitForNonExistence(timeout: TestData.Timeouts.short) { return }
            }
        }
        app.collectionViews.firstMatch.swipeDown()
        _ = keyboard.waitForNonExistence(timeout: TestData.Timeouts.short)
    }

    /// iOS 26 first-run "Siri, Dictation & Privacy" sheet over `.searchable`;
    /// its title is system-localized, so match the "Siri" prefix.
    private func dismissSiriPrivacyNoticeIfPresent() {
        let sheet = app.navigationBars.matching(
            NSPredicate(format: "identifier BEGINSWITH 'Siri' OR label BEGINSWITH 'Siri'")).firstMatch
        if sheet.waitForExistence(timeout: 1.0), sheet.buttons.firstMatch.exists {
            sheet.buttons.firstMatch.tap()
        }
    }

    // MARK: - Text checks

    /// Case-, accent- and final-sigma-insensitive form: iOS uppercases section
    /// headers and Greek uppercase drops the tonos ("ΓΛΩΣΣΑ ΔΙΕΠΑΦΗΣ").
    private static func fold(_ s: String) -> String {
        s.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "el"))
            .replacingOccurrences(of: "ς", with: "σ")
    }

    private struct SeenElement {
        let type: XCUIElement.ElementType
        let label: String
        let value: String
        let identifier: String
    }

    /// One AX snapshot of the app's elements (keyboard excluded), by default
    /// only those on screen. Subtrees whose identifier starts with a skipped
    /// prefix are dropped, as is cell content when asked.
    private func onScreenElements(onScreenOnly: Bool = true, skippingCellContent: Bool = false,
                                  skippingIdentifierPrefixes: [String] = []) throws -> [SeenElement] {
        let root = try app.snapshot()
        let screen = root.frame
        var seen: [SeenElement] = []
        func walk(_ node: XCUIElementSnapshot, inCell: Bool) {
            if node.elementType == .keyboard { return }
            if skippingIdentifierPrefixes.contains(where: { node.identifier.hasPrefix($0) }) { return }
            let isCell = node.elementType == .cell
            let visible = node.frame.width > 1 && node.frame.height > 1 && screen.intersects(node.frame)
            if visible || !onScreenOnly, !(skippingCellContent && (inCell || isCell)) {
                seen.append(SeenElement(type: node.elementType, label: node.label,
                                        value: (node.value as? String) ?? "", identifier: node.identifier))
            }
            for child in node.children { walk(child, inCell: inCell || isCell) }
        }
        walk(root, inCell: false)
        return seen
    }

    /// Polls the screen for an element whose folded label (or value) equals
    /// the folded `text`.
    private func waitForText(_ text: String, matchingValues: Bool = false, onScreenOnly: Bool = true,
                             timeout: TimeInterval = TestData.Timeouts.medium) -> Bool {
        let needle = Self.fold(text)
        let deadline = Date().addingTimeInterval(timeout)
        repeat {
            let elements = (try? onScreenElements(onScreenOnly: onScreenOnly)) ?? []
            if elements.contains(where: { Self.fold($0.label) == needle || (matchingValues && Self.fold($0.value) == needle) }) {
                return true
            }
            Thread.sleep(forTimeInterval: 0.25)
        } while Date() < deadline
        return false
    }

    /// Finds `text` anywhere in the Settings form's AX tree, swiping down the
    /// form and then back up to materialise lazy rows (geometry only, never
    /// `isHittable`).
    private func scrollAndFind(_ text: String) -> Bool {
        if waitForText(text, onScreenOnly: false, timeout: 1) { return true }
        let form = app.collectionViews.firstMatch
        for _ in 0..<6 {
            form.swipeUp()
            if waitForText(text, onScreenOnly: false, timeout: 1) { return true }
        }
        for _ in 0..<8 {
            form.swipeDown()
            if waitForText(text, onScreenOnly: false, timeout: 1) { return true }
        }
        return false
    }

    private func waitForLabel(of element: XCUIElement, toBe label: String,
                              timeout: TimeInterval = TestData.Timeouts.medium) -> Bool {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", label), object: element)
        return XCTWaiter.wait(for: [expectation], timeout: timeout) == .completed
    }

    /// Captions of the Dictionary order rows, keyed by pair: the cell that
    /// carries `dictionary_order_row_<pair>` and its other static text.
    private func orderRowCaptions() throws -> [String: String] {
        let root = try app.snapshot()
        var captions: [String: String] = [:]
        func texts(_ node: XCUIElementSnapshot) -> [XCUIElementSnapshot] {
            (node.elementType == .staticText ? [node] : []) + node.children.flatMap(texts)
        }
        func walk(_ node: XCUIElementSnapshot) {
            if node.elementType == .cell {
                let cellTexts = texts(node)
                let prefix = "dictionary_order_row_"
                if let title = cellTexts.first(where: { $0.identifier.hasPrefix(prefix) }) {
                    let pair = String(title.identifier.dropFirst(prefix.count))
                    captions[pair] = cellTexts.first { !$0.identifier.hasPrefix(prefix) && !$0.label.isEmpty }?.label
                }
                return
            }
            node.children.forEach(walk)
        }
        walk(root)
        return captions
    }

    /// AC2 sweep: no on-screen label equals an English UI value (or starts
    /// with "Details for "), and none renders a raw catalog key.
    private func assertNoEnglishLeak(on screen: String, skippingCellContent: Bool = false,
                                     skippingIdentifierPrefixes: [String] = [],
                                     file: StaticString = #filePath, line: UInt = #line) throws {
        let elements = try onScreenElements(skippingCellContent: skippingCellContent,
                                            skippingIdentifierPrefixes: skippingIdentifierPrefixes)
        XCTAssertFalse(elements.isEmpty, "\(screen): nothing on screen to sweep", file: file, line: line)
        let swept: [XCUIElement.ElementType] = [.staticText, .button, .navigationBar, .cell]
        for element in elements where !element.label.isEmpty && swept.contains(element.type) {
            let label = element.label.trimmingCharacters(in: .whitespacesAndNewlines)
            XCTAssertFalse(Self.englishDenylist.contains(label.lowercased()),
                           "\(screen): English UI text '\(label)' (\(element.identifier))", file: file, line: line)
            XCTAssertFalse(label.hasPrefix("Details for "), "\(screen): English (i) label '\(label)'", file: file, line: line)
            let range = NSRange(label.startIndex..., in: label)
            XCTAssertNil(Self.rawKeyPattern?.firstMatch(in: label, range: range),
                         "\(screen): raw catalog key '\(label)' (\(element.identifier))", file: file, line: line)
        }
    }

    // MARK: - Screenshots

    /// Lets transitions settle, then attaches a full-screen capture.
    private func attachScreenshot(_ name: String) {
        Thread.sleep(forTimeInterval: 0.8)
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = "el-\(name)"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}

private extension TabBarPage.Tab {
    var greekLabel: String {
        typealias Labels = GreekLocalizationTests.GreekTab
        return [Labels.search, Labels.learn, Labels.history, Labels.settings][rawValue]
    }

    /// Navigation title of the tab's root screen.
    var greekTitle: String {
        ["Λεξικό", "Μάθηση", "Ιστορικό", "Ρυθμίσεις"][rawValue]
    }
}
