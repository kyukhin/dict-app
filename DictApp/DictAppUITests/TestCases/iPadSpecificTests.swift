import XCTest

/// iPad-only UI tests.
///
/// Scope is intentionally narrow: the app has no iPad-specific layout
/// (no `NavigationSplitView`, no sidebar, no two-column adaptive layout),
/// so its `TabView`-based UI behaves identically on both idioms — except
/// that on iPadOS 18+ SwiftUI renders the tab bar as a *top pill* instead
/// of a bottom `UITabBar`. That alone means the standard `TabBarPage`
/// (which looks under `app.tabBars`) does not work on iPad; this file
/// does its tab lookups directly through accessibility identifiers, which
/// SwiftUI exposes on the TabView children regardless of the rendered
/// chrome.
///
/// This file keeps only the cases that have value beyond re-running an
/// iPhone suite on a different device:
///
///   1) Launch regression for Issue #4 (`TARGETED_DEVICE_FAMILY = 1` once
///      produced a blank "Designed for iPhone" letterbox screen on iPad).
///   2) Orientation handling — the one piece of iPad-only behavior the
///      otherwise-shared UI must survive.
///   3) The Search dictionary chips (#145) in both orientations and under
///      the iPadOS 26 search drawer.
///   4) The Learn tab (0131, #158) in the tab bar or the iPadOS 26 strip,
///      in both orientations.
///   5) A trainer run (0131, #159): full screen, its content at most
///      600 pt wide and centred, in both orientations.
///   6) The word lists (0130, #154) in both orientations.
///   7) The conjugation drill (0132, #168): its question and its tense
///      table in a centred column of at most 600 pt, in both orientations;
///      Rule and Continue a centred row (0133, #174).
///
/// All tests skip cleanly on non-iPad destinations.
final class iPadSpecificTests: XCTestCase {

    var app: XCUIApplication!

    /// Tab labels as rendered in the SwiftUI `TabView`. The accessibility
    /// *identifier* set on the TabView children in ContentView attaches to
    /// the content view, not to the tab control rendered by the OS — on the
    /// iPad pill in iOS 26 the only stable handle is the displayed label.
    private let allTabLabels = ["Search", "Learn", "History", "Settings"]

    override func setUpWithError() throws {
        continueAfterFailure = false
        // Skip *before* doing setup work — saves the launch cost on iPhone
        // destinations where every test would XCTSkip anyway.
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad,
                          "iPad-only tests; current destination is not iPad")

        app = LibreDictApp()
        app.launchArguments.append("-disableReviewPrompt")
        // Issue #237: no first-launch sheet.
        app.launchArguments += [UITestHelpers.skipWelcome]
        app.launchArguments.append("-resetData")
        if name.contains("testExerciseOnIPad") {
            // The Greek meanings are in the Greek pack (#237).
            app.launchArguments += ["-learningAnswerHints", "-learningSeed", "159", "-learningFixture", "due"]
                + UITestHelpers.packArguments("ell")
            app.launchEnvironment["OS_ACTIVITY_MODE"] = "disable"
        }
        // 0408, #432: the Sentences trainer on the due words.
        if name.contains("testSentencesOnIPad") {
            app.launchArguments += ["-learningAnswerHints", "-learningSeed", "159", "-learningFixture", "sentences",
                                    "-learning_answer_mode", "choice"] + UITestHelpers.packArguments("ell")
            app.launchEnvironment["OS_ACTIVITY_MODE"] = "disable"
        }
        // 0408, #443: Dictation on the due words.
        if name.contains("testDictationOnIPad") {
            app.launchArguments += ["-learningAnswerHints", "-learningSeed", "159", "-learningFixture", "sentences",
                                    "-learning_answer_mode", "lenient"] + UITestHelpers.packArguments("ell")
            app.launchEnvironment["OS_ACTIVITY_MODE"] = "disable"
        }
        // 0130, #154: Greek learned, its lists in the Greek pack.
        if name.contains("testWordListsOnIPad") {
            app.launchArguments += ["-learningLanguages", "ell"] + UITestHelpers.packArguments("ell")
            app.launchEnvironment["OS_ACTIVITY_MODE"] = "disable"
        }
        // 0132, #168: a three-question drill on Greek A1's verbs.
        if name.contains("testConjugationDrillOnIPad") {
            app.launchArguments += ["-learningLanguages", "ell", "-learningLists", "ky-ell-a1", "-drillLength", "3",
                                    "-learningAnswerHints", "-learningSeed", "168", "-learning_answer_mode", "choice",
                                    "-drillPlan", "κάνω|imperativeSimple.active|2sg;κάνω|imperativeSimple.active|2sg;κάνω|imperativeSimple.active|2sg"] + UITestHelpers.packArguments("ell")
            app.launchEnvironment["OS_ACTIVITY_MODE"] = "disable"
        }
        // 0166, #164: the stats fixture, Greek in the Greek pack.
        if name.contains("testStatisticsOnIPad") {
            app.launchArguments += ["-learningFixture", "stats"] + UITestHelpers.packArguments("ell")
            app.launchEnvironment["OS_ACTIVITY_MODE"] = "disable"
        }

        // iOS 26 surfaces an "Enable Dictation?" springboard alert the first
        // time `.searchable()` is activated. XCUI's default handler taps the
        // wrong button and the resulting privacy sheet covers the tab area,
        // breaking every subsequent step. Install our own dismissal handler.
        addUIInterruptionMonitor(withDescription: "Enable Dictation alert") { alert in
            for label in ["Not Now", "Cancel", "Don't Enable", "Don't Allow", "Enable Dictation"] {
                let button = alert.buttons[label]
                if button.exists {
                    button.tap()
                    return true
                }
            }
            return false
        }

        // 0133, #172: Greek learned, its grammar in the Greek pack.
        if name.contains("testGrammarTopicOnIPad") {
            app.launchArguments += ["-learningLanguages", "ell"] + UITestHelpers.packArguments("ell")
            app.launchEnvironment["OS_ACTIVITY_MODE"] = "disable"
        }
        app.launch()
    }

    override func tearDownWithError() throws {
        // Restore portrait so a rotated test doesn't leak orientation into
        // whichever test the runner picks next.
        XCUIDevice.shared.orientation = .portrait
        app = nil
    }

    // MARK: - Helpers

    /// Locates a tab control by its visible label. On iPad iOS 26 SwiftUI
    /// renders the TabView as a top pill rather than a `UITabBar`, so
    /// `app.tabBars` is empty — but the labels are exposed as buttons in
    /// the app element tree.
    ///
    /// `.firstMatch` because some labels (notably "Search") collide with
    /// other affordances in the toolbar — the tab is rendered first in the
    /// hierarchy so the first match is the right one.
    private func tab(_ label: String) -> XCUIElement {
        app.buttons[label].firstMatch
    }

    /// Taps a tab via coordinate, the same technique TabBarPage uses on
    /// iPhone (XCUI's `.tap()` invokes `scrollToVisible` which can fail on
    /// iOS 26 SwiftUI layouts).
    private func tapTab(_ label: String) {
        let element = tab(label)
        XCTAssertTrue(element.waitForExistence(timeout: TestData.Timeouts.medium),
                      "Tab '\(label)' must exist before being tapped")
        element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }

    /// True iff every tab label is exposed as a button somewhere in the
    /// app's element tree.
    private func allTabsPresent() -> Bool {
        allTabLabels.allSatisfy { tab($0).exists }
    }

    // MARK: - Tests

    /// Regression for Issue #4: the app once shipped with
    /// `TARGETED_DEVICE_FAMILY = 1` (iPhone only) which caused UIKit to
    /// launch the app in "Designed for iPhone" letterbox mode on iPad and
    /// never attach a window for the iPad idiom — the user saw a blank
    /// white screen. This test fails loudly if that regresses: a native
    /// iPad launch must surface all four tab controls, and tapping Search
    /// must reveal a usable search field.
    func testAppLaunchesOnIPad() throws {
        // A cold launch on a busy host can take 20 s (#446, #469).
        XCTAssertTrue(app.waitForDictionariesReady(), "Search screen after launch")
        XCTAssertTrue(
            tab("Search")
                .waitForExistence(timeout: TestData.Timeouts.medium),
            "Search tab must be reachable on iPad launch (regression guard for Issue #4)"
        )
        XCTAssertTrue(allTabsPresent(),
                      "All four tab controls must exist on iPad")

        tapTab("Search")
        // Assert the Search tab's NavigationStack title ("Dictionary")
        // appears, which is the unambiguous "Search view is rendered"
        // signal on every iPad layout.
        XCTAssertTrue(
            app.staticTexts["Dictionary"].waitForExistence(timeout: TestData.Timeouts.medium),
            "SearchView's 'Dictionary' title must render on the Search tab on iPad"
        )
    }

    /// The TabView layout must survive orientation changes — every tab
    /// control stays reachable and the Search tab still pushes its content
    /// view after each rotation. This is the one piece of iPad-only
    /// behavior the otherwise-shared SwiftUI views must handle.
    ///
    /// We cycle portrait → landscapeLeft → portrait → landscapeRight and
    /// assert at each step that all four tabs are present and tapping
    /// Search produces SearchView's "Dictionary" navigation title.
    func testIPadStaysUsableAcrossOrientationChanges() throws {
        let device = XCUIDevice.shared

        device.orientation = .portrait
        XCTAssertTrue(app.waitForDictionariesReady(), "Search screen after launch")
        XCTAssertTrue(
            tab("Search")
                .waitForExistence(timeout: TestData.Timeouts.medium),
            "Tabs must render in portrait before we start rotating"
        )

        for orientation in [UIDeviceOrientation.landscapeLeft, .portrait, .landscapeRight] {
            device.orientation = orientation
            // Give SwiftUI a beat to settle the new layout before probing.
            _ = tab("Search")
                .waitForExistence(timeout: TestData.Timeouts.medium)

            XCTAssertTrue(
                allTabsPresent(),
                "All four tabs must remain reachable after rotating to \(orientation.rawValue)"
            )

            tapTab("Search")
            XCTAssertTrue(
                app.staticTexts["Dictionary"].waitForExistence(timeout: TestData.Timeouts.medium),
                "SearchView title must render after rotating to \(orientation.rawValue)"
            )
        }
    }

    /// Issue #145: with a query the chips row sits above the first result in
    /// both orientations, and on iPadOS 26 the tab strip still shows (#120).
    /// Since #307 the row is the list's first row.
    func testChipsOnIPad() throws {
        XCTAssertTrue(app.waitForDictionariesReady(), "Search screen after launch")
        let search = SearchPage(app: app)
        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(search.waitForChips(), "the chips row must show on Search")
        search.searchFor("apple")

        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft] {
            XCUIDevice.shared.orientation = orientation
            XCTAssertTrue(search.waitForResults(timeout: TestData.Timeouts.long),
                          "results for 'apple' in \(orientation.rawValue)")
            let firstResult = app.descendants(matching: .any)
                .matching(NSPredicate(format: "identifier BEGINSWITH %@", "source_badge_")).firstMatch
            XCTAssertTrue(firstResult.waitForExistence(timeout: TestData.Timeouts.medium))
            let row = search.chipsRow
            XCTAssertTrue(row.exists, "the row stays while the field holds a query")
            XCTAssertLessThanOrEqual(row.frame.maxY, firstResult.frame.minY + 1,
                                     "the row is above the first result in \(orientation.rawValue)")
            // #307: the row is the list's first row, as wide as the results.
            XCTAssertEqual(search.chipsScrollView.frame.width, search.resultCells.element(boundBy: 0).frame.width,
                           accuracy: 1, "the row is as wide as the results in \(orientation.rawValue)")
            let field = app.searchFields.firstMatch
            XCTAssertTrue(field.exists, "the search field shows with a query")
            XCTAssertGreaterThanOrEqual(row.frame.minY, field.frame.maxY - 1,
                                        "the row is under the search field in \(orientation.rawValue)")
            if app.usesFloatingTabStrip {
                let tab = app.tabButton(.search)
                XCTAssertTrue(tab.exists, "the iPadOS 26 tab strip still shows with a query")
                XCTAssertLessThan(tab.frame.maxY, row.frame.minY + 1, "the tab strip is above the row")
            }
        }
    }

    /// 0131, #158: Learn is the second tab, also in the iPadOS 26 strip
    /// (by its `graduationcap` symbol), and shows the language picker after
    /// `-resetData` in both orientations.
    func testLearnTabOnIPad() throws {
        // Once, on the Search screen: the init waits for it, so a page built
        // later on the Learn tab would time out.
        let tabBarPage = TabBarPage(app: app)
        let learnButton = app.tabButton(.learn)
        XCTAssertTrue(learnButton.waitForExistence(timeout: TestData.Timeouts.medium), "the Learn tab")
        XCTAssertEqual(learnButton.label, "Learn")
        if app.usesFloatingTabStrip {
            XCTAssertLessThan(app.tabButton(.search).frame.midX, learnButton.frame.midX, "Learn follows Search")
            XCTAssertLessThan(learnButton.frame.midX, app.tabButton(.history).frame.midX, "History follows Learn")
        }
        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft] {
            XCUIDevice.shared.orientation = orientation
            // From Search each time, so the switch to Learn happens in this orientation.
            tabBarPage.tap(.search)
            let learnPage = tabBarPage.tapLearnTab()
            XCTAssertTrue(learnPage.waitForPicker(), "the language picker in \(orientation.rawValue)")
            XCTAssertTrue(learnPage.pickerRow("ell", via: "eng").exists, "Greek via English is offered")
        }
    }

    /// 0131, #159: a trainer covers the screen; its question, options and
    /// feedback bar keep to a centred column at most 600 pt wide, in
    /// portrait and in landscape, and the run goes on after a rotation.
    func testExerciseOnIPad() throws {
        let tabBarPage = TabBarPage(app: app)
        let learnPage = tabBarPage.tapLearnTab()
        XCTAssertTrue(learnPage.waitForHome(timeout: TestData.Timeouts.long), "the Learn home")
        let run = learnPage.openTrainer()
        var answered = 0
        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft] {
            XCUIDevice.shared.orientation = orientation
            XCTAssertTrue(run.waitForQuestionOrSummary(), "a question in \(orientation.rawValue)")
            XCTAssertTrue(run.prompt.exists, "still a question after \(answered) answers")
            // The rotation animates: frames read at once can be mid-turn.
            // Wait until the window has turned and the first option is centred.
            let app = self.app!
            let settled = NSPredicate { _, _ in
                let window = app.windows.firstMatch.frame, option = run.option(0).frame
                return (window.width > window.height) == orientation.isLandscape && abs(option.midX - window.midX) <= 2
            }
            _ = XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: settled, object: nil)],
                               timeout: TestData.Timeouts.medium)
            let window = app.windows.firstMatch.frame
            XCTAssertEqual(run.view.frame.width, window.width, accuracy: 1, "the run covers the screen")
            let options = run.options
            XCTAssertEqual(options.count, 4, "four options in \(orientation.rawValue)")
            for option in options {
                XCTAssertLessThanOrEqual(option.frame.width, 600, "\(option.identifier) in \(orientation.rawValue)")
                XCTAssertEqual(option.frame.midX, window.midX, accuracy: 2, "\(option.identifier) is centred")
            }
            XCTAssertLessThan(options[0].frame.maxY, options[1].frame.minY + 1, "options stacked, not cut")

            run.choose(right: true)
            XCTAssertEqual(run.waitForFeedback(), "right")
            // The bar's buttons: Continue, with Example beside it when the
            // word has examples (0134, #178).
            var buttons = run.continueButton.frame
            if run.exampleButton.exists { buttons = buttons.union(run.exampleButton.frame) }
            XCTAssertLessThanOrEqual(buttons.width, 600, "the feedback bar's buttons in the column")
            XCTAssertEqual(buttons.midX, window.midX, accuracy: 2)
            run.tapContinue()
            answered += 1
        }
    }

    /// 0408, #432: a Sentences question keeps to the centred column of at
    /// most 600 pt in both orientations: the sentence, its hint and the options.
    func testSentencesOnIPad() throws {
        let tabBarPage = TabBarPage(app: app)
        let learnPage = tabBarPage.tapLearnTab()
        XCTAssertTrue(learnPage.waitForHome(timeout: TestData.Timeouts.long), "the Learn home")
        let run = learnPage.openSentences()
        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft] {
            XCUIDevice.shared.orientation = orientation
            XCTAssertTrue(run.waitForGapQuestionOrSummary(), "a question in \(orientation.rawValue)")
            XCTAssertTrue(run.gapSentence.waitForExistence(timeout: TestData.Timeouts.medium), "the sentence")
            let app = self.app!
            let settled = NSPredicate { _, _ in
                let window = app.windows.firstMatch.frame
                return (window.width > window.height) == orientation.isLandscape
                    && abs(run.option(0).frame.midX - window.midX) <= 2
            }
            let result = XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: settled, object: nil)],
                                        timeout: TestData.Timeouts.medium)
            // A rotation that times out would measure the other layout. The
            // simulator can ignore XCUIDevice's rotation (see `testGrammarTopicOnIPad`):
            // then landscape is skipped, never measured as portrait.
            let screen = XCUIScreen.main.screenshot().image.size
            if result != .completed && orientation.isLandscape && screen.width < screen.height {
                throw XCTSkip("The simulator did not turn to landscape (screen \(screen)); portrait was checked")
            }
            XCTAssertEqual(result, .completed, "the window turned to \(orientation.rawValue): window \(app.windows.firstMatch.frame)")
            let window = app.windows.firstMatch.frame
            XCTAssertLessThanOrEqual(run.gapSentence.frame.width, 600, "the sentence in \(orientation.rawValue)")
            // The lines start at the column's edge: they sit inside the centred column.
            let column = CGRect(x: window.midX - 300, y: window.minY, width: 600, height: window.height).insetBy(dx: -2, dy: 0)
            XCTAssertTrue(column.contains(run.gapSentence.frame),
                          "the sentence is in the centred column")
            XCTAssertTrue(run.gapHint.exists, "its translation")
            XCTAssertLessThanOrEqual(run.gapHint.frame.width, 600)
            XCTAssertGreaterThanOrEqual(run.gapHint.frame.minX, column.minX, "the translation is in the column")
            XCTAssertLessThanOrEqual(run.gapHint.frame.maxX, column.maxX, "the translation is in the column")
            for option in run.options {
                XCTAssertLessThanOrEqual(option.frame.width, 600, "\(option.identifier) in \(orientation.rawValue)")
                XCTAssertEqual(option.frame.midX, window.midX, accuracy: 2, "\(option.identifier) is centred")
            }
            XCTAssertGreaterThanOrEqual(run.options.count, 2, "options")
            run.choose(right: true)
            XCTAssertEqual(run.waitForFeedback(), "right")
            XCTAssertTrue(run.example(1).waitForExistence(timeout: TestData.Timeouts.medium), "the full sentence")
            XCTAssertLessThanOrEqual(run.example(1).frame.width, 600, "the full sentence in the column")
            run.tapContinue()
        }
    }

    /// 0408, #443: Dictation keeps to the centred column of at most 600 pt in
    /// both orientations: Replay, the field, and after the answer the sentence.
    func testDictationOnIPad() throws {
        let learnPage = TabBarPage(app: app).tapLearnTab()
        XCTAssertTrue(learnPage.waitForHome(timeout: TestData.Timeouts.long), "the Learn home")
        let run = learnPage.openDictation()
        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft] {
            XCUIDevice.shared.orientation = orientation
            XCTAssertTrue(run.answerField.waitForExistence(timeout: TestData.Timeouts.long), "the field")
            let app = self.app!
            let settled = NSPredicate { _, _ in
                let window = app.windows.firstMatch.frame
                return (window.width > window.height) == orientation.isLandscape
                    && abs(run.answerField.frame.midX - window.midX) <= 2
            }
            let result = XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: settled, object: nil)],
                                        timeout: TestData.Timeouts.medium)
            // As in `testSentencesOnIPad`: a simulator that ignores the rotation skips landscape.
            let screen = XCUIScreen.main.screenshot().image.size
            if result != .completed && orientation.isLandscape && screen.width < screen.height {
                throw XCTSkip("The simulator did not turn to landscape (screen \(screen)); portrait was checked")
            }
            XCTAssertEqual(result, .completed, "the window turned to \(orientation.rawValue): window \(app.windows.firstMatch.frame)")
            let window = app.windows.firstMatch.frame
            let column = CGRect(x: window.midX - 300, y: window.minY, width: 600, height: window.height).insetBy(dx: -2, dy: 0)
            XCTAssertLessThanOrEqual(run.answerField.frame.width, 600, "the field in \(orientation.rawValue)")
            XCTAssertTrue(column.contains(run.answerField.frame), "the field is in the centred column")
            XCTAssertTrue(column.contains(run.dictationReplay.frame), "Replay is in the centred column")
            run.typeExpected()
            XCTAssertEqual(run.waitForFeedback(), "right")
            XCTAssertTrue(run.dictationResult.waitForExistence(timeout: TestData.Timeouts.medium), "the sentence")
            XCTAssertTrue(column.contains(run.dictationResult.frame), "the sentence is in the centred column")
            run.tapContinue()
        }
    }

    /// 0130, #154: the Lists screen, a list's screen and New words from in
    /// both orientations; a word opens its Definition.
    func testWordListsOnIPad() throws {
        let tabBarPage = TabBarPage(app: app)
        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft] {
            XCUIDevice.shared.orientation = orientation
            tabBarPage.tap(.search)
            let learnPage = tabBarPage.tapLearnTab()
            XCTAssertTrue(learnPage.waitForHome(timeout: TestData.Timeouts.long), "the Learn home in \(orientation.rawValue)")
            let page = learnPage.tapAllLists()
            XCTAssertTrue(page.row("ky-ell-a1").waitForExistence(timeout: TestData.Timeouts.medium))
            XCTAssertEqual(page.count("ky-ell-a1").label, "1,507 words")
            page.openList("ky-ell-a1")
            XCTAssertTrue(page.learnButton.exists, "Learn this list in \(orientation.rawValue)")
            page.tapWord("αγάπη")
            XCTAssertTrue(DefinitionPage(app: app).waitForDefinitionToLoad(), "αγάπη's Definition")
            learnPage.popToRoot()
            let newWordsFrom = learnPage.tapChooseLists()
            XCTAssertTrue(newWordsFrom.newWordsFromRow("ky-ell-a1").exists)
            learnPage.popToRoot()
        }
    }

    /// 0166, #164: Statistics keeps to one centred column at most 700 pt
    /// wide, in portrait and in landscape; the 30-day chart and the
    /// calendar fit it.
    func testStatisticsOnIPad() throws {
        let tabBarPage = TabBarPage(app: app)
        let learnPage = tabBarPage.tapLearnTab()
        XCTAssertTrue(learnPage.waitForHome(timeout: TestData.Timeouts.long), "the Learn home")
        let stats = learnPage.openStatistics()
        let ids = AccessibilityIdentifiers.Statistics.self
        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft] {
            XCUIDevice.shared.orientation = orientation
            let app = self.app!
            let turned = NSPredicate { _, _ in
                let window = app.windows.firstMatch.frame
                return (window.width > window.height) == orientation.isLandscape
            }
            _ = XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: turned, object: nil)],
                               timeout: TestData.Timeouts.medium)
            let window = app.windows.firstMatch.frame
            XCTAssertTrue(stats.reveal(ids.chart30d), "the chart in \(orientation.rawValue)")
            let chart = stats.chart.frame
            XCTAssertLessThanOrEqual(chart.width, 700, "the chart in the column, \(orientation.rawValue)")
            XCTAssertEqual(chart.midX, window.midX, accuracy: 30, "the column is centred, \(orientation.rawValue)")
            XCTAssertTrue(stats.label(ids.chart30d).hasPrefix("Last 30 days: 434 exercises on 21 days."))
            let exercises = stats.element(ids.todayExercises)
            XCTAssertTrue(stats.reveal(ids.todayExercises))
            XCTAssertGreaterThan(exercises.frame.minX, window.midX - 350 - 1, "Today's value inside the column")
            XCTAssertLessThan(exercises.frame.maxX, window.midX + 350 + 1)
            let attachment = XCTAttachment(screenshot: app.screenshot())
            attachment.name = "statistics on iPad (\(orientation.rawValue))"
            attachment.lifetime = .keepAlways
            add(attachment)
        }
    }

    /// 0133, #172: a grammar topic keeps to one centred column at most
    /// 700 pt wide, in portrait and in landscape; its table fits it.
    func testGrammarTopicOnIPad() throws {
        let tabBarPage = TabBarPage(app: app)
        let learnPage = tabBarPage.tapLearnTab()
        XCTAssertTrue(learnPage.waitForHome(timeout: TestData.Timeouts.long), "the Learn home")
        let page = GrammarPage(app: app)
        XCTAssertTrue(page.openGrammar(), "the Grammar screen")
        XCTAssertTrue(page.openTopic("ell-aorist-regular"))
        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft] {
            XCUIDevice.shared.orientation = orientation
            let app = self.app!
            let turned = NSPredicate { _, _ in
                let window = app.windows.firstMatch.frame
                return (window.width > window.height) == orientation.isLandscape
            }
            let result = XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: turned, object: nil)],
                                        timeout: TestData.Timeouts.medium)
            // A rotation that times out would measure the other layout.
            // QA (#174): the iPadOS 26.4 simulator ignores XCUIDevice's
            // rotation (the screen and Settings stay portrait too), so
            // landscape is skipped there, never measured as portrait; an
            // app window that stays put on a turned screen fails.
            let screen = XCUIScreen.main.screenshot().image.size
            if result != .completed && orientation.isLandscape && screen.width < screen.height {
                throw XCTSkip("The simulator did not turn to landscape (screen \(screen)); portrait was checked")
            }
            XCTAssertEqual(result, .completed,
                           "the window turned to \(orientation.rawValue): window \(app.windows.firstMatch.frame), screen \(screen)")
            let window = app.windows.firstMatch.frame
            let rule = page.rule.frame
            XCTAssertLessThanOrEqual(rule.width, 700, "the rule in the column, \(orientation.rawValue)")
            XCTAssertEqual(rule.midX, window.midX, accuracy: 30, "the column is centred, \(orientation.rawValue)")
            let table = page.table(1).frame
            XCTAssertGreaterThanOrEqual(table.minX, window.midX - 350 - 1, "the table in the column")
            XCTAssertLessThanOrEqual(table.maxX, window.midX + 350 + 1)
            let attachment = XCTAttachment(screenshot: app.screenshot())
            attachment.name = "grammar topic on iPad (\(orientation.rawValue))"
            attachment.lifetime = .keepAlways
            add(attachment)
        }
    }

    /// Issue #245 (0237, "UI"): the first-launch sheet is a form sheet on
    /// iPad, narrower than the window, with its rows and the Import link;
    /// Not now closes it onto Search. Relaunches as a fresh install, without
    /// `-skipWelcome`, offline.
    func testWelcomeSheetOnIPad() throws {
        app.terminate()
        app.launchArguments = ["-disableReviewPrompt", "-resetDatabase", "-resetPacks", "-resetData"]
            + UITestHelpers.downloadArguments("offline")
        app.launch()
        let welcome = WelcomePage(app: app)
        XCTAssertTrue(welcome.waitForSheet(), "a fresh install shows the sheet")
        let window = app.windows.firstMatch.frame
        XCTAssertLessThan(welcome.sheet.frame.width, window.width - 100, "a form sheet, not the full width")
        XCTAssertGreaterThan(welcome.sheet.frame.minX, window.minX, "centred")
        for id in ["arb", "ell", "rus", "spa"] {
            XCTAssertTrue(welcome.language(id).exists, "\(id) is offered")
        }
        XCTAssertTrue(welcome.importLink.exists, "the Import link")
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Welcome on iPad"
        screenshot.lifetime = .keepAlways
        add(screenshot)

        welcome.tapNotNow()
        XCTAssertTrue(welcome.waitForSheetGone(), "Not now closes the sheet")
        XCTAssertTrue(app.waitForDictionariesReady(), "Search shows")
    }

    /// 0132, #168: the drill run covers the screen; its options, its tense
    /// table and Continue stand in a centred column of at most 600 pt, in
    /// portrait and landscape.
    func testConjugationDrillOnIPad() throws {
        let learnPage = TabBarPage(app: app).tapLearnTab()
        XCTAssertTrue(learnPage.waitForHome(timeout: TestData.Timeouts.long), "the Learn home")
        let drill = learnPage.openConjugation()
        drill.start()
        let run = drill.run
        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft] {
            XCUIDevice.shared.orientation = orientation
            XCTAssertTrue(drill.waitForQuestion(), "a question in \(orientation.rawValue)")
            let app = self.app!
            let settled = NSPredicate { _, _ in
                let window = app.windows.firstMatch.frame, option = run.option(0).frame
                return (window.width > window.height) == orientation.isLandscape && abs(option.midX - window.midX) <= 2
            }
            _ = XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: settled, object: nil)],
                               timeout: TestData.Timeouts.medium)
            let window = app.windows.firstMatch.frame
            XCTAssertEqual(run.view.frame.width, window.width, accuracy: 1, "the run covers the screen")
            let options = run.options
            XCTAssertEqual(options.count, 4, "four forms in \(orientation.rawValue)")
            for option in options {
                XCTAssertLessThanOrEqual(option.frame.width, 600, "\(option.identifier) in \(orientation.rawValue)")
                XCTAssertEqual(option.frame.midX, window.midX, accuracy: 2, "\(option.identifier) is centred")
            }
            drill.answer(right: true)
            XCTAssertTrue(drill.tenseTable.waitForExistence(timeout: TestData.Timeouts.medium), "the whole tense")
            XCTAssertLessThanOrEqual(drill.tenseTable.frame.width, 600, "the tense in the column")
            XCTAssertGreaterThan(drill.tenseTable.frame.minX, window.midX - 300 - 1)
            // #364: the example sits in the same centred column.
            XCTAssertTrue(drill.example.waitForExistence(timeout: TestData.Timeouts.medium), "the example")
            XCTAssertLessThanOrEqual(drill.example.frame.width, 600, "the example in the column")
            XCTAssertGreaterThan(drill.example.frame.minX, window.midX - 300 - 1)
            XCTAssertLessThan(drill.example.frame.maxX, window.midX + 300 + 1)
            // 0133, #174: an active tense's question has Rule beside
            // Continue; the two make one centred row in the column.
            let rule = GrammarPage(app: app).ruleButton
            if rule.exists {
                let row = rule.frame.union(run.continueButton.frame)
                XCTAssertEqual(rule.frame.midY, run.continueButton.frame.midY, accuracy: 2, "Rule beside Continue")
                XCTAssertLessThanOrEqual(row.width, 600, "Rule and Continue in the column")
                XCTAssertEqual(row.midX, window.midX, accuracy: 2, "Rule and Continue are centred")
            } else {
                XCTAssertEqual(run.continueButton.frame.midX, window.midX, accuracy: 2, "Continue is centred")
            }
            let attachment = XCTAttachment(screenshot: app.screenshot())
            attachment.name = "conjugation drill on iPad (\(orientation.rawValue))"
            attachment.lifetime = .keepAlways
            add(attachment)
            run.tapContinue()
        }
    }
}
