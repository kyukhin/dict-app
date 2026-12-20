import SQLite3
import XCTest

class BasePage {
    let app: XCUIApplication

    init(app: XCUIApplication) {
        self.app = app
    }

    func waitForElement(_ identifier: String, timeout: TimeInterval = 5) -> XCUIElement {
        let element = app.otherElements[identifier]
        XCTAssertTrue(element.waitForExistence(timeout: timeout), "Element with identifier '\(identifier)' not found within \(timeout) seconds")
        return element
    }

    func waitForButton(_ identifier: String, timeout: TimeInterval = 5) -> XCUIElement {
        let element = app.buttons[identifier]
        XCTAssertTrue(element.waitForExistence(timeout: timeout), "Button with identifier '\(identifier)' not found within \(timeout) seconds")
        return element
    }

    func waitForTextField(_ identifier: String, timeout: TimeInterval = 5) -> XCUIElement {
        let element = app.textFields[identifier]
        XCTAssertTrue(element.waitForExistence(timeout: timeout), "TextField with identifier '\(identifier)' not found within \(timeout) seconds")
        return element
    }

    func waitForSearchField(_ identifier: String, timeout: TimeInterval = 5) -> XCUIElement {
        let element = app.searchFields.firstMatch
        XCTAssertTrue(element.waitForExistence(timeout: timeout), "SearchField not found within \(timeout) seconds")
        return element
    }

    func waitForTable(_ identifier: String, timeout: TimeInterval = 5) -> XCUIElement {
        let element = app.tables[identifier]
        XCTAssertTrue(element.waitForExistence(timeout: timeout), "Table with identifier '\(identifier)' not found within \(timeout) seconds")
        return element
    }

    // MARK: - Reading Mode (Issue #5)
    //
    // The toggle is rendered by both SearchView and DefinitionView, so the
    // helpers live on BasePage rather than being duplicated on two pages.

    var readingModeToggle: XCUIElement {
        app.buttons[AccessibilityIdentifiers.ReadingMode.toggle]
    }

    func verifyReadingModeToggleExists(timeout: TimeInterval = TestData.Timeouts.medium) -> Bool {
        readingModeToggle.waitForExistence(timeout: timeout)
    }

    func tapReadingModeToggle() {
        XCTAssertTrue(readingModeToggle.waitForExistence(timeout: TestData.Timeouts.medium),
                      "Reading mode toggle should exist before tapping")
        readingModeToggle.tap()
    }

    /// Mirrors `TabBarPage.verifySearchTabSelected`: the button exposes its
    /// on/off state via the `.isSelected` accessibility trait.
    func isReadingModeSelected() -> Bool {
        readingModeToggle.isSelected
    }

    /// Polls `.isSelected` at ~0.15 s cadence (same as `SearchPage.waitForCondition`)
    /// so a caller does not sample the AX tree before SwiftUI has re-rendered.
    func waitForReadingModeSelected(_ expected: Bool,
                                    timeout: TimeInterval = TestData.Timeouts.medium) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if readingModeToggle.exists && readingModeToggle.isSelected == expected { return true }
            Thread.sleep(forTimeInterval: 0.15)
        }
        return readingModeToggle.exists && readingModeToggle.isSelected == expected
    }
}

/// Launch arguments of the language packs (Issue #237, 0237 "For E3 and E4").
enum UITestHelpers {
    /// The first-launch sheet does not show (sets `packs_offered`).
    static let skipWelcome = "-skipWelcome"

    /// The committed pack assets: `Packs/` at the repository root, read
    /// through `#filePath` (the simulator shares the Mac's file system).
    static let packAssets = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Packs", isDirectory: true)

    /// `-skipWelcome`, and `-installPacks <packs>` with `-packFixtures`: the
    /// app installs the packs (`all`, or ids like `ell,spa`) from the
    /// committed assets through its install path, with no network, before
    /// the UI shows. A pack already installed at that version is skipped.
    static func packArguments(_ packs: String = "all") -> [String] {
        [skipWelcome, "-installPacks", packs, "-packFixtures", packAssets.path]
    }

    /// #418: the English lists pack of 2.0, before the forms of be, do and
    /// have folded (`DictAppUITests/Fixtures/`, Git LFS).
    static let englishLists20 = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Fixtures/eng-lists-ea49aa5cc448.sqlite.xz")

    /// #418: no other pack installed (`-resetPacks`), the 2.0 English lists
    /// installed under their own version (`-installOlderPack`), so the
    /// catalog's lists show Update available, and every download answered
    /// from the committed assets (`-packDownloads ok`).
    static func olderEnglishListsArguments() -> [String] {
        [skipWelcome, "-resetPacks", "-installOlderPack", englishLists20.path] + downloadArguments("ok")
    }

    /// The 1.4.0 database the unit tests move (`DictAppTests/`), for
    /// `-legacyFixture <path>` (Issue #244): this launch is an update from 1.x.
    static let legacyFixture140 = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("DictAppTests/legacy-1.4.0.sqlite")

    /// `s` without Foundation's U+2068/U+2069 isolates around arguments and
    /// without U+200F (RLM, #119): the text a reader sees.
    static func visible(_ s: String) -> String {
        String(s.unicodeScalars.filter { !["\u{2068}", "\u{2069}", "\u{200F}"].contains($0) })
    }

    struct CatalogError: Error { let message: String }

    /// The installed size of a language's packs: the sum of `file_size` over
    /// its `catalog_pack` rows in the bundled dictionary file (the source
    /// tree's, read through `#filePath`), so a later pack breaks no test.
    static func installedBytes(ofLanguage lang: String, filePath: String = #filePath) throws -> Int64 {
        let file = URL(fileURLWithPath: filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("DictApp/Resources/dictionaries.sqlite").path
        var db: OpaquePointer?
        guard sqlite3_open_v2(file, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else {
            sqlite3_close(db)
            throw CatalogError(message: "cannot open the catalog at \(file)")
        }
        defer { sqlite3_close(db) }
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, "SELECT COALESCE(SUM(file_size), 0) FROM catalog_pack WHERE lang = ?",
                                 -1, &statement, nil) == SQLITE_OK else {
            throw CatalogError(message: "no catalog_pack table in \(file)")
        }
        defer { sqlite3_finalize(statement) }
        sqlite3_bind_text(statement, 1, lang, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
        guard sqlite3_step(statement) == SQLITE_ROW else { throw CatalogError(message: "catalog_pack has no rows") }
        let bytes = sqlite3_column_int64(statement, 0)
        XCTAssertGreaterThan(bytes, 0, "the catalog lists a pack of \(lang)")
        return bytes
    }

    /// `bytes` as the Languages row writes it (`ByteCountFormatter`'s file
    /// style) in the locale `id`.
    static func sizeText(_ bytes: Int64, locale id: String) -> String {
        bytes.formatted(.byteCount(style: .file).locale(Locale(identifier: id)))
    }

    /// `-packDownloads <mode>` with `-packFixtures` (Issue #242): every
    /// download the app starts is answered from the committed assets, never
    /// the network. Modes: `ok`, `slow`, `offline`, `failOnce`, `http404`,
    /// `corrupt`, `noSpace`, `expiredResume`.
    static func downloadArguments(_ mode: String) -> [String] {
        ["-packDownloads", mode, "-packFixtures", packAssets.path]
    }
}

extension XCUIElement {
    func clearAndTypeText(_ text: String) {
        guard self.exists else {
            XCTFail("Element does not exist")
            return
        }

        self.tap()
        self.doubleTap()
        self.typeText(text)
    }
}

extension XCUIApplication {
    /// Readiness signal, the single one for every suite: the Search screen is
    /// up. Since Issue #138 every bundled dictionary is searchable from the
    /// first frame (the dictionary file is attached, nothing is unpacked).
    /// "Search screen is up" is the `search_tab` content id, which does not
    /// depend on where `.searchable` places its field. Call right after
    /// `launch()`, before navigating: every launch starts on the Search tab.
    /// Language-independent (by identifier). Returns at once on a warm launch.
    ///
    /// The timeout is a ceiling, not a target (Issue #446): the first launch
    /// on a fresh simulator took 16 s and 19 s on a busy host. A launch over
    /// `TestData.Timeouts.slowLaunch` still passes, but is logged as an
    /// activity; a failure attaches the accessibility tree and a screenshot.
    @discardableResult
    func waitForDictionariesReady(launchTimeout: TimeInterval = TestData.Timeouts.launch) -> Bool {
        let started = Date()
        let ready = descendants(matching: .any)[AccessibilityIdentifiers.TabBar.searchTab].firstMatch
            .waitForExistence(timeout: launchTimeout)
        // `launch()` is synchronous and can take most of a slow launch, so the
        // log adds its time, once: a later wait measures only itself.
        let elapsed = Date().timeIntervalSince(started) + ((self as? LibreDictApp)?.takeLaunchDuration() ?? 0)
        if !ready {
            let tree = XCTAttachment(string: debugDescription)
            tree.name = "Launch timeout: accessibility tree"
            tree.lifetime = .keepAlways
            let screen = XCTAttachment(screenshot: screenshot())
            screen.name = "Launch timeout: screenshot"
            screen.lifetime = .keepAlways
            XCTContext.runActivity(named: "Search screen not up after \(Int(elapsed)) s") { activity in
                activity.add(tree)
                activity.add(screen)
            }
        } else if elapsed > TestData.Timeouts.slowLaunch {
            XCTContext.runActivity(named: "Slow launch: Search screen up after \(Int(elapsed)) s") { _ in }
        }
        return ready
    }

    // MARK: - Tabs (Issues #102, #104)

    /// True on the iPadOS 26 layout: the tabs are a floating strip at the top
    /// with no `UITabBar`. Every iPhone and iPad 17.x has a `UITabBar`.
    var usesFloatingTabStrip: Bool {
        UIDevice.current.userInterfaceIdiom == .pad
            && ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 26
            && !tabBars.firstMatch.exists
    }

    /// The button of `tab`, on both layouts and in every language:
    ///   - `UITabBar` (every iPhone, iPad 17.x): the button at the tab's index.
    ///     The buttons carry no identifier there; the `*_tab` ids are on the
    ///     tab content.
    ///   - iPadOS 26 floating strip: the button whose identifier is the tab's
    ///     SF Symbol.
    /// Does not wait; callers wait once on the returned element. The returned
    /// query resolves lazily, so it also works when taken before the tab bar
    /// has appeared.
    func tabButton(_ tab: TabBarPage.Tab) -> XCUIElement {
        if usesFloatingTabStrip {
            return buttons.matching(identifier: tab.symbol).firstMatch
        }
        return tabBars.firstMatch.buttons.element(boundBy: tab.rawValue)
    }

    /// A tab button by its visible (localized) label, on both layouts, for
    /// suites that check the labels themselves or must not rely on the tab
    /// order (RTL). On the iPadOS 26 strip only the four tab buttons match.
    func tabButton(labeled label: String) -> XCUIElement {
        if usesFloatingTabStrip {
            let symbols = TabBarPage.Tab.allCases.map(\.symbol)
            return buttons.matching(NSPredicate(format: "identifier IN %@ AND label == %@", symbols, label)).firstMatch
        }
        return tabBars.firstMatch.buttons[label]
    }

    /// Hides the software keyboard; returns whether it is gone. Shared by
    /// `TabBarPage` and `SearchPage.dismissKeyboard()`.
    ///   1. "Hide keyboard" (iPad only, Issue #76).
    ///   2. The commit key, by identifier or label. The `.searchable` key's
    ///      identifier is "Search" in every language; its label is localized.
    ///   3. Last resort: a swipe down on the content, which dismisses the
    ///      keyboard through the scroll view.
    /// Never swipes on the keyboard itself: on iPhone that does not dismiss it
    /// and, with slide-to-type, types into the field (Issue #102).
    ///
    /// "Gone" is decided by geometry, not only by existence: on iPadOS 26 a
    /// hidden keyboard can stay in the AX tree, as a 68 pt bar at the bottom
    /// edge or entirely below the window. Keys are tapped only while their
    /// tap point is inside the window; an off-screen key makes the tap throw
    /// "Failed to scroll to visible".
    @discardableResult
    func dismissKeyboardIfPresent() -> Bool {
        let keyboard = keyboards.firstMatch
        guard !isKeyboardGone(keyboard) else { return true }
        for key in ["Hide keyboard", "Search", "search", "Return", "return", "Done", "Go"] {
            // The Arabic iPad keyboard on iOS 26 has two Search keys.
            let button = keyboard.buttons[key].firstMatch
            guard button.exists, isTapPointInWindow(button) else { continue }
            button.tap()
            if waitForKeyboardGone(keyboard) { return true }
        }
        let content = collectionViews.firstMatch
        if content.exists {
            content.swipeDown()
        }
        return waitForKeyboardGone(keyboard)
    }

    /// No keyboard, or the part of it inside the window is under 100 pt: less
    /// than any real keyboard, so nothing is covered.
    private func isKeyboardGone(_ keyboard: XCUIElement) -> Bool {
        guard keyboard.exists else { return true }
        let visible = keyboard.frame.intersection(windows.firstMatch.frame)
        return visible.isNull || visible.height < 100
    }

    private func waitForKeyboardGone(_ keyboard: XCUIElement,
                                     timeout: TimeInterval = TestData.Timeouts.short) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if isKeyboardGone(keyboard) { return true }
            Thread.sleep(forTimeInterval: 0.15)
        }
        return isKeyboardGone(keyboard)
    }

    /// Geometry only, never `.isHittable` (it can throw on a frame that is not
    /// laid out yet, see `scrollToElement`).
    private func isTapPointInWindow(_ element: XCUIElement) -> Bool {
        let frame = element.frame
        guard frame.width > 1, frame.height > 1 else { return false }
        return windows.firstMatch.frame.contains(CGPoint(x: frame.midX, y: frame.midY))
    }

    /// Returns the scroll container backing the current screen — SwiftUI
    /// `Form` is a `UICollectionView` on modern iOS, a `UIScrollView` on
    /// older ones, and `UITableView` on the oldest. Falls back to the app
    /// element so the caller can always issue a swipe somewhere.
    fileprivate var scrollContainer: XCUIElement {
        let candidates: [XCUIElement] = [
            collectionViews.firstMatch,
            scrollViews.firstMatch,
            tables.firstMatch
        ]
        return candidates.first(where: { $0.exists }) ?? self
    }

    /// Scrolls the current scroll container until `element` is both in the
    /// accessibility hierarchy AND hittable, swiping up first then down.
    ///
    /// Why this exists: SwiftUI `Form` virtualises its rows — cells off the
    /// visible region aren't in the XCUI accessibility tree at all, so
    /// `waitForExistence` alone fails. Cells just on the edge of the viewport
    /// register as `.exists` but not `.isHittable`, so a plain existence
    /// check still leads to a no-op tap. This helper handles both:
    ///   1. swipes up to expose content below the fold (the common case);
    ///   2. swipes down as a fallback for the scroll-restoration case where
    ///      the form resumes scrolled past the target.
    ///
    /// Bounded so a regression fails the test rather than spinning forever.
    ///
    /// - Parameters:
    ///   - element: target element. May be a stale or freshly-resolved
    ///     `XCUIElement`; we re-query `.exists`/`.isHittable` each step.
    ///   - container: scrollable container to swipe on. Defaults to the
    ///     first existing collection/scroll/table view; pass an explicit
    ///     container only when there are multiple on screen.
    ///   - maxSwipes: per-direction swipe cap. Default 8 each way.
    /// - Returns: true if `element` ended up hittable; false otherwise.
    @discardableResult
    func scrollToElement(
        _ element: XCUIElement,
        in container: XCUIElement? = nil,
        maxSwipes: Int = 8
    ) -> Bool {
        // Reachability is decided from GEOMETRY ONLY — we never read
        // `.isHittable`. On the slow Intel sim a virtualised SwiftUI `Form`
        // row makes `.isHittable` *raise* ("Failed to determine hittability …
        // Activation point invalid and no suggested hit points based on
        // element frame") nondeterministically — even when the frame is valid
        // and on-screen — and that raise fails the test outright before any
        // swipe (the dominant ReportBugFlowTests Intel flake, #64). No frame
        // gate prevents the raise; only not calling `.isHittable` does. A row
        // counts as reached once it exists with a non-degenerate frame whose
        // centre (the tap point) lies inside the app window; the caller's own
        // `.tap()` then performs the final hittability wait. `.exists`/`.frame`
        // don't raise on these transitional states — only `.isHittable` does.
        func reachable(_ e: XCUIElement) -> Bool {
            guard e.exists else { return false }
            let f = e.frame
            guard f.width > 1, f.height > 1 else { return false }
            return windows.firstMatch.frame.contains(CGPoint(x: f.midX, y: f.midY))
        }

        if reachable(element) { return true }

        let scrollable = container ?? scrollContainer

        // Sweep up first — content typically lives below the initial fold.
        for _ in 0..<maxSwipes {
            scrollable.swipeUp()
            if reachable(element) { return true }
        }

        // Sweep back down — covers the scene-restoration case where the
        // form resumed scrolled past the target on a warm relaunch.
        for _ in 0..<maxSwipes {
            scrollable.swipeDown()
            if reachable(element) { return true }
        }

        return reachable(element)
    }
}

/// The app under test. Every launch passes `-muteSounds`, so a suite never
/// plays the learning sounds through the Mac's speakers (#300). Build the
/// app with this, never with `XCUIApplication()`.
final class LibreDictApp: XCUIApplication {
    /// The time inside the last `launch()`, for the slow-launch log (#446).
    private var launchDuration: TimeInterval?

    /// The time inside the last `launch()`, once; then 0 until the next launch.
    func takeLaunchDuration() -> TimeInterval {
        defer { launchDuration = nil }
        return launchDuration ?? 0
    }

    override func launch() {
        if !launchArguments.contains("-muteSounds") { launchArguments.append("-muteSounds") }
        let started = Date()
        super.launch()
        launchDuration = Date().timeIntervalSince(started)
    }
}
