// LearnViewModel.swift
// The Learn tab (0131-learning.md, #158): the pair picker and the Learn
// home, with E3's Lists section (#154). The runs: the trainers (#159), the
// session and mistakes practice (#161); match the pairs (#160). The daily
// goal and the streak on the home, and the statistics screen (0166, #164).
// The conjugation drill's screen and run (0132, #168). The Grammar screen
// and a grammar topic (0133, #172).

import Foundation
import SwiftUI

@MainActor
final class LearnViewModel: ObservableObject {
    /// What the Today section shows, for the chosen language.
    enum Today: Equatable {
        /// Words due and new words left today.
        case counts(due: Int, newLeft: Int)
        /// Nothing due and no new word left.
        case allDone
        /// Nothing to learn yet, in a language with built-in lists.
        case chooseLists
        /// Nothing to learn yet, in a language without lists.
        case addWords
    }

    /// The learned languages, in the order chosen. Empty: the picker.
    @Published private(set) var learned: [String] = []
    /// The pair tabs (#293), one per learned language in the stored order.
    @Published private(set) var tabs: [PairTab] = []
    /// The language of the home, the selected tab's; nil while none is learned.
    @Published private(set) var language: String?
    /// The chosen language's pair; nil for Other or while none is learned.
    @Published private(set) var pair: LearningPair?
    /// The picker's rows while no language is learned, and "+"'s (#293) without
    /// the learned ones (`LearningPairs.pickerRows`).
    @Published private(set) var pickerRows: [LearningPair] = []
    /// What each picker row still has to download, in bytes; 0 or absent: nothing.
    @Published private(set) var downloadSizes: [LearningPair: Int64] = [:]
    /// The chosen pair's packs, in install order (0237): the home shows the
    /// first one on its way, with its progress, or failed, with Try again.
    @Published private(set) var pairPacks: [PackID] = []
    @Published private(set) var today: Today?
    /// The items left of the chosen language's lesson closed early (#296):
    /// "Continue lesson · 7 left" replaces Start. nil: none to continue.
    @Published private(set) var lessonLeft: Int?
    /// Words of the chosen language with a card in mistakes practice: wrong
    /// in the last 7 days and not right since. 0 hides the row.
    @Published private(set) var mistakeCount = 0
    /// My words that resolve, in the tab's language (`WordKey.lang`, #295).
    @Published private(set) var myWordsCount = 0
    /// Match the pairs has its 5 words (#160); else "Learn 5 words first".
    @Published private(set) var canMatch = false
    /// The Lists section (0130, #154): the chosen language's checked lists,
    /// in the Lists screen's order.
    @Published private(set) var checkedLists: [WordList] = []
    /// The checked lists' progress in the chosen language (0166).
    @Published private(set) var listProgress: [WordListID: ListProgress] = [:]
    /// The chosen language has lists, built-in or imported: the Lists
    /// section offers New words from.
    @Published private(set) var hasLists = false
    /// The chosen language's grammar topics (0133, #172): the Grammar
    /// section's row, hidden at 0 (no topics, or no pack).
    @Published private(set) var grammarTopicCount = 0
    /// False until the first load ends, so the picker never flashes before the home.
    @Published private(set) var isLoaded = false
    /// Today's exercises in every language and the daily goal (0166, #164).
    @Published private(set) var goal: GoalProgress?
    /// The Conjugation row's tense level (0132, #168): shown while Greek is
    /// the chosen language, nil otherwise.
    @Published private(set) var drillLevel: DrillLevel?
    /// The streak, every language (0166, #164).
    @Published private(set) var streak: StreakState?
    /// A failed choice or load, shown in an alert until dismissed; a reload
    /// does not clear it.
    @Published var errorMessage: String?

    private let db: DatabaseService
    private let settings: SettingsService
    private let languages: LearningLanguageService
    private let clock: LearningClock
    /// Each pack's state: Try again installs the failed ones (#418).
    private let status: PackStatusModel
    /// Whether the device has a voice for a BCP 47 language (0408, #443); tests replace it.
    private let hasVoice: (String) -> Bool

    init(db: DatabaseService = .shared, settings: SettingsService = .shared,
         languages: LearningLanguageService? = nil, clock: LearningClock = LearningClock(),
         status: PackStatusModel? = nil, hasVoice: @escaping (String) -> Bool = SpeechService.hasVoice(for:)) {
        self.db = db
        self.settings = settings
        self.languages = languages ?? .shared
        self.clock = clock
        self.status = status ?? .shared
        self.hasVoice = hasVoice
    }

    /// The languages with built-in lists: the picker's first group.
    var languagesWithLists: Set<String> { languages.packs.languagesWithLists }

    /// The trainers need a word in learning or a checked list of the
    /// language; else "Learn a few words first".
    var canTrain: Bool {
        switch today {
        case .counts?, .allDone?: return true
        case .chooseLists?, .addWords?, nil: return false
        }
    }

    /// 0408, #432: the chosen language has examples (`DictionarySchemas.
    /// examplesSchema`), so the Trainers section has a Sentences row: Greek
    /// and English today.
    var showsSentences: Bool {
        language.map { DictionarySchemas.examplesSchema(for: $0) != nil } ?? false
    }

    /// 0408, #443: the chosen language has examples and the device has a
    /// voice for it, so the Trainers section has a Dictation row.
    var showsDictation: Bool {
        guard showsSentences, let voice = language.flatMap({ SpeechService.voiceLanguages[$0] }) else { return false }
        return hasVoice(voice)
    }

    /// My words as a list, for its row (E3's list screen, #154).
    var myWordsList: WordList {
        WordList(id: .myWords, kind: .myWords, lang: WordList.myWordsLanguage, level: "", title: "", count: myWordsCount)
    }

    /// The Lists section's "Learning from" row: once a list is checked or a
    /// word is in learning, while Today no longer offers "Choose lists".
    var showsNewWordsFrom: Bool { hasLists && today != .chooseLists }

    /// Reads the learned languages, then the picker's rows or the home.
    /// `locale` names the languages for the picker's order.
    func load(locale: Locale) async {
        // Set on every way out, an early return for a newer load included.
        defer { isLoaded = true }
        fullLoad += 1
        let fullTicket = fullLoad
        homeLoad += 1
        let ticket = homeLoad
        learned = languages.learned
        language = languages.chosen
        do {
            let tabs = try await loadTabs()
            // The tabs belong to the latest full load; the home, to the latest
            // load or tab selection, which then loads its own.
            guard fullTicket == fullLoad else { return }
            // In the current order: a drag while they loaded (`move`) has
            // reordered `learned` since `loadTabs` read it.
            self.tabs = learned.compactMap { lang in tabs.first { $0.lang == lang } }
            guard ticket == homeLoad else { return }
            if learned.isEmpty {
                today = nil
                lessonLeft = nil
                pair = nil
                canMatch = false
                drillLevel = nil
                grammarTopicCount = 0
                let rows = LearningPairs.pickerRows(offered: try await db.learningPairs().keys,
                                                    withLists: languagesWithLists, learned: learned,
                                                    uiLanguage: languages.uiLanguage(),
                                                    name: { Self.languageName($0, locale: locale) })
                var sizes: [LearningPair: Int64] = [:]
                for row in rows {
                    sizes[row] = await languages.packs.downloadSize(of: row)
                }
                guard ticket == homeLoad else { return }
                pickerRows = rows
                downloadSizes = sizes
                pairPacks = []
            } else {
                try await loadHome()
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Try again on the home's install row: each failed pack of the chosen
    /// pair by its id, then the pair's missing packs. #418: a failed update
    /// of a pack still usable at its older version is installed by its id,
    /// since `installPair` installs missing packs only.
    @discardableResult
    func retryInstall() -> Task<Void, any Error>? {
        guard let pair else { return nil }
        let failed = pairPacks.filter {
            if case .failed = status.state(of: $0) { return true }
            return false
        }
        return languages.install(pair, retrying: failed)
    }

    /// #418: Update on the lists update row: the pack's update, as the
    /// Languages screen's Update runs it. The install row shows its progress.
    @discardableResult
    func updateLists(_ id: PackID) -> Task<Void, any Error> {
        languages.update(id)
    }

    /// The picker: learns `pair`, then shows its language's home.
    func choose(_ pair: LearningPair, locale: Locale) async {
        do {
            try await languages.learn(pair)
        } catch {
            errorMessage = error.localizedDescription
        }
        await load(locale: locale)
    }

    /// A tab for each learned language, with its pair.
    private func loadTabs() async throws -> [PairTab] {
        var tabs: [PairTab] = []
        for lang in learned {
            tabs.append(PairTab(lang: lang, pair: try await languages.pair(for: lang)))
        }
        return tabs
    }

    /// "+" (#293): the pairs of the languages not learned, with their
    /// download sizes, for the picker it pushes.
    func loadAddRows(locale: Locale) async {
        do {
            pickerRows = LearningPairs.pickerRows(offered: try await db.learningPairs().keys,
                                                  withLists: languagesWithLists, learned: languages.learned,
                                                  uiLanguage: languages.uiLanguage(),
                                                  name: { Self.languageName($0, locale: locale) })
            var sizes: [LearningPair: Int64] = [:]
            for row in pickerRows {
                sizes[row] = await languages.packs.downloadSize(of: row)
            }
            downloadSizes = sizes
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// A tab: remembers `lang` and shows its home.
    func select(_ lang: String) async {
        guard lang != language, learned.contains(lang) else { return }
        languages.chosen = lang
        language = lang
        do {
            try await loadHome()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// A drag, or VoiceOver's "Move earlier" and "Move later" (#293): `lang`
    /// takes place `index` among the tabs. The selection stays.
    func move(_ lang: String, to index: Int) {
        let order = PairTabOrder.moving(lang, to: index, in: learned)
        guard order != learned else { return }
        languages.reorder(order)
        learned = languages.learned
        tabs = learned.compactMap { lang in tabs.first { $0.lang == lang } }
    }

    /// Stop learning `lang`, after its alert (#293): its tab goes, its
    /// progress stays, and the first tab shows (the picker with none left).
    func stop(_ lang: String, locale: Locale) async {
        languages.stop(lang)
        languages.chosen = languages.learned.first
        await load(locale: locale)
    }

    /// Today's counts, as Start's session would ask them: the words due,
    /// and the new words left (`NewWordPicker`: My words first, then the
    /// checked lists, those with a meaning in the pair); and the mistakes.
    /// Due and mistake words count only with a meaning in the pair, as the
    /// runs ask them, so Start and the mistakes row never open an empty
    /// run. Nothing to learn yet (no word in learning, no list of the
    /// language checked): the empty state, "Choose lists" when the language
    /// has lists, built-in or imported.
    /// Bumped by every home load. A load stages its results and commits them
    /// only while it is still the latest for the selected tab, so a slow load
    /// of a tab left behind never overwrites the one shown (#293).
    private var homeLoad = 0
    /// Bumped by every full load (`load(locale:)`), which alone reads the tabs.
    private var fullLoad = 0

    private func loadHome() async throws {
        guard let language else { return }
        homeLoad += 1
        let ticket = homeLoad
        // E5's row needs no word in learning (0132, #168).
        let drillLevel = language == ConjugationPlanner.lang
            ? DrillScope.tenseLevel(checked: settings.learningListIDs, stored: settings.learningDrillTenses)
            : nil
        let day = clock.today
        try await loadGoal(today: day)
        let lessonLeft = try await db.keptLesson(lang: language, today: day)?.items.count
        let pair = try await languages.pair(for: language)
        var pairPacks: [PackID] = []
        if let pair { pairPacks = await languages.packs.packs(of: pair) }
        // As the My words screen counts: one per word of the tab's language,
        // those waiting for a pack too (#245).
        let myWordsCount = try await db.myWordsEntries().filter { $0.item.key.lang == language }.count
        // The language's lists in the Lists screen's order; a built-in list
        // whose pack is missing is not among them (0237).
        let lists = WordListsViewModel.sections(try await db.wordLists(), learned: [language], uiLanguage: "")
            .flatMap(\.lists)
            .filter { $0.kind != .myWords }
        let checked = settings.learningListIDs
        let checkedLists = lists.filter { checked.contains($0.id) }
        let hasLists = languagesWithLists.contains(language) || !lists.isEmpty
        let listProgress = try await WordListsViewModel.progress(of: checkedLists, myWordsLanguage: language, db: db)
        // 0133, #172: the topics explained in the pair's via.
        let grammarTopicCount = try await db.grammarTopics(lang: language, explainLang: pair?.via ?? "eng").count
        let hasWordsInLearning = try await db.learningWordCount(lang: language) > 0
        var today: Today
        var mistakeCount = 0
        var canMatch = false
        if hasWordsInLearning || !checkedLists.isEmpty {
            let meaningsLang = pair?.meaningsLang
            let sourceOrder = try await languages.sourceOrder(lang: language, meaningsLang: meaningsLang)
            let dueWords = Set(try await db.dueCards(lang: language, today: day).map(\.key.word))
            let mistakeWords = Set(try await db.mistakeCards(since: SessionPlanner.mistakesSince(today: day), lang: language)
                .map(\.key.word))
            let asked = try await db.wordsWithMeaning(dueWords.union(mistakeWords), lang: language,
                                                      meaningsLang: meaningsLang, sourceOrder: sourceOrder)
            let due = dueWords.intersection(asked).count
            let newWords = try await NewWordPicker(db: db, settings: settings)
                .pick(lang: language, meaningsLang: meaningsLang, sourceOrder: sourceOrder, today: day)
            let newLeft = newWords.count
            today = due == 0 && newLeft == 0 ? .allDone : .counts(due: due, newLeft: newLeft)
            mistakeCount = mistakeWords.intersection(asked).count
            canMatch = try await MatchWordPicker(db: db).pick(lang: language, meaningsLang: meaningsLang,
                                                              sourceOrder: sourceOrder, newWords: newWords) != nil
        } else {
            today = hasLists ? .chooseLists : .addWords
        }
        // A later load, or another tab, owns the screen now.
        guard ticket == homeLoad, self.language == language else { return }
        self.drillLevel = drillLevel
        self.lessonLeft = lessonLeft
        self.pair = pair
        self.pairPacks = pairPacks
        self.myWordsCount = myWordsCount
        self.checkedLists = checkedLists
        self.hasLists = hasLists
        self.listProgress = listProgress
        self.grammarTopicCount = grammarTopicCount
        self.today = today
        self.mistakeCount = mistakeCount
        self.canMatch = canMatch
    }

    /// The ring and the flame (0166): today's exercises of every language
    /// against the current goal, and the streak over every day's count.
    private func loadGoal(today: LearnDay) async throws {
        async let counts = db.dayCounts()
        async let goals = db.learnDayGoals()
        let exercises = try await counts.mapValues(\.exercises)
        let current = settings.learningDailyGoal
        goal = GoalProgress(answered: exercises[today] ?? 0, goal: current)
        streak = Streak.compute(counts: exercises, goals: try await goals, currentGoal: current, today: today)
    }

    /// A learned language's name in the UI language, as the production
    /// prompt names it (`language.*.name`); `und` is E3's "Other".
    nonisolated static func languageName(_ code: String, locale: Locale) -> String {
        guard code == "und" else { return SettingsViewModel.languageName(iso3: code, locale: locale) }
        return localized("listImport.language.other", locale: locale)
    }

    /// A language's name inside a sentence ("Learn Greek via English?",
    /// "Учить греческий через английский?"): English capitalises it, the
    /// other UI languages write it in lower case (Arabic has no case).
    nonisolated static func languageNameInSentence(_ code: String, locale: Locale) -> String {
        let name = languageName(code, locale: locale)
        return locale.language.languageCode == .english ? name : name.lowercased(with: locale)
    }

    /// A pair's row, "Greek via English" (`learn.pair`).
    nonisolated static func pairName(_ pair: LearningPair, locale: Locale) -> String {
        String(format: localized("learn.pair %@ %@", locale: locale),
               languageName(pair.lang, locale: locale), languageNameInSentence(pair.via, locale: locale))
    }

    /// A pair tab's name, "Greek · via Russian" (#293): the language's name
    /// and `learn.viaLanguage`, joined by " · " (not translated); "Other" for
    /// a tab without a pair. In Arabic it starts with U+200F (#119).
    nonisolated static func pairTabName(_ tab: PairTab, locale: Locale) -> String {
        let name = languageName(tab.lang, locale: locale)
        guard let pair = tab.pair else { return name }
        let via = String(format: localized("learn.viaLanguage %@", locale: locale),
                         languageNameInSentence(pair.via, locale: locale))
        let text = name + " · " + via
        return (locale.language.characterDirection == .rightToLeft ? "\u{200F}" : "") + text
    }

    /// The small caption under the strip: the selected tab's full name; nil
    /// when no tab is selected (#293).
    nonisolated static func pairCaption(_ tabs: [PairTab], selected: String?, locale: Locale) -> String? {
        tabs.first { $0.lang == selected }.map { pairTabName($0, locale: locale) }
    }

    /// "Learn Greek via Russian?" (`learn.learnLanguage.title`): Learn on a
    /// word of a language not learned.
    nonisolated static func learnPairQuestion(_ pair: LearningPair, locale: Locale) -> String {
        String(format: localized("learn.learnLanguage.title %@ %@", locale: locale),
               languageNameInSentence(pair.lang, locale: locale), languageNameInSentence(pair.via, locale: locale))
    }

    /// A limited pair's warning, "Words are practised in English."
    /// (`learn.pair.limited`, the meanings language); nil for a full pair.
    nonisolated static func limitedWarning(_ pair: LearningPair, locale: Locale) -> String? {
        guard pair.isLimited else { return nil }
        return String(format: localized("learn.pair.limited %@", locale: locale),
                      languageNameInSentence(pair.meaningsLang, locale: locale))
    }

    /// `key` from the in-app language's table (`locale`), not the device's.
    private nonisolated static func localized(_ key: String, locale: Locale) -> String {
        SettingsViewModel.localizedBundle(for: locale).localizedString(forKey: key, value: key, table: nil)
    }
}

// MARK: - Runs (#159, #161)

/// The daily goal after a run: exercises answered today in every language,
/// and the goal (E10, #163).
struct GoalProgress: Equatable {
    let answered: Int
    let goal: Int

    /// Today's goal is met: the ring closes and the flame lights up.
    var isMet: Bool { answered >= goal }
}

/// A graded answer, as the feedback bar shows it.
struct AnswerFeedback: Equatable {
    let outcome: Outcome
    /// The option tapped; nil for a typed answer.
    let chosenIndex: Int?
    /// "Mind the accent: γράφω" instead of "Right answer: γράφω", or under "Right!".
    let mindTheAccent: Bool
    /// The right option's text, or the word.
    let rightAnswer: String
    /// What a wrong choice means (#299); nil for a right answer, a typed
    /// answer and "Don't know".
    var chosen: ChosenOption?
    /// #337: the word's gender endings, shown after it in the secondary
    /// colour ("Right answer: αυτός, -ή, -ό"); empty for other answers.
    var rightEndings = ""
    /// #337: a right answer in another gender also shows the word with its
    /// endings under "Right!".
    var showsRightAnswer = false
    /// 0408, #442: "You typed: …" with the places that differ from the nearest
    /// right form; nil for a right answer, "Don't know" and a choice.
    var typedLine: TypedDiff.Line?
    /// 0408, #443: the graded sentence (`rightAnswer`), whose words the line
    /// marks; nil outside Dictation.
    var dictation: DictationGrader.Grade?
}

/// The option a wrong answer chose and what it stands for (#299).
struct ChosenOption: Equatable {
    /// The option's text.
    let text: String
    /// A meaning's word, or a word's meaning. Empty for a drill's form.
    let counterpart: String
    /// A drill form's cell, whose tense and person the line shows instead.
    var slot: ConjugationQuestion.Slot?
    /// The drill's "passive" note for `slot`.
    var showsVoice = false
}

/// What the example sheet shows (0134, #178): the result line, the word and
/// its examples. Kept as it was opened, so a closing sheet does not change
/// while the next question comes.
struct ExampleSheetContent: Equatable {
    let feedback: AnswerFeedback
    let word: WordChoice
    let examples: [ShownExample]
}

/// Runs a plan of questions (0131, "Runs"): builds each question just
/// before showing it, grades the answer at once, writes it at once with
/// `recordAnswer`, so closing early loses nothing, and requeues a wrong
/// card once. Its summary is `ReviewSummary` over the run's log rows.
@MainActor
final class ExerciseRunViewModel: ObservableObject {
    /// What runs, in the chosen language.
    enum Run: Hashable {
        /// Recognition or Production: 10 items of its own direction.
        case trainer(CardKind)
        /// Start, the daily session (#161): due cards, then new words.
        case session
        /// Practise mistakes (#161): the cards wrong in the last 7 days and
        /// not right since.
        case mistakes
        /// The Sentences trainer (0408, #432): 10 words of the language, each
        /// in an example sentence with its form left out.
        case sentences

        var mode: RunMode {
            switch self {
            case .trainer, .sentences: return .trainer
            case .session: return .session
            case .mistakes: return .mistakes
            }
        }
    }

    enum Phase: Equatable {
        case loading
        case question
        /// The plan had nothing to ask.
        case empty
        case summary
    }

    @Published private(set) var phase: Phase = .loading
    @Published private(set) var question: Question?
    /// Set the moment an answer is graded; nil while a question waits.
    @Published private(set) var feedback: AnswerFeedback?
    /// The typed answer.
    @Published var typed = ""
    /// The question shown, from 1, and the plan's length.
    @Published private(set) var position = 0
    @Published private(set) var total = 0
    /// Answers so far: the progress bar's value.
    @Published private(set) var answered = 0
    /// The summary's numbers, from this run's log rows; nil until the end.
    @Published private(set) var summary: ReviewSummary?
    /// The daily goal at the end of the run; nil until then.
    @Published private(set) var goalProgress: GoalProgress?
    @Published var errorMessage: String?
    /// 0134, #178: up to 3 examples of the question's word, each with its
    /// translation in the via (in a limited pair, else the meanings
    /// language); empty for a word without examples. Read before the
    /// question shows, so the bar never changes after it appears.
    @Published private(set) var sheetExamples: [ShownExample] = []
    /// The example sheet is up: after the first answer to a new word, or
    /// from the bar's Example button. A swipe down only clears it.
    @Published var showsExampleSheet = false
    /// What the sheet shows, kept until it opens again.
    @Published private(set) var exampleSheet: ExampleSheetContent?
    /// #331: the word the question spoke as it appeared; empty for none.
    /// The prompt's accessibility value, for UI tests.
    @Published private(set) var spokenWord = ""
    /// 0408, #442: "Almost": the first try was a slip. The typed answer with
    /// the places that differ; the question waits for a second try.
    @Published private(set) var almost: TypedDiff.Line?
    /// #473: "Another word with this meaning": the first try named a synonym
    /// of the asked word (`SynonymRule`). The question waits for a second try,
    /// as after a slip.
    @Published private(set) var synonym = false
    /// 0408, #442: the text of "Type the right answer once to go on."
    @Published var retyped = ""
    /// 0408, #442: the answer was wrong and the setting asks the right word
    /// once; Continue waits for it (`canContinue`).
    @Published private(set) var requiresRetype = false

    let run: Run
    /// The chosen language: a run never mixes languages.
    let lang: String
    /// Its pair's meanings language, which every meaning is in (English
    /// for Greek via Russian); nil without a pair (Other).
    let meaningsLang: String?
    /// `-learningAnswerHints`.
    let answerHints: Bool
    /// One per run: its log rows. A continued lesson (#296) takes its own,
    /// once, at start.
    private(set) var runID = UUID()

    private let db: DatabaseService
    private let settings: SettingsService
    private let languages: LearningLanguageService
    private let clock: LearningClock
    private let player: FeedbackPlayer
    /// #331: speaks a recognition question's word as it appears.
    private let speaker: QuestionSpeaker
    /// The run's screen went: no word is spoken any more.
    private var isLeft = false
    /// A lesson continued (#296): its first question appeared before, so
    /// it plays no Lesson started (#340).
    private var isResumed = false
    /// The answers a continued lesson had before this sitting: the plan
    /// holds only its items left (#296).
    private var base = 0
    /// The session's lesson: the learning day it started (kept across 4 AM).
    private var lessonDay: LearnDay?
    /// The answer that reaches today's goal cancels today's reminder (#162).
    private let reminder: LearningReminder?
    private var rng: SplitMix64
    private var plan: [PlannedItem] = []
    private var index = 0
    /// The answer mode the current question was built with.
    private var questionMode = AnswerMode.lenient
    /// A slip gave the question its second try (0408, #442).
    private var isSecondTry = false
    /// A typed answer is being graded or written (CR #452): a second Check or "Don't know" waits out.
    private var isSubmitting = false
    /// The read of the real words of a slip; tests replace it to hold the lookup.
    var knownWords: (([String], String) async throws -> Set<String>)?
    /// The read of the list words a typed answer names, by the answer and its dictionary forms (#473, #476);
    /// tests replace it to hold the lookup.
    var listWords: (([String], String) async throws -> [WordChoice])?
    /// The read of the dictionary forms of a typed answer in a gap (#476); tests replace it to hold the lookup.
    var lemmas: ((String, String) async throws -> [String])?
    private var shownAt = Date()
    /// The words of `lang` in learning: the questions' words and the first options.
    private var enrolled: [WordChoice] = []
    private var words: [WordKey: WordChoice] = [:]
    /// The pair's dictionaries first (`LearningLanguageService.sourceOrder`).
    private var sourceOrder: [String] = []
    /// The source samples, by source and primary part of speech.
    private var samples: [String: [WordChoice]] = [:]
    #if DEBUG
    /// Test seam (#368): the answer's write waits here first, so a test can
    /// hold it open while two Continue calls start.
    var writeGate: (() async -> Void)?
    #endif
    private var pendingWrite: Task<Void, Never>?
    /// #464: the answer whose write failed. Continue writes it again and waits for it.
    private var unwritten: UnwrittenAnswer?
    /// #464: Close's one more write of `unwritten`.
    private(set) var closeWrite: Task<Void, Never>?
    /// #464: Continue and Close write `unwritten` one after the other.
    private let retryQueue = RetryQueue()
    /// A Continue is running (#368): a second one meanwhile is ignored.
    private var isAdvancing = false
    private var isStarted = false
    /// Today's answers when the run started (#300: the end sound).
    private var answeredBefore = 0
    /// The pair's via, the language of the examples' translations; nil
    /// without a pair (Other).
    private var via: String?
    /// The examples of the run's words, read once per word.
    private var examples: [WordKey: [ExampleSentence]] = [:]
    /// #337: the genders of the run's typed words, read once per word.
    private var genders: [WordKey: [String]] = [:]
    /// The words whose first question of this run was new: only the first
    /// opens the sheet.
    private var introducedWords: Set<WordKey> = []
    /// 0408, #432: the sentence each word of a Sentences run is asked in.
    private var sentences: [WordKey: SentenceChoice] = [:]
    /// The forms of other words' first examples: a Sentences question's options.
    private var formCandidates: [GapOptions.Candidate] = []

    /// 0408, #432: the sentence of a word in a Sentences run, with its gap,
    /// its hint and the forms of the word's own examples.
    private struct SentenceChoice {
        let example: ShownExample
        let gap: SentenceGap
        let hint: ExampleTranslation
        /// The form of every example of the word: no option shows one.
        let forms: [String]
    }

    /// Sentences read examples in pages of this many words, until 10 words are usable.
    private static let sentencePage = 50

    init(run: Run, lang: String, meaningsLang: String?, db: DatabaseService = .shared,
         settings: SettingsService = .shared, languages: LearningLanguageService? = nil,
         clock: LearningClock = LearningClock(), player: FeedbackPlayer? = nil, reminder: LearningReminder? = nil,
         speaker: QuestionSpeaker? = nil,
         seed: UInt64? = LearningLaunchOptions.seed, answerHints: Bool = LearningLaunchOptions.answerHints) {
        self.run = run
        self.lang = lang
        self.meaningsLang = meaningsLang
        self.db = db
        self.settings = settings
        self.languages = languages ?? .shared
        self.clock = clock
        self.player = player ?? .shared
        self.speaker = speaker ?? .shared
        // The app's reminder works on the app's settings; a test's own
        // settings get none unless it brings one.
        self.reminder = reminder ?? (settings === SettingsService.shared ? .shared : nil)
        self.rng = SplitMix64(seed: seed ?? UInt64.random(in: .min ... .max))
        self.answerHints = answerHints
    }

    /// Plans the run and shows its first question. Cards are read whole,
    /// then filtered: a word without a meaning in this pair (rule 4) must
    /// not take the place of one with a meaning.
    func start() async {
        guard !isStarted else { return }
        isStarted = true
        answeredBefore = (try? await db.answeredCount(on: clock.today)) ?? 0
        do {
            let today = clock.today
            sourceOrder = try await languages.sourceOrder(lang: lang, meaningsLang: meaningsLang)
            via = (try? await languages.pair(for: lang))?.via ?? meaningsLang
            try await loadWords()
            switch run {
            case let .trainer(kind):
                // The planner takes the first 10; new words only fill the room the due cards leave.
                let due = try await db.dueCards(lang: lang, today: today, kinds: [kind]).filter(hasMeaning)
                let newWords = try await startNewWords(today: today, limit: SessionPlanner.trainerLength - due.count)
                let practice = try await db.practiceCards(lang: lang, kind: kind, limit: .max).filter(hasMeaning)
                plan = SessionPlanner.trainer(kind: kind, due: due, newWords: newWords, practice: practice, today: today)
            case .session:
                lessonDay = today
                if let kept = try await db.keptLesson(lang: lang, today: today) {
                    try await resume(kept)
                } else {
                    let due = try await db.dueCards(lang: lang, today: today).filter(hasMeaning)
                    let newWords = try await startNewWords(today: today)
                    plan = SessionPlanner.session(due: due, newWords: newWords, today: today)
                    try await saveLesson()
                }
            case .mistakes:
                let cards = try await db.mistakeCards(since: SessionPlanner.mistakesSince(today: today), lang: lang)
                plan = SessionPlanner.mistakes(cards: cards.filter(hasMeaning))
            case .sentences:
                try await planSentences(today: today)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        await show()
    }

    /// Continue lesson (#296): the kept run, its answers and its items with
    /// their current states; a card that is gone or paused is dropped, as a
    /// skipped question is. The states are read first: if that fails, the
    /// run takes nothing of the lesson, so it shows the error, not a summary.
    private func resume(_ kept: KeptLesson) async throws {
        let states = try await db.cardStates(kept.items.map(\.card))
        isResumed = true
        runID = kept.runID
        base = kept.answered
        answered = kept.answered
        plan = kept.items.compactMap { item in
            guard let card = states[item.card], !card.isSuspended else { return nil }
            return PlannedItem(card: card, isRetry: item.isRetry)
        }
        if plan.count != kept.items.count { try await saveLesson() }
    }

    /// The plan's items as the lesson to keep; nil outside the session.
    private func lesson(items: ArraySlice<PlannedItem>, answered: Int) -> KeptLesson? {
        guard run == .session, let lessonDay else { return nil }
        return KeptLesson(lang: lang, day: lessonDay, runID: runID, answered: answered,
                          items: items.map { LessonItem(card: $0.card.key, isRetry: $0.isRetry) })
    }

    /// Start, or a skipped question: the items left, as they are.
    private func saveLesson() async throws {
        guard let lesson = lesson(items: plan[index...], answered: answered) else { return }
        try await db.saveLesson(lesson)
    }

    /// The words of `lang` in learning with their meanings in the pair: the
    /// questions' words and their first options.
    private func loadWords() async throws {
        enrolled = try await db.wordChoices(lang: lang, meaningsLang: meaningsLang, sourceOrder: sourceOrder)
        words = Dictionary(enrolled.map { ($0.key, $0) }, uniquingKeysWith: { a, _ in a })
    }

    /// The new words this run starts, at most `limit` within the daily limit
    /// (`NewWordPicker`). The checked lists' words picked get their rows and
    /// two new cards now (`introduce`), so they are asked like the others;
    /// if the run is closed before they are answered, they come first next
    /// time.
    private func startNewWords(today: LearnDay, limit: Int = .max) async throws -> [LearnWord] {
        let pick = try await NewWordPicker(db: db, settings: settings)
            .pick(lang: lang, meaningsLang: meaningsLang, sourceOrder: sourceOrder, today: today, limit: limit)
        guard !pick.lists.isEmpty else { return pick.pool }
        try await db.introduce(pick.lists, sourceOrder: sourceOrder, today: today)
        try await loadWords()
        let pool = Dictionary(try await db.newPool(lang: lang, limit: .max).map { ($0.key, $0) },
                              uniquingKeysWith: { a, _ in a })
        return pick.pool + pick.lists.compactMap { pool[$0.key] }
    }

    /// 0408, #432: the Sentences run's plan. Only words with an answer in the
    /// log, never a new word: the due production cards first, then practice. Examples
    /// are read in pages of 50 words until 10 words have a usable sentence:
    /// one that gives a gap and has a hint line. A word without one is
    /// skipped. The sentence is the first of `SentenceOrder`.
    private func planSentences(today: LearnDay) async throws {
        guard let via else { return }
        let due = try await db.dueCards(lang: lang, today: today, kinds: [.production])
        let practice = try await db.practiceCards(lang: lang, kind: .production, limit: .max)
        let cards = SessionPlanner.trainer(kind: .production, due: due, newWords: [], practice: practice, today: today,
                                           count: .max)
        var items: [PlannedItem] = []
        var start = 0
        while start < cards.count, items.count < SessionPlanner.trainerLength {
            let slice = cards[start..<min(start + Self.sentencePage, cards.count)]
                .filter { words[$0.card.key.word] != nil }
            start += Self.sentencePage
            // A gap needs a word the learner met: one with an answer in the log.
            let answered = try await db.answeredWords(lang: lang, words: slice.map(\.card.key.word.word))
            let page = slice.filter { answered.contains($0.card.key.word) }
            let found = try await db.examples(for: page.map(\.card.key.word), limit: 5)
            var usable: [WordKey: [SentenceChoice]] = [:]
            for item in page {
                let key = item.card.key.word
                if let word = words[key], let examples = found[key] {
                    let choices = usableSentences(of: word, in: examples, via: via)
                    if !choices.isEmpty { usable[key] = choices }
                }
            }
            guard !usable.isEmpty else { continue }
            // Ranks and the last sentences are extras: a failed read keeps the build's order.
            let rankKeys = Set(usable.flatMap { key, choices in
                [SentenceOrder.rankKey(key.word, lang: lang)] + choices.flatMap { SentenceOrder.otherKeys(of: $0.example.sentence) }
            })
            let ranks = (try? await db.wordRanks(lang: lang, keys: Array(rankKeys))) ?? [:]
            let last = (try? await db.lastSentences(lang: lang, words: usable.keys.map(\.word),
                                                    exercises: [.gapChoice, .gapTyped])) ?? [:]
            for item in page where items.count < SessionPlanner.trainerLength {
                let key = item.card.key.word
                guard let choices = usable[key] else { continue }
                let order = SentenceOrder.order(choices.map(\.example.sentence),
                                                askedRank: ranks[SentenceOrder.rankKey(key.word, lang: lang)],
                                                ranks: ranks, lastShown: last[key])
                guard let first = order.first, let choice = choices.first(where: { $0.example.sentence.id == first.id })
                else { continue }
                sentences[key] = choice
                items.append(item)
            }
        }
        plan = items
        guard !items.isEmpty else { return }
        let forms = (try? await db.exampleForms(lang: lang, words: enrolled.map(\.key.word))) ?? [:]
        formCandidates = enrolled.compactMap { word in forms[word.key].map { GapOptions.Candidate(word: word, form: $0) } }
    }

    /// The examples of `word` that give a gap and have a hint line, in the
    /// build's order. The hint is the translation by learning's rule; for a
    /// sentence in the pair's via language (English via English), the word's
    /// meaning, as Production shows it. A sentence with neither is not used
    /// (kyukhin, 2026-12-10).
    private func usableSentences(of word: WordChoice, in examples: [ExampleSentence], via: String) -> [SentenceChoice] {
        let forms = examples.compactMap { SentenceGap.split($0)?.answer }
        return examples.compactMap { example in
            guard let gap = SentenceGap.word(example) else { return nil }
            let translation = ExampleText.learningTranslation(for: example, via: via, meanings: meaningsLang)
            let hint: ExampleTranslation
            if let translation {
                hint = translation
            } else if example.lang == via, !word.meaning.isEmpty {
                hint = ExampleTranslation(lang: meaningsLang ?? via, text: word.meaning, author: "")
            } else {
                return nil
            }
            return SentenceChoice(example: ShownExample(sentence: example, translation: translation), gap: gap,
                                  hint: hint, forms: forms)
        }
    }

    /// Grades the option tapped.
    func choose(_ option: Int) async {
        guard feedback == nil, let question, let right = question.rightIndex,
              question.options.indices.contains(option) else { return }
        await answer(option == right ? .right : .wrong, chosen: option, mindTheAccent: false)
    }

    /// Check: grades the typed answer by the answer mode (0408, #442). A first
    /// try that is a slip gives "Almost" and one more try: no sound, no log
    /// row. #473: so does a wrong first try that names another word with the
    /// asked meaning. A right second try is a held answer: the card stays on its rung.
    func check() async {
        // CR #452: one submission at a time. The flag is set before the first await (the slip
        // lookup) and stays set until the answer is written; an Almost result releases it.
        guard feedback == nil, !isSubmitting, let question, question.input == .typed else { return }
        isSubmitting = true
        defer { isSubmitting = false }
        // The text as submitted: the field can change during the lookup.
        let submitted = typed
        let lang = question.word.key.lang
        let grade = gradeTyped(submitted, for: question, isFirstTry: !isSecondTry)
        let forms = AnswerChecker.acceptedForms(expected: question.expected, otherForms: question.otherForms,
                                                lang: lang)
        let keptForms = AnswerChecker.acceptedForms(expected: question.expected, otherForms: question.otherForms,
                                                    lang: lang, keepsArticle: true)
        let verdict = await TypedVerdict.of(grade, submitted: submitted, forms: forms, keptForms: keptForms,
                                            lang: lang) { words, lang in
            if let knownWords = self.knownWords { return try await knownWords(words, lang) }
            return try await self.db.knownWords(words, lang: lang)
        }
        switch verdict {
        case .almost(let line):
            // CR #452: marked against the nearest accepted form, as the wrong-answer line.
            isSecondTry = true
            almost = line
        case .answer(let grade, let typedLine):
            // CR #478: a run closed during a lookup writes nothing: the learner never saw this answer's
            // feedback, and a reopened lesson may have answered meanwhile.
            guard !isLeft else { return }
            // #473: a synonym is never right, and the question gives one more try, as after a slip.
            if !isSecondTry, grade.outcome == .wrong, !grade.mindTheAccent {
                let isSynonym = await namesSynonym(submitted, of: question)
                guard !isLeft else { return }
                if isSynonym {
                    isSecondTry = true
                    synonym = true
                    return
                }
            }
            await answer(grade.outcome, chosen: nil, mindTheAccent: grade.mindTheAccent, otherForm: grade.isOtherForm,
                         typedLine: typedLine, holdsCard: isSecondTry && grade.outcome.isRight)
        }
    }

    /// #473: whether `typed` names a synonym of the question's word (`SynonymRule`): a word
    /// in learning, else a word of the language's lists (`DatabaseService.listWords`), with
    /// its meaning in the pair. #476: in a gap, a form of a synonym names it too: the check
    /// tries the typed word, then each of its dictionary forms (`lemmas`, one read), among
    /// the words in learning, then reads the lists once for all of them. The first synonym
    /// ends it, so a check makes at most two reads. A failed read finds none: the answer is
    /// wrong, as before. `isLeft` is checked after each read: a closed run finds none.
    private func namesSynonym(_ typed: String, of question: Question) async -> Bool {
        let word = question.word
        guard !DistractorPicker.meaningParts(word.meaning).isEmpty else { return false }
        if SynonymRule.isSynonym(typed, of: word, among: enrolled) { return true }
        var names = [typed]
        // Production asks the dictionary form: it gets no dictionary forms (0408, Choices).
        if question.gap != nil {
            let forms = (try? await lemmasRead(typed, lang: word.key.lang)) ?? []
            guard !isLeft else { return false }
            if forms.contains(where: { SynonymRule.isSynonym($0, of: word, among: enrolled) }) { return true }
            names += forms
        }
        let listed = (try? await listWordsRead(names, lang: word.key.lang)) ?? []
        guard !isLeft else { return false }
        return names.contains { SynonymRule.isSynonym($0, of: word, among: listed) }
    }

    private func lemmasRead(_ typed: String, lang: String) async throws -> [String] {
        if let lemmas { return try await lemmas(typed, lang) }
        return try await db.lemmas(of: typed, lang: lang)
    }

    private func listWordsRead(_ names: [String], lang: String) async throws -> [WordChoice] {
        if let listWords { return try await listWords(names, lang) }
        return try await db.listWords(named: names, lang: lang, meaningsLang: meaningsLang, sourceOrder: sourceOrder)
    }

    /// 0408, #442: the retyped text is right by the answer mode.
    var retypeIsRight: Bool {
        guard let question else { return false }
        return gradeTyped(retyped, for: question).outcome.isRight
    }

    /// The one place that grades a typed answer: the checker, against the
    /// question's expected form, in the answer mode the question was built with.
    private func gradeTyped(_ text: String, for question: Question, isFirstTry: Bool = false) -> TypedGrade {
        AnswerChecker.grade(text, expected: question.expected, otherForms: question.otherForms,
                            lang: question.word.key.lang, mode: questionMode, isFirstTry: isFirstTry)
    }

    /// Continue shows (0408, #442): always, unless the answer asks the right
    /// word once and it is not typed yet.
    var canContinue: Bool { !requiresRetype || retypeIsRight }

    /// "Don't know" counts as wrong.
    func dontKnow() async {
        guard feedback == nil, !isSubmitting, question != nil else { return }
        isSubmitting = true
        defer { isSubmitting = false }
        await answer(.wrong, chosen: nil, mindTheAccent: false)
    }

    /// Continue, on the bar or the example sheet: the next question, or the
    /// summary after the last.
    func next() async {
        // Set before the first await: a second Continue during the write
        // would move `index` on again (#368, as #367).
        guard feedback != nil, canContinue, !isAdvancing else { return }
        isAdvancing = true
        defer { isAdvancing = false }
        showsExampleSheet = false
        await pendingWrite?.value
        // #464: a failed write is made again first; the run stays on this question until it works.
        await retryUnwritten()
        guard unwritten == nil else { return }
        index += 1
        await show()
    }

    /// #464: writes the kept answer again, after any retry already running.
    private func retryUnwritten() async {
        await retryQueue.run { [self] in
            guard let failed = unwritten else { return }
            await write(failed.record, today: failed.today, wrongAt: failed.wrongAt, lesson: failed.lesson)
        }
    }

    /// The haptic of an answer; nil when Haptics is off.
    func haptic(for outcome: Outcome) -> SensoryFeedback? {
        player.haptic(for: outcome)
    }

    /// The haptic of "Almost" (0408, #442); nil when Haptics is off.
    func slipHaptic() -> SensoryFeedback? {
        player.slipHaptic()
    }

    /// #331: the run is closed or its screen went: the word stops, and no
    /// later question speaks. #340: so does the sound still playing.
    func leave() {
        let first = !isLeft
        isLeft = true
        speaker.stop()
        player.stop()
        // #464: Close writes a kept answer once more, in the background; Close never waits on it.
        if first {
            closeWrite = Task { [self] in
                await pendingWrite?.value
                await retryUnwritten()
            }
        }
    }

    /// The bar's Example button (0134, #178): the sheet with the question's
    /// examples, once it is answered. Nothing for a word without examples.
    func showExamples() {
        guard let feedback, let question, !sheetExamples.isEmpty else { return }
        exampleSheet = ExampleSheetContent(feedback: feedback, word: question.word, examples: sheetExamples)
        showsExampleSheet = true
    }

    // MARK: Questions

    private func hasMeaning(_ card: CardState) -> Bool {
        !(words[card.key.word]?.meaning.isEmpty ?? true)
    }

    /// Builds and shows the question of `plan[index]`, skipping without a
    /// log row the cards that have none; after the last, the summary.
    private func show() async {
        question = nil
        feedback = nil
        showsExampleSheet = false
        typed = ""
        retyped = ""
        requiresRetype = false
        almost = nil
        synonym = false
        isSecondTry = false
        // A departed run never stops the word of the run after it;
        // `leave()` stopped its own.
        if !isLeft { speaker.stop() }
        spokenWord = ""
        while index < plan.count {
            let card = plan[index].card
            // #424: a card the English lists update deleted is skipped, like a card
            // without a meaning. A failed read shows the question as before.
            if let word = words[card.key.word], !(await cardIsGone(card.key)),
               let built = await build(card, word) {
                // 0408, #432: Sentences shows the sentence itself, so it has no Example button.
                sheetExamples = run == .sentences ? [] : await shownExamples(of: built.word.key)
                question = built
                if run == .session, answered == 0, !isResumed, !isLeft {
                    // #340: a daily lesson's first question plays Lesson
                    // started (Mellstroy's only); its word waits for the
                    // clip's end, so they never overlap. Without a clip,
                    // the word is spoken at once.
                    let shown = index
                    player.play(.lessonStarted) { [weak self] in self?.speakWord(at: shown) }
                } else {
                    speakWord(at: index)
                }
                position = base + index + 1
                total = base + plan.count
                shownAt = clock.now()
                phase = .question
                return
            }
            // Skipped: the cards around it may now be of one word.
            plan.remove(at: index)
            plan = SessionPlanner.separatingWords(plan, from: index)
            do { try await saveLesson() } catch { errorMessage = error.localizedDescription }
        }
        question = nil
        total = base + plan.count
        guard answered > 0 else {
            phase = .empty
            return
        }
        await loadSummary()
        phase = .summary
    }

    /// #424: whether the read finds no card for `key`; false when the read fails.
    private func cardIsGone(_ key: CardKey) async -> Bool {
        guard let states = try? await db.cardStates([key]) else { return false }
        return states[key] == nil
    }

    /// #331: speaks the word of the question shown at `shown`, while it
    /// still waits for its answer and the run is not left.
    private func speakWord(at shown: Int) {
        // 0408, #432: a Sentences question speaks nothing as it appears.
        guard !isLeft, run != .sentences, index == shown, feedback == nil, let question else { return }
        spokenWord = speaker.speak(question)?.text ?? ""
    }

    /// The summary's numbers from this run's log rows (`reviewRows(run:)`),
    /// as Today's come from the day's, and the daily goal.
    private func loadSummary() async {
        do {
            summary = ReviewSummary.of(try await db.reviewRows(run: runID))
            let progress = GoalProgress(answered: try await db.answeredCount(on: clock.today),
                                        goal: settings.learningDailyGoal)
            goalProgress = progress
            var isLesson = false
            if case .session = run { isLesson = true }
            // #340: no end sound once the run is left.
            if !isLeft {
                player.playRunEnd(answeredBefore: answeredBefore, answeredAfter: progress.answered,
                                  goal: progress.goal, isDailyLesson: isLesson)
            }
        } catch {
            summary = summary ?? ReviewSummary()
            errorMessage = error.localizedDescription
        }
    }

    /// The question of `card`: options from the enrolled words first, then,
    /// if they leave a choice short, from the source sample. Every meaning
    /// is in the pair's meanings language.
    private func build(_ card: CardState, _ word: WordChoice) async -> Question? {
        let mode = settings.learningAnswerMode
        questionMode = mode
        if run == .sentences {
            guard let choice = sentences[card.key.word] else { return nil }
            return QuestionBuilder.buildGap(card: card, word: word, example: choice.example, gap: choice.gap,
                                            hint: choice.hint, mode: mode, meaningsLang: meaningsLang,
                                            candidates: formCandidates, forbidden: choice.forms, rng: &rng)
        }
        var question = QuestionBuilder.build(card: card, word: word, candidates: enrolled, mode: mode,
                                             meaningsLang: meaningsLang, rng: &rng)
        if QuestionBuilder.wantsChoice(card, mode: mode),
           (question?.options.count ?? 0) < DistractorPicker.defaultCount + 1 {
            let sample = await sample(for: word)
            if !sample.isEmpty {
                question = QuestionBuilder.build(card: card, word: word, candidates: enrolled + sample, mode: mode,
                                                 meaningsLang: meaningsLang, rng: &rng)
            }
        }
        if question?.input == .typed {
            question?.otherForms = await otherForms(of: word)
        }
        return question
    }

    /// #337, #355: the other forms a typed answer may give for `word`: the
    /// genders of a Greek list word with gender endings (`GenderForms`), from
    /// its tables, else its endings; else the word and the spelling variants
    /// in its endings (`GenderForms.variants`). Read once per run and word,
    /// before the question shows. None for other words. When the read of
    /// the tables fails, the genders are built from the endings, as for a word
    /// without a table (#361, #213 retried first, for a qualifying
    /// `SQLITE_IOERR` failure only; an error before the read wrapper, such as
    /// an unavailable database pool, is not retried): its accent may then be
    /// missing from the feminine and neuter, which Strict grades as an accent
    /// slip.
    private func otherForms(of word: WordChoice) async -> [String] {
        guard GenderForms.endings(word.endings, lang: word.key.lang) != nil else {
            let variants = GenderForms.variants(word.endings, lang: word.key.lang)
            return variants.isEmpty ? [] : [word.term] + variants
        }
        if let known = genders[word.key] { return known }
        let tables = (try? await db.genderTables(of: [word.term] + (word.entry.map { [$0.word] } ?? []))) ?? []
        let forms = GenderForms.forms(of: word.term, endings: word.endings, lang: word.key.lang, tables: tables)
        genders[word.key] = forms
        return forms
    }

    /// 0134, #178: the sheet's examples of `key`, read once per run and
    /// word: up to 3, those with a translation in the via first, each with
    /// its learning translation. None without a via or examples, or when
    /// the read fails: examples are extra.
    private func shownExamples(of key: WordKey) async -> [ShownExample] {
        guard let via else { return [] }
        let all: [ExampleSentence]
        if let cached = examples[key] {
            all = cached
        } else {
            all = (try? await db.examples(for: key, limit: 5)) ?? []
            examples[key] = all
        }
        return ExampleText.forLearning(all, via: via, limit: 3).map {
            ShownExample(sentence: $0, translation: ExampleText.learningTranslation(for: $0, via: via,
                                                                                    meanings: meaningsLang))
        }
    }

    /// The source sample for `word`'s part of speech, read once per run and
    /// source: with a pair, from the pair dictionary that gave its meaning,
    /// else the pair's first; without (Other), from its own source.
    private func sample(for word: WordChoice) async -> [WordChoice] {
        let pos = DistractorPicker.primaryPOS(word.partOfSpeech)
        let source = meaningsLang == nil ? word.entry?.source : word.meaningSource
        let key = (source ?? "") + "|" + pos
        if let cached = samples[key] { return cached }
        let sample = (try? await db.distractorSample(lang: lang, meaningsLang: meaningsLang, source: source,
                                                     sourceOrder: sourceOrder, pos: pos,
                                                     near: word.entry?.word ?? word.term, seed: rng.next())) ?? []
        samples[key] = sample
        return sample
    }

    // MARK: Answers

    /// Grades at once (the feedback bar, the sound; the view plays the
    /// haptic), then writes the answer, on the learning day of this moment,
    /// and requeues a wrong card. A run across 4 AM writes each answer on
    /// its own day; its plan stays.
    private func answer(_ outcome: Outcome, chosen: Int?, mindTheAccent: Bool, otherForm: Bool = false,
                        typedLine: TypedDiff.Line? = nil, holdsCard: Bool = false) async {
        guard let question else { return }
        almost = nil
        synonym = false
        let today = clock.today
        var chosenOption: ChosenOption?
        if !outcome.isRight, let chosen, question.options.indices.contains(chosen) {
            let option = question.options[chosen]
            chosenOption = ChosenOption(text: option.text, counterpart: option.counterpart)
        }
        feedback = AnswerFeedback(outcome: outcome, chosenIndex: chosen, mindTheAccent: mindTheAccent,
                                  rightAnswer: question.rightAnswer, chosen: chosenOption,
                                  rightEndings: question.rightEndings, showsRightAnswer: otherForm,
                                  typedLine: typedLine)
        // 0408, #442: after a wrong typed answer or "Don't know", the setting asks the right word once.
        requiresRetype = !outcome.isRight && question.input == .typed && questionMode != .choice
            && settings.learningRetype
        // CR #478: the run closed during a lookup (a slip's or a synonym's): the answer is written, with no sound.
        if !isLeft { player.play(outcome) }
        // 0134, #178: a new word's first question opens its examples.
        if run != .sentences, question.isNew, introducedWords.insert(question.word.key).inserted {
            showExamples()
        }
        let durationMs = min(max(Int(clock.now().timeIntervalSince(shownAt) * 1000), 0), ReviewSummary.durationCapMs)
        answered += 1
        var record = AnswerRecord(card: question.card.key, exercise: question.exercise, mode: run.mode,
                                  runID: runID, outcome: outcome, durationMs: durationMs)
        record.holdsCard = holdsCard
        // 0408, #432: a Sentences answer is logged on the production card with the sentence's id; the card
        // does not move, right or wrong, and a wrong word is not asked again.
        let isSentence = run == .sentences
        if isSentence {
            record.holdsCard = true
            record.detail = question.example.map { String($0.sentence.id) }
        }
        let requeues = !outcome.isRight && !isSentence
        let at = index
        // #296: the items left after this answer, as the plan will hold them.
        var left = plan
        if requeues {
            let next = FixedLadder().next(question.card, outcome: outcome, today: today)
            left = SessionPlanner.separatingWords(SessionPlanner.requeue(plan, wrongAt: at, card: next), from: at + 1)
        }
        let kept = lesson(items: left[(at + 1)...], answered: answered)
        let write = Task { await self.write(record, today: today, wrongAt: requeues ? at : nil, lesson: kept) }
        pendingWrite = write
        await write.value
    }

    /// Writes the answer with the daily goal in force (E10's `learn_day`),
    /// and requeues a wrong card at the end, apart from its word's other card.
    private func write(_ record: AnswerRecord, today: LearnDay, wrongAt index: Int?, lesson: KeptLesson?) async {
        #if DEBUG
        await writeGate?()
        #endif
        do {
            let card = try await db.recordAnswer(record, today: today, goal: settings.learningDailyGoal, lesson: lesson)
            await reminder?.answerRecorded(today: today)
            if let index {
                plan = SessionPlanner.separatingWords(SessionPlanner.requeue(plan, wrongAt: index, card: card),
                                                      from: index + 1)
                total = base + plan.count
            }
            unwritten = nil
            errorMessage = nil
        } catch {
            unwritten = UnwrittenAnswer(record: record, today: today, wrongAt: index, lesson: lesson)
            errorMessage = error.localizedDescription
        }
    }
}

/// #464: an answer whose write failed, with what the write needs again.
struct UnwrittenAnswer {
    let record: AnswerRecord
    let today: LearnDay
    var wrongAt: Int?
    var lesson: KeptLesson?

    init(record: AnswerRecord, today: LearnDay, wrongAt: Int? = nil, lesson: KeptLesson? = nil) {
        self.record = record
        self.today = today
        self.wrongAt = wrongAt
        self.lesson = lesson
    }
}

/// #464: one retry of an unwritten answer at a time. Continue and Close both
/// write a kept answer again; the second waits for the first, then writes only
/// what is still not written, so one answer is never written by two at once.
@MainActor
final class RetryQueue {
    private var active: Task<Void, Never>?

    func run(_ body: @escaping @MainActor () async -> Void) async {
        while let active { await active.value }
        let task = Task { [self] in
            await body()
            active = nil
        }
        active = task
        await task.value
    }
}

// MARK: - Dictation (0408, #443)

/// Runs the Dictation trainer (0408, "#443: the Dictation trainer"): 10
/// example sentences, each of another word with an answer, spoken by the
/// language's voice. The learner types what they hear; the grader marks each
/// word (`DictationGrader`). Each sentence is one held answer on the word's
/// recognition card (`dictation`): it counts toward the daily goal, and no
/// card moves. A wrong sentence is not asked again.
@MainActor
final class DictationRunViewModel: ObservableObject {
    typealias Phase = ExerciseRunViewModel.Phase

    /// A sentence of the run: the word's recognition card and its example
    /// with the translation by learning's rule, nil when there is none.
    struct Item: Hashable {
        let card: CardState
        let example: ShownExample
    }

    @Published private(set) var phase: Phase = .loading
    @Published private(set) var item: Item?
    /// Set the moment an answer is graded; nil while a sentence waits.
    @Published private(set) var feedback: AnswerFeedback?
    /// The typed answer.
    @Published var typed = ""
    /// "Almost": the first try was slips only; the sentence waits for a second try.
    @Published private(set) var almost: TypedDiff.Line?
    /// The sentence shown, from 1, and the plan's length.
    @Published private(set) var position = 0
    @Published private(set) var total = 0
    /// Answers so far: the progress bar's value.
    @Published private(set) var answered = 0
    @Published private(set) var summary: ReviewSummary?
    @Published private(set) var goalProgress: GoalProgress?
    @Published var errorMessage: String?
    /// The sentence's plays of this question at the normal rate (as it
    /// appeared and on Replay) and on Slower: the buttons' values, for UI tests.
    @Published private(set) var plays = 0
    @Published private(set) var slowerPlays = 0

    let lang: String
    let meaningsLang: String?
    /// `-learningAnswerHints`: the sentence as `exercise_expected`.
    let answerHints: Bool
    private(set) var runID = UUID()

    private let db: DatabaseService
    private let settings: SettingsService
    private let languages: LearningLanguageService
    private let clock: LearningClock
    private let player: FeedbackPlayer
    /// Where the sentence is spoken: the system voice, nothing in tests and
    /// with `-muteSounds`, a recorder in unit tests.
    private let sink: any WordSpeechSink
    private let voiceOverRunning: @MainActor () -> Bool
    /// The answer that reaches today's goal cancels today's reminder (#162).
    private let reminder: LearningReminder?
    /// The read of the real words of a slip; tests replace it.
    var knownWords: (([String], String) async throws -> Set<String>)?
    private var plan: [Item] = []
    private var index = 0
    /// The answer mode the sentence was shown with.
    private var questionMode = AnswerMode.lenient
    private var isSecondTry = false
    private var isSubmitting = false
    private var isAdvancing = false
    private var isStarted = false
    private var isLeft = false
    private var shownAt = Date()
    private var answeredBefore = 0
    private var pendingWrite: Task<Void, Never>?
    /// #464: the answer whose write failed. Continue writes it again and waits for it.
    private var unwritten: UnwrittenAnswer?
    #if DEBUG
    /// Test seam (#464): every write of an answer waits here first.
    var writeGate: (() async -> Void)?
    #endif
    /// #464: Close's one more write of `unwritten`.
    private(set) var closeWrite: Task<Void, Never>?
    /// #464: Continue and Close write `unwritten` one after the other.
    private let retryQueue = RetryQueue()

    /// Examples are read in pages of this many words, until 10 sentences are found.
    private static let page = 50

    init(lang: String, meaningsLang: String?, db: DatabaseService = .shared, settings: SettingsService = .shared,
         languages: LearningLanguageService? = nil, clock: LearningClock = LearningClock(),
         player: FeedbackPlayer? = nil, reminder: LearningReminder? = nil, sink: (any WordSpeechSink)? = nil,
         voiceOverRunning: @escaping @MainActor () -> Bool = { UIAccessibility.isVoiceOverRunning },
         answerHints: Bool = LearningLaunchOptions.answerHints) {
        self.lang = lang
        self.meaningsLang = meaningsLang
        self.db = db
        self.settings = settings
        self.languages = languages ?? .shared
        self.clock = clock
        self.player = player ?? .shared
        // As in `ExerciseRunViewModel`: the app's reminder on the app's settings.
        self.reminder = reminder ?? (settings === SettingsService.shared ? .shared : nil)
        self.sink = sink ?? (FeedbackPlayer.isMuted ? SilentWordSpeechSink() : SystemWordSpeechSink())
        self.voiceOverRunning = voiceOverRunning
        self.answerHints = answerHints
    }

    /// The sentence shown.
    var sentence: ExampleSentence? { item?.example.sentence }

    /// Plans the run and shows its first sentence.
    func start() async {
        guard !isStarted else { return }
        isStarted = true
        answeredBefore = (try? await db.answeredCount(on: clock.today)) ?? 0
        do {
            try await planSentences(today: clock.today)
        } catch {
            errorMessage = error.localizedDescription
        }
        await show()
    }

    /// The plan: the words of `lang` with an answer in the log, never a new
    /// word; the due recognition cards first, then practice. For each word,
    /// the first usable sentence (`DictationSentence`) in the Sentences
    /// order (`SentenceOrder`), without the sentence of its last Dictation
    /// answer while another is usable, and without a sentence already in the
    /// run. A word without one is skipped. Examples are read in pages of 50
    /// words until 10 sentences are found.
    private func planSentences(today: LearnDay) async throws {
        let via = (try? await languages.pair(for: lang))?.via ?? meaningsLang
        let due = try await db.dueCards(lang: lang, today: today, kinds: [.recognition])
        let practice = try await db.practiceCards(lang: lang, kind: .recognition, limit: .max)
        let cards = SessionPlanner.trainer(kind: .recognition, due: due, newWords: [], practice: practice, today: today,
                                           count: .max)
        var items: [Item] = []
        var taken: Set<Int64> = []
        var start = 0
        while start < cards.count, items.count < SessionPlanner.trainerLength {
            let slice = Array(cards[start..<min(start + Self.page, cards.count)])
            start += Self.page
            let answered = try await db.answeredWords(lang: lang, words: slice.map(\.card.key.word.word))
            let page = slice.filter { answered.contains($0.card.key.word) }
            guard !page.isEmpty else { continue }
            let found = try await db.examples(for: page.map(\.card.key.word), limit: 5)
            var usable: [WordKey: [ExampleSentence]] = [:]
            for item in page {
                let key = item.card.key.word
                let sentences = (found[key] ?? []).filter { DictationSentence.isUsable($0.text, lang: lang) }
                if !sentences.isEmpty { usable[key] = sentences }
            }
            guard !usable.isEmpty else { continue }
            // Ranks and the last sentences are extras: a failed read keeps the build's order.
            let rankKeys = Set(usable.flatMap { key, sentences in
                [SentenceOrder.rankKey(key.word, lang: lang)] + sentences.flatMap { SentenceOrder.otherKeys(of: $0) }
            })
            let ranks = (try? await db.wordRanks(lang: lang, keys: Array(rankKeys))) ?? [:]
            let last = (try? await db.lastSentences(lang: lang, words: usable.keys.map(\.word),
                                                    exercises: [.dictation])) ?? [:]
            for item in page where items.count < SessionPlanner.trainerLength {
                let key = item.card.key.word
                guard let sentences = usable[key] else { continue }
                let order = SentenceOrder.order(sentences, askedRank: ranks[SentenceOrder.rankKey(key.word, lang: lang)],
                                                ranks: ranks, lastShown: last[key])
                guard let sentence = order.first(where: { !taken.contains($0.id) }) else { continue }
                taken.insert(sentence.id)
                let translation = via.flatMap {
                    ExampleText.learningTranslation(for: sentence, via: $0, meanings: meaningsLang)
                }
                items.append(Item(card: item.card, example: ShownExample(sentence: sentence, translation: translation)))
            }
        }
        plan = items
    }

    // MARK: Speech

    /// Replay: the sentence again, at 0.85 times the default rate.
    func replay() {
        speak(slower: false)
    }

    /// Slower: the sentence at 0.6 times the default rate.
    func playSlower() {
        speak(slower: true)
    }

    /// The sentence in its language's voice. Speak words does not apply.
    private func speak(slower: Bool) {
        guard !isLeft, let sentence, let voice = SpeechService.voiceLanguages[lang] else { return }
        sink.speak(SpeechTarget(text: sentence.text, language: voice, rate: DictationSpeech.rate(slower: slower)))
        if slower { slowerPlays += 1 } else { plays += 1 }
    }

    // MARK: Answers

    /// Check: grades the typed sentence word by word, in the answer mode the
    /// sentence was shown with. A first try whose words that are not right
    /// are all slips or (Lenient) accent words, with a slip among them and
    /// none missing or extra, gets "Almost" and one more try,
    /// unless the store knows a typed slip as a real word (a failed read
    /// counts as real). The second try has no slips.
    func check() async {
        guard feedback == nil, !isSubmitting, let sentence else { return }
        isSubmitting = true
        defer { isSubmitting = false }
        // The text as submitted: the field can change during the lookup.
        let submitted = typed
        let grade = DictationGrader.grade(submitted, sentence: sentence.text, lang: lang, mode: questionMode,
                                          isFirstTry: !isSecondTry)
        if grade.mayBeAlmost {
            let known = try? await knownWordsRead(grade.slipWords)
            if let known, known.isEmpty {
                isSecondTry = true
                almost = grade.almostLine
                return
            }
        }
        await answer(grade)
    }

    /// "Don't know" is wrong; the sentence shows with no marks.
    func dontKnow() async {
        guard feedback == nil, !isSubmitting, let sentence else { return }
        isSubmitting = true
        defer { isSubmitting = false }
        await answer(DictationGrader.dontKnow(sentence: sentence.text, lang: lang, mode: questionMode))
    }

    /// Continue: the next sentence, or the summary after the last.
    func next() async {
        guard feedback != nil, !isAdvancing else { return }
        isAdvancing = true
        defer { isAdvancing = false }
        await pendingWrite?.value
        // #464: a failed write is made again first; the run stays on this sentence until it works.
        await retryUnwritten()
        guard unwritten == nil else { return }
        index += 1
        await show()
    }

    /// #464: writes the kept answer again, after any retry already running.
    private func retryUnwritten() async {
        await retryQueue.run { [self] in
            guard let failed = unwritten else { return }
            await write(failed.record, today: failed.today)
        }
    }

    /// The haptic of an answer; nil when Haptics is off.
    func haptic(for outcome: Outcome) -> SensoryFeedback? {
        player.haptic(for: outcome)
    }

    /// The haptic of "Almost"; nil when Haptics is off.
    func slipHaptic() -> SensoryFeedback? {
        player.slipHaptic()
    }

    /// The run is closed or its screen went: the sentence and the sound stop.
    func leave() {
        let first = !isLeft
        isLeft = true
        sink.stop()
        player.stop()
        // #464: Close writes a kept answer once more, in the background; Close never waits on it.
        if first {
            closeWrite = Task { [self] in
                await pendingWrite?.value
                await retryUnwritten()
            }
        }
    }

    private func knownWordsRead(_ words: [String]) async throws -> Set<String> {
        if let knownWords { return try await knownWords(words, lang) }
        return try await db.knownWords(words, lang: lang)
    }

    /// Shows the result at once (the bar, the sound; the view plays the
    /// haptic), then writes one held row on the recognition card with the
    /// sentence's id, on the learning day of this moment.
    private func answer(_ grade: DictationGrader.Grade) async {
        guard let item else { return }
        almost = nil
        let today = clock.today
        // The sentence shows after every answer, a right one too.
        feedback = AnswerFeedback(outcome: grade.outcome, chosenIndex: nil, mindTheAccent: grade.mindTheAccent,
                                  rightAnswer: item.example.sentence.text, showsRightAnswer: true, dictation: grade)
        // No sound once the run is closed (a slip lookup can end after it); the answer is still written.
        if !isLeft { player.play(grade.outcome) }
        let durationMs = min(max(Int(clock.now().timeIntervalSince(shownAt) * 1000), 0), ReviewSummary.durationCapMs)
        answered += 1
        var record = AnswerRecord(card: item.card.key, exercise: .dictation, mode: .trainer, runID: runID,
                                  outcome: grade.outcome, durationMs: durationMs, detail: String(item.example.sentence.id))
        record.holdsCard = true
        let write = Task { await self.write(record, today: today) }
        pendingWrite = write
        await write.value
    }

    private func write(_ record: AnswerRecord, today: LearnDay) async {
        #if DEBUG
        await writeGate?()
        #endif
        do {
            _ = try await db.recordAnswer(record, today: today, goal: settings.learningDailyGoal)
            await reminder?.answerRecorded(today: today)
            unwritten = nil
            errorMessage = nil
        } catch {
            unwritten = UnwrittenAnswer(record: record, today: today)
            errorMessage = error.localizedDescription
        }
    }

    // MARK: Sentences

    /// Shows `plan[index]` and plays it, unless VoiceOver runs (then it
    /// plays only on Replay); a card that is gone (#424) is skipped. After
    /// the last, the summary.
    private func show() async {
        item = nil
        feedback = nil
        typed = ""
        almost = nil
        isSecondTry = false
        plays = 0
        slowerPlays = 0
        if !isLeft { sink.stop() }
        while index < plan.count {
            let next = plan[index]
            if await cardIsGone(next.card.key) {
                plan.remove(at: index)
                continue
            }
            questionMode = settings.learningAnswerMode
            item = next
            position = index + 1
            total = plan.count
            shownAt = clock.now()
            phase = .question
            if !voiceOverRunning() { speak(slower: false) }
            return
        }
        total = plan.count
        guard answered > 0 else {
            phase = .empty
            return
        }
        await loadSummary()
        phase = .summary
    }

    /// #424: whether the read finds no card for `key`; false when the read fails.
    private func cardIsGone(_ key: CardKey) async -> Bool {
        guard let states = try? await db.cardStates([key]) else { return false }
        return states[key] == nil
    }

    private func loadSummary() async {
        do {
            summary = ReviewSummary.of(try await db.reviewRows(run: runID))
            let progress = GoalProgress(answered: try await db.answeredCount(on: clock.today),
                                        goal: settings.learningDailyGoal)
            goalProgress = progress
            if !isLeft {
                player.playRunEnd(answeredBefore: answeredBefore, answeredAfter: progress.answered,
                                  goal: progress.goal, isDailyLesson: false)
            }
        } catch {
            summary = summary ?? ReviewSummary()
            errorMessage = error.localizedDescription
        }
    }
}

// MARK: - Conjugation drill (0132, #168)

/// The Conjugation screen (0132, "Screens"): the checked Greek lists' verbs,
/// "Tenses up to", the tenses of that level with their accuracy over the
/// last 30 days, and Start. Without a usable Greek pack it offers the
/// download; without a checked Greek list, "Choose lists". The pool is read
/// once per set of checked lists while the screen is open; "Tenses up to"
/// recounts the same pool.
@MainActor
final class ConjugationDrillViewModel: ObservableObject {
    enum State: Equatable {
        case loading
        /// No usable Greek pack (0237): "Download Greek to practise conjugation."
        case needsGreek
        /// No built-in Greek list checked: "Choose lists".
        case noLists
        case ready
    }

    @Published private(set) var state = State.loading
    /// The checked built-in Greek lists, in level order.
    @Published private(set) var lists: [WordListID] = []
    /// The pool's verbs with a question at the tense level.
    @Published private(set) var verbCount = 0
    /// "Tenses up to": the stored value, never below the highest checked list.
    @Published private(set) var level = DrillLevel.a1
    /// The segments: the highest checked list's level up to B2.
    @Published private(set) var offeredLevels: [DrillLevel] = []
    /// The last 30 days, both voices of a tense together.
    @Published private(set) var accuracy: [ConjugationTense: Tally] = [:]
    @Published var errorMessage: String?

    /// The checked lists' verbs, in pool order (list, then frequency).
    private(set) var pool: [DrillVerb] = []
    /// The meanings language of Greek's pair: the verbs' translations.
    private(set) var meaningsLang = "eng"
    /// The lists `pool` was read for (with `meaningsLang`).
    private var poolLists: [WordListID]?

    private let db: DatabaseService
    private let settings: SettingsService
    private let languages: LearningLanguageService
    private let clock: LearningClock
    private let isGreekUsable: () async -> Bool
    private let installGreek: () async throws -> Void

    /// `isGreekUsable` and `installGreek`: 0237's `PackService.installedPacks()`
    /// and `install(.ell)` unless a test passes its own.
    init(db: DatabaseService = .shared, settings: SettingsService = .shared, languages: LearningLanguageService? = nil,
         clock: LearningClock = LearningClock(), isGreekUsable: (() async -> Bool)? = nil,
         installGreek: (() async throws -> Void)? = nil) {
        self.db = db
        self.settings = settings
        self.languages = languages ?? .shared
        self.clock = clock
        self.isGreekUsable = isGreekUsable ?? {
            await PackService.shared.installedPacks().contains { $0.id == .ell && $0.usable }
        }
        self.installGreek = installGreek ?? { try await PackService.shared.install(.ell) }
    }

    /// The tenses of the level, in the tables' order.
    var tenses: [ConjugationTense] { level.tenses }

    /// Reads the pack, the checked lists (again on every appearance, so a
    /// list checked on New words from shows at once), the pool when they or
    /// the meanings language changed, the level and the accuracy.
    func load() async {
        do {
            guard await isGreekUsable() else {
                state = .needsGreek
                pool = []
                poolLists = nil
                return
            }
            let checked = settings.learningListIDs
            let greek = DrillScope.greekLists(checked: checked)
            lists = greek
            guard !greek.isEmpty else {
                state = .noLists
                return
            }
            // The verbs' translations are in the meanings language of
            // Greek's pair, which Settings can change while the screen is open.
            let lang = try await languages.pair(for: ConjugationPlanner.lang)?.meaningsLang ?? "eng"
            if poolLists != greek || lang != meaningsLang {
                // The language is kept only once the read succeeded, so a failed
                // read is tried again on the next load.
                pool = try await db.drillVerbs(lists: greek, meaningsLang: lang)
                meaningsLang = lang
                poolLists = greek
            }
            offeredLevels = DrillScope.offeredLevels(checked: checked)
            level = DrillScope.tenseLevel(checked: checked, stored: settings.learningDrillTenses)
            recount()
            let since = DailySeries.start(today: clock.today)
            accuracy = Self.byTense(try await db.tenseAccuracy(since: since, lang: ConjugationPlanner.lang))
            state = .ready
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// "Tenses up to": remembered (`learning_drill_tenses`), and the same
    /// pool recounted.
    func setLevel(_ level: DrillLevel) {
        guard offeredLevels.contains(level), level != self.level else { return }
        settings.learningDrillTenses = level
        self.level = level
        recount()
    }

    /// Download: installs the Greek pack (0237), whose progress
    /// `PackStatusModel` shows, then reads the screen again.
    func download() async {
        do {
            try await installGreek()
        } catch {
            // The pack's row state shows why (`PackState.failed`).
        }
        await load()
    }

    private func recount() {
        verbCount = pool.filter { ConjugationQuestionBuilder.hasQuestion(verb: $0, level: level) }.count
    }

    /// E10's tallies by tense raw value, by `ConjugationTense`.
    nonisolated static func byTense(_ tallies: [String: Tally]) -> [ConjugationTense: Tally] {
        var result: [ConjugationTense: Tally] = [:]
        for (tense, tally) in tallies {
            if let tense = ConjugationTense(rawValue: tense) { result[tense] = tally }
        }
        return result
    }
}

/// Runs a conjugation drill (0132, "Screens"): the session of the checked
/// lists' verbs, or Practise on one verb. It plans with `ConjugationPlanner`
/// over Greek's conjugation cards and E10's tense accuracy, builds each
/// question just before it shows with the run's generator, writes each
/// answer at once with `recordAnswer` (so closing keeps what was answered)
/// and applies the retry with the run's real length. Its summary is E4's
/// over the run's log rows, with the run by tense.
@MainActor
final class ConjugationRunViewModel: ObservableObject {
    enum Mode {
        /// The drill: the checked lists' verbs at the tense level.
        case session(pool: [DrillVerb], level: DrillLevel)
        /// Practise on one verb, from `level` up to its first level with a question.
        case verb(DrillVerb, level: DrillLevel)
        /// Practise on a grammar topic (0133, #172): the drill of `pool` at
        /// `level`, asking only `tenses`, each in the verb's main voice.
        case tenses(Set<ConjugationTense>, pool: [DrillVerb], level: DrillLevel)
    }

    typealias Phase = ExerciseRunViewModel.Phase

    @Published private(set) var phase: Phase = .loading
    @Published private(set) var question: ConjugationQuestion?
    /// Set the moment an answer is graded; nil while a question waits.
    @Published private(set) var feedback: AnswerFeedback?
    /// The question shown, from 1, and the plan's length.
    @Published private(set) var position = 0
    @Published private(set) var total = 0
    /// Answers so far: the progress bar's value.
    @Published private(set) var answered = 0
    /// The summary's numbers, from this run's log rows; nil until the end.
    @Published private(set) var summary: ReviewSummary?
    /// This run by tense, in the tables' order: "Aorist · 4 of 5".
    @Published private(set) var tenseScores: [(tense: String, tally: Tally)] = []
    /// The daily goal at the end of the run; nil until then.
    @Published private(set) var goalProgress: GoalProgress?
    /// 0133, #174: the grammar topic of the question's tense for its verb,
    /// which Rule opens after the answer; nil for a tense without a topic.
    /// A passive facet has one only for a verb with passive forms only.
    @Published private(set) var ruleTopic: GrammarTopicSummary?
    @Published var errorMessage: String?
    /// #331: the verb the question spoke as it appeared; empty for none.
    /// The verb's accessibility value, for UI tests.
    @Published private(set) var spokenWord = ""
    /// #364: the asked cell's sentence for the answer panel, set before the
    /// question shows and the same after a right and a wrong choice; nil for
    /// a cell without one.
    @Published private(set) var example: ShownExample?
    /// 0408, #408: the typed answer of a typed question.
    @Published var typed = ""
    /// 0408, #408 (as #442): "Almost": the first try was a slip. The typed answer with the
    /// places that differ; the question waits for a second try.
    @Published private(set) var almost: TypedDiff.Line?
    /// The text of "Type the right answer once to go on."
    @Published var retyped = ""
    /// The answer was wrong and the setting asks the right form once; Continue waits (`canContinue`).
    @Published private(set) var requiresRetype = false

    let mode: Mode
    /// The meanings language of Greek's pair: the translation's voice.
    let meaningsLang: String
    /// Questions in the run: 15, or `-drillLength`.
    let length: Int
    /// `-learningAnswerHints`.
    let answerHints: Bool
    /// One per run: its log rows.
    let runID = UUID()

    private let db: DatabaseService
    private let settings: SettingsService
    private let languages: LearningLanguageService
    private let clock: LearningClock
    private let player: FeedbackPlayer
    /// #331: speaks each question's verb as it appears.
    private let speaker: QuestionSpeaker
    /// The run's screen went: no verb is spoken any more.
    private var isLeft = false
    /// The answer that reaches today's goal cancels today's reminder (#162).
    private let reminder: LearningReminder?
    private var rng: SplitMix64
    private(set) var plan: [DrillItem] = []
    private var index = 0
    private var shownAt = Date()
    /// When the ⓘ popover opened (#329); nil while it is closed.
    private var tenseInfoOpenedAt: Date?
    private var pendingWrite: Task<Void, Never>?
    /// A Continue is moving on: a second tap before `show()` ends is ignored.
    #if DEBUG
    /// Test seam (#368): the answer's write waits here first, so a test can
    /// hold it open while two Continue calls start.
    var writeGate: (() async -> Void)?
    #endif
    /// #464: the answer whose write failed. Continue writes it again and waits for it.
    private var unwritten: UnwrittenAnswer?
    /// #464: Close's one more write of `unwritten`.
    private(set) var closeWrite: Task<Void, Never>?
    /// #464: Continue and Close write `unwritten` one after the other.
    private let retryQueue = RetryQueue()
    private var isAdvancing = false
    private var isStarted = false
    private var answeredBefore = 0
    /// The answer mode the current question was built with (0408, #408).
    private var questionMode = AnswerMode.lenient
    /// A slip gave the question its second try.
    private var isSecondTry = false
    /// A typed answer is being graded or written (as CR #452): a second Check or "Don't know" waits out.
    private var isSubmitting = false
    /// The read of the real words of a slip; tests replace it to hold the lookup.
    var knownWords: (([String], String) async throws -> Set<String>)?
    /// Greek's grammar topics and links, read once per run (#174).
    private var grammarTopics: [GrammarTopicSummary] = []
    private var grammarLinks: [GrammarLink] = []
    /// Greek's via, read once per run (#364): the example's translation.
    private var via: String?
    /// DEBUG `-drillPlan` (#364).
    private let debugPlan: [String]?
    /// DEBUG `-drillGaps` (0408, #413): a gap question on any rung.
    private let forcesGaps: Bool

    init(mode: Mode, meaningsLang: String = "eng", db: DatabaseService = .shared, settings: SettingsService = .shared,
         languages: LearningLanguageService? = nil, clock: LearningClock = LearningClock(),
         player: FeedbackPlayer? = nil, reminder: LearningReminder? = nil, speaker: QuestionSpeaker? = nil,
         seed: UInt64? = LearningLaunchOptions.seed, answerHints: Bool = LearningLaunchOptions.answerHints,
         length: Int? = LearningLaunchOptions.drillLength, debugPlan: [String]? = LearningLaunchOptions.drillPlan,
         forcesGaps: Bool = LearningLaunchOptions.drillGaps) {
        self.mode = mode
        self.meaningsLang = meaningsLang
        self.debugPlan = debugPlan
        self.forcesGaps = forcesGaps
        self.db = db
        self.settings = settings
        self.languages = languages ?? .shared
        self.clock = clock
        self.player = player ?? .shared
        self.speaker = speaker ?? .shared
        // As in `ExerciseRunViewModel`: the app's reminder on the app's settings.
        self.reminder = reminder ?? (settings === SettingsService.shared ? .shared : nil)
        self.rng = SplitMix64(seed: seed ?? UInt64.random(in: .min ... .max))
        self.answerHints = answerHints
        self.length = max(length ?? ConjugationPlanner.length, 1)
    }

    /// Plans the run and shows its first question.
    func start() async {
        guard !isStarted else { return }
        isStarted = true
        answeredBefore = (try? await db.answeredCount(on: clock.today)) ?? 0
        do {
            let today = clock.today
            let cards = try await db.cards(lang: ConjugationPlanner.lang, kinds: [.conjugation])
            let accuracy = ConjugationDrillViewModel.byTense(
                try await db.tenseAccuracy(since: DailySeries.start(today: today), lang: ConjugationPlanner.lang))
            switch mode {
            case let .session(pool, level):
                plan = ConjugationPlanner.session(pool: pool, level: level, cards: cards, accuracy: accuracy,
                                                  today: today, length: length, rng: &rng)
            case let .verb(verb, level):
                plan = ConjugationPlanner.verbRun(verb: verb, level: level, cards: cards, accuracy: accuracy,
                                                  today: today, length: length, rng: &rng)
            case let .tenses(tenses, pool, level):
                plan = ConjugationPlanner.session(pool: pool, level: level, tenses: tenses, cards: cards,
                                                  accuracy: accuracy, today: today, length: length, rng: &rng)
            }
            if let debugPlan { plan = Self.plan(of: debugPlan, mode: mode) }
        } catch {
            errorMessage = error.localizedDescription
        }
        await loadGrammar()
        via = (try? await languages.explanationLanguage(of: ConjugationPlanner.lang)) ?? "eng"
        await show()
    }

    /// DEBUG `-drillPlan` (#364): the cells of `keys` in order, as new items
    /// at B2 (so any drillable cell builds); a key whose verb is not the
    /// run's (Practise) or not in the pool, or that is no key, is skipped.
    private static func plan(of keys: [String], mode: Mode) -> [DrillItem] {
        let verbs: [DrillVerb]
        switch mode {
        case let .session(pool, _), let .tenses(_, pool, _): verbs = pool
        case let .verb(verb, _): verbs = [verb]
        }
        return keys.compactMap { key in
            guard let cell = DrillExampleKey.parse(key),
                  let verb = verbs.first(where: { $0.word == cell.word }) else { return nil }
            return DrillItem(verb: verb, facet: cell.facet, person: cell.person, level: .b2, origin: .new)
        }
    }

    /// The asked cell's first sentence with its translation in Greek's via
    /// (0132, #364). Examples are extra: a failed read, or none, gives nil.
    private func loadExample(of item: DrillItem) async -> ShownExample? {
        // Not through `WordKey`, which lowercases A-Z: the key has capitals.
        let key = DrillExampleKey.word(verb: item.verb, facet: item.facet, person: item.person)
        guard let sentence = (try? await db.examples(lang: ConjugationPlanner.lang, word: key, limit: 1))?.first else {
            return nil
        }
        return ShownExample(sentence: sentence,
                            translation: ExampleText.learningTranslation(for: sentence, via: via ?? "eng",
                                                                         meanings: meaningsLang))
    }

    /// Greek's grammar links and topics, titled in its explanation
    /// language, for each question's Rule (0133, #174). Grammar is extra: a
    /// failed read, or no Greek pack, leaves the run without Rule.
    private func loadGrammar() async {
        let lang = ConjugationPlanner.lang
        do {
            let links = try await db.grammarLinks(lang: lang)
            guard !links.isEmpty else { return }
            grammarTopics = try await db.grammarTopics(lang: lang,
                                                       explainLang: try await languages.explanationLanguage(of: lang))
            grammarLinks = links
        } catch {
            grammarTopics = []
            grammarLinks = []
        }
    }

    /// Grades the option tapped at once (the feedback bar, the sound; the
    /// view plays the haptic), then writes the answer on the learning day of
    /// this moment. A wrong answer comes back once (`afterWrong`, with this
    /// run's length): in a full run in place of a later new or practice
    /// item, in a shorter one at the end.
    func choose(_ option: Int) async {
        guard feedback == nil, let question, question.input == .choice, question.options.indices.contains(option),
              plan.indices.contains(index) else { return }
        let outcome: Outcome = option == question.rightIndex ? .right : .wrong
        var chosenOption: ChosenOption?
        if !outcome.isRight, question.optionSlots.indices.contains(option) {
            let slot = question.optionSlots[option]
            chosenOption = ChosenOption(text: question.options[option], counterpart: "", slot: slot,
                                        showsVoice: question.showsVoice(of: slot))
        }
        await answer(AnswerFeedback(outcome: outcome, chosenIndex: option, mindTheAccent: false,
                                    rightAnswer: question.rightAnswer, chosen: chosenOption))
    }

    /// Check (0408, #408): grades the typed answer by the answer mode, against every form of
    /// the asked cell. A first try that is a slip gives "Almost" and one more try: no sound, no
    /// log row. A right second try is a held answer: the card stays on its rung. As in
    /// Production, one submission at a time, and the typed line comes from the submitted text.
    func check() async {
        guard feedback == nil, !isSubmitting, let question, question.input == .typed,
              plan.indices.contains(index) else { return }
        isSubmitting = true
        defer { isSubmitting = false }
        let submitted = typed
        let grade = question.grade(submitted, mode: questionMode, isFirstTry: !isSecondTry)
        let lang = ConjugationPlanner.lang
        switch await TypedVerdict.of(grade, submitted: submitted, forms: question.acceptedForms,
                                     keptForms: question.acceptedKeptForms, lang: lang,
                                     knownWords: { words, lang in
                                        if let knownWords = self.knownWords { return try await knownWords(words, lang) }
                                        return try await self.db.knownWords(words, lang: lang)
                                     }) {
        case .almost(let line):
            isSecondTry = true
            almost = line
        case .answer(let grade, let typedLine):
            await answer(AnswerFeedback(outcome: grade.outcome, chosenIndex: nil, mindTheAccent: grade.mindTheAccent,
                                        rightAnswer: question.rightAnswer, showsRightAnswer: grade.isOtherForm,
                                        typedLine: typedLine),
                         holdsCard: isSecondTry && grade.outcome.isRight)
        }
    }

    /// "Don't know" counts as wrong: no typed line.
    func dontKnow() async {
        guard feedback == nil, !isSubmitting, let question, question.input == .typed,
              plan.indices.contains(index) else { return }
        isSubmitting = true
        defer { isSubmitting = false }
        await answer(AnswerFeedback(outcome: .wrong, chosenIndex: nil, mindTheAccent: false,
                                    rightAnswer: question.rightAnswer))
    }

    /// The retyped text is right by the answer mode.
    var retypeIsRight: Bool {
        guard let question else { return false }
        return question.grade(retyped, mode: questionMode).outcome.isRight
    }

    /// Continue shows: always, unless the answer asks the right form once and it is not typed yet.
    var canContinue: Bool { !requiresRetype || retypeIsRight }

    /// Shows `graded` at once, plays its sound, then writes the answer on the learning day of
    /// this moment and plans the retry of a wrong one.
    private func answer(_ graded: AnswerFeedback, holdsCard: Bool = false) async {
        guard let question else { return }
        let outcome = graded.outcome
        let today = clock.today
        almost = nil
        feedback = graded
        requiresRetype = !outcome.isRight && question.input == .typed && settings.learningRetype
        // The drill closed during a slip lookup: the answer is still written, but it makes no sound.
        if !isLeft { player.play(outcome) }
        answered += 1
        tenseInfo(isOpen: false)
        let seconds = min(max(clock.now().timeIntervalSince(shownAt), 0), 3_600)
        let record = plan[index].answer(outcome, runID: runID, durationMs: Int(seconds * 1000),
                                        exercise: question.exercise, holdsCard: holdsCard)
        if !outcome.isRight {
            plan = ConjugationPlanner.afterWrong(plan, at: index, length: length, rng: &rng)
            total = plan.count
        }
        let write = Task { await self.write(record, today: today) }
        pendingWrite = write
        await write.value
    }

    /// Continue: the next question, or the summary after the last.
    func next() async {
        // Set before the first await: a second Continue during the write or
        // the example's read would move `index` on again (CodeRabbit, #367).
        guard feedback != nil, canContinue, !isAdvancing else { return }
        isAdvancing = true
        defer { isAdvancing = false }
        await pendingWrite?.value
        // #464: a failed write is made again first; the drill stays on this question until it works.
        await retryUnwritten()
        guard unwritten == nil else { return }
        index += 1
        await show()
    }

    /// #464: writes the kept answer again, after any retry already running.
    private func retryUnwritten() async {
        await retryQueue.run { [self] in
            guard let failed = unwritten else { return }
            await write(failed.record, today: failed.today)
        }
    }

    /// The haptic of an answer; nil when Haptics is off.
    func haptic(for outcome: Outcome) -> SensoryFeedback? {
        player.haptic(for: outcome)
    }

    /// The haptic of "Almost" (0408, #408); nil when Haptics is off.
    func slipHaptic() -> SensoryFeedback? {
        player.slipHaptic()
    }

    /// #331: the run is closed or its screen went: the verb stops, and no
    /// later question speaks. #340: so does the sound still playing.
    func leave() {
        let first = !isLeft
        isLeft = true
        speaker.stop()
        player.stop()
        // #464: Close writes a kept answer once more, in the background; Close never waits on it.
        if first {
            closeWrite = Task { [self] in
                await pendingWrite?.value
                await retryUnwritten()
            }
        }
    }

    /// The ⓘ popover opened or closed (#329). The time it stays open is not
    /// the answer's: closing it moves the question's start on by that time.
    func tenseInfo(isOpen: Bool) {
        let now = clock.now()
        if isOpen {
            if tenseInfoOpenedAt == nil { tenseInfoOpenedAt = now }
        } else if let opened = tenseInfoOpenedAt {
            shownAt = shownAt.addingTimeInterval(max(now.timeIntervalSince(opened), 0))
            tenseInfoOpenedAt = nil
        }
    }

    /// Builds and shows the question of `plan[index]`, skipping an item that
    /// builds none (not expected: the planner only plans questions); after
    /// the last, the summary.
    private func show() async {
        question = nil
        feedback = nil
        ruleTopic = nil
        example = nil
        typed = ""
        retyped = ""
        requiresRetype = false
        almost = nil
        isSecondTry = false
        // A departed run never stops the verb of the run after it;
        // `leave()` stopped its own.
        if !isLeft { speaker.stop() }
        spokenWord = ""
        while index < plan.count {
            let item = plan[index]
            // #364: read before the question is published. After the first
            // question the phase stays `.question`, so a question set before
            // this await would show without its example. 0408, #413: the
            // example comes first, so the gap rule can choose the question.
            let shown = await loadExample(of: item)
            if let (built, gap) = buildQuestion(of: item, example: shown) {
                var shownQuestion = built.following(shown?.sentence)
                shownQuestion.showsIrregularNote = GrammarLinks.marksIrregular(
                    verb: built.verb, facet: built.facet, links: grammarLinks)
                shownQuestion.gap = gap
                // 0408, #408: the answer mode, as the question is built: a field, or the options.
                questionMode = settings.learningAnswerMode
                shownQuestion.input = questionMode == .choice ? .choice : .typed
                question = shownQuestion
                if !isLeft { spokenWord = speaker.speak(shownQuestion)?.text ?? "" }
                ruleTopic = GrammarLinks.ruleTopic(verb: built.verb, facet: built.facet, topics: grammarTopics,
                                                   links: grammarLinks)
                example = shown
                position = index + 1
                total = plan.count
                shownAt = clock.now()
                tenseInfoOpenedAt = nil
                phase = .question
                return
            }
            plan.remove(at: index)
        }
        total = plan.count
        guard answered > 0 else {
            phase = .empty
            return
        }
        await loadSummary()
        phase = .summary
    }

    /// The question of `item`: a gap question when `DrillGapRule` says so
    /// (the cell's sentence blanked, the options without the forms that also
    /// fit the translation), else the cell as before; the gap is nil then. A
    /// gap question that builds no options falls back to the cell as before.
    /// nil when the item builds no question at all.
    private func buildQuestion(of item: DrillItem, example: ShownExample?) -> (ConjugationQuestion, SentenceGap?)? {
        if let sentence = example?.sentence {
            let forms = item.verb.forms(item.facet, item.person)
            let gap = SentenceGap.cell(sentence, shownForm: ConjugationQuestion.shownForm(in: sentence, among: forms))
            if DrillGapRule.asksGap(step: item.step, gap: gap, hasTranslation: example?.translation != nil,
                                    forced: forcesGaps) {
                let left = DrillGapRule.leftOut(facet: item.facet, person: item.person,
                                                translationLang: example?.translation?.lang)
                if let built = item.question(excluding: left, rng: &rng) { return (built, gap) }
            }
        }
        return item.question(rng: &rng).map { ($0, nil) }
    }

    /// E4's summary from this run's log rows, the run by tense
    /// (`Accuracy.byTense`) and the daily goal.
    private func loadSummary() async {
        do {
            let rows = try await db.reviewRows(run: runID)
            summary = ReviewSummary.of(rows)
            tenseScores = ConjugationTense.ordered(Accuracy.byTense(Accuracy.byFacet(rows)))
            let progress = GoalProgress(answered: try await db.answeredCount(on: clock.today),
                                        goal: settings.learningDailyGoal)
            goalProgress = progress
            // #340: no end sound once the drill is left.
            if !isLeft {
                player.playRunEnd(answeredBefore: answeredBefore, answeredAfter: progress.answered,
                                  goal: progress.goal, isDailyLesson: false)
            }
        } catch {
            summary = summary ?? ReviewSummary()
            errorMessage = error.localizedDescription
        }
    }

    /// Writes the answer with the daily goal in force (E10's `learn_day`),
    /// then lets the reminder cancel today's when the goal is reached.
    private func write(_ record: AnswerRecord, today: LearnDay) async {
        #if DEBUG
        await writeGate?()
        #endif
        do {
            try await db.recordAnswer(record, today: today, goal: settings.learningDailyGoal)
            await reminder?.answerRecorded(today: today)
            unwritten = nil
            errorMessage = nil
        } catch {
            unwritten = UnwrittenAnswer(record: record, today: today)
            errorMessage = error.localizedDescription
        }
    }
}

// MARK: - Match the pairs (#160)

/// The words of a round of match the pairs in one language (0131, "Match
/// the pairs"): the words on the Learning stage, then new words within the
/// daily limit (`NewWordPicker`'s pick), then the lowest rungs; each with a
/// meaning in the pair, no two alike (`MatchRound.pick`). Paused words
/// never. It only reads: a round introduces the list words it takes. The
/// Learn home asks it whether the trainer is enabled.
@MainActor
struct MatchWordPicker {
    struct Pick: Equatable {
        /// The round's words.
        let words: [WordChoice]
        /// The checked lists' words among them, not in learning yet.
        let lists: [WordListItem]
    }

    let db: DatabaseService

    /// nil with fewer than 5 such words.
    func pick(lang: String, meaningsLang: String?, sourceOrder: [String],
              newWords: NewWordPicker.Pick) async throws -> Pick? {
        let enrolled = try await db.wordChoices(lang: lang, meaningsLang: meaningsLang, sourceOrder: sourceOrder)
        let byKey = Dictionary(enrolled.map { ($0.key, $0) }, uniquingKeysWith: { a, _ in a })
        // The started words' recognition cards, not paused, the lowest rung
        // first: rung 0 is the Learning stage.
        let started = try await db.practiceCards(lang: lang, kind: .recognition, limit: .max)
        let learning = started.filter { $0.step == 0 }.compactMap { byKey[$0.key.word] }
        let rungs = started.filter { $0.step > 0 }.compactMap { byKey[$0.key.word] }
        let pool = newWords.pool.compactMap { byKey[$0.key] }
        let lists = newWords.lists.compactMap { item in
            newWords.listMeanings[item.key].map {
                WordChoice(key: item.key, term: item.term, endings: item.endings, meaning: $0,
                           partOfSpeech: item.partOfSpeech, listID: item.listID.rawValue, isEnrolled: false,
                           meaningIsAffix: DistractorPicker.translationIsAffix(term: item.term,
                                                                               partOfSpeech: item.partOfSpeech))
            }
        }
        guard let words = MatchRound.pick(learning + pool + lists + rungs) else { return nil }
        let keys = Set(words.map(\.key))
        return Pick(words: words, lists: newWords.lists.filter { keys.contains($0.key) })
    }
}

/// A graded pair: the haptic, the sound and the VoiceOver announcement.
/// `id` tells two pairs with the same outcome apart.
struct PairFeedback: Equatable {
    let id: Int
    /// `right` for a matched pair, `wrong` for a wrong one.
    let outcome: Outcome
}

/// Match the pairs (0131, #160): rounds of five words of the chosen
/// language and their meanings, with a timer. Each word is one recognition
/// answer, written the moment its pair is matched, through the trainers'
/// path (`recordAnswer` with the daily goal, then the reminder's
/// `answerRecorded`): right if matched at the first try, wrong if it was in
/// a wrong pair before. A round is 5 items toward the daily goal.
@MainActor
final class MatchPairsViewModel: ObservableObject {
    enum Phase: Equatable {
        case loading
        case playing
        /// All pairs matched: the round's time and mistakes.
        case finished
        /// Fewer than 5 words: "Learn 5 words first".
        case unavailable
    }

    /// How long a wrong pair flashes red.
    static let flashDuration: Duration = .milliseconds(600)

    @Published private(set) var phase: Phase = .loading
    @Published private(set) var round: MatchRound?
    /// The tiles of the wrong pair flashing red.
    @Published private(set) var flashing: Set<MatchRound.Tile> = []
    @Published private(set) var feedback: PairFeedback?
    /// The words of the last wrong pair, by index into the round's words,
    /// until the next tap (#299).
    @Published private(set) var mismatch: (word: Int, meaning: Int)?
    /// When the round showed.
    @Published private(set) var startedAt = Date()
    /// When its last pair was matched; nil while it runs.
    @Published private(set) var finishedAt: Date?
    @Published var errorMessage: String?

    /// The chosen language: a round never mixes languages.
    let lang: String
    /// Its pair's meanings language; nil without a pair (Other).
    let meaningsLang: String?
    /// `-learningAnswerHints`.
    let answerHints: Bool
    /// One per round: its log rows.
    private(set) var runID = UUID()

    private let db: DatabaseService
    private let settings: SettingsService
    private let languages: LearningLanguageService
    private let clock: LearningClock
    private let player: FeedbackPlayer
    /// The answer that reaches today's goal cancels today's reminder (#162).
    private let reminder: LearningReminder?
    private var rng: SplitMix64
    /// The pair's dictionaries first (`LearningLanguageService.sourceOrder`).
    private var sourceOrder: [String] = []
    /// The round's start, then the last match: an answer's time runs from it.
    private var lastMatchAt = Date()
    /// The answers' writes, one after another.
    private var writes: Task<Void, Never>?
    /// #464: the answers whose write failed, oldest first. Every later write and Next round write them again first.
    private var unwritten: [UnwrittenAnswer] = []
    /// A Next round is writing again or starting: a second one meanwhile is ignored.
    private var isAdvancing = false
    /// #464: Close's one more write of `unwritten`.
    private(set) var closeWrite: Task<Void, Never>?
    /// #464: the writes of `unwritten`, one after another.
    private var draining: Task<Void, Never>?
    #if DEBUG
    /// Test seam (#464): every write of an answer waits here first.
    var writeGate: (() async -> Void)?
    #endif
    private var feedbackCount = 0
    private var isStarted = false
    private var answeredBefore = 0
    /// The round's screen went (#340): its end plays no sound.
    private var isLeft = false

    init(lang: String, meaningsLang: String?, db: DatabaseService = .shared, settings: SettingsService = .shared,
         languages: LearningLanguageService? = nil, clock: LearningClock = LearningClock(),
         player: FeedbackPlayer? = nil, reminder: LearningReminder? = nil,
         seed: UInt64? = LearningLaunchOptions.seed, answerHints: Bool = LearningLaunchOptions.answerHints) {
        self.lang = lang
        self.meaningsLang = meaningsLang
        self.db = db
        self.settings = settings
        self.languages = languages ?? .shared
        self.clock = clock
        self.player = player ?? .shared
        // As in `ExerciseRunViewModel`: the app's reminder on the app's settings.
        self.reminder = reminder ?? (settings === SettingsService.shared ? .shared : nil)
        self.rng = SplitMix64(seed: seed ?? UInt64.random(in: .min ... .max))
        self.answerHints = answerHints
    }

    /// The two words of the last wrong pair with their own meanings: the
    /// word tapped in the word column, then the word whose meaning was
    /// tapped (#299).
    var mismatchPairs: [(term: String, meaning: String)] {
        guard let round, let mismatch else { return [] }
        return [mismatch.word, mismatch.meaning].map { (round.words[$0].term, round.words[$0].meaning) }
    }

    /// The round's time, m:ss on screen: from its start to its last match,
    /// or to `now` while it runs.
    func elapsed(at now: Date) -> Duration {
        .seconds(max(0, Int((finishedAt ?? now).timeIntervalSince(startedAt))))
    }

    /// The first round.
    func start() async {
        guard !isStarted else { return }
        isStarted = true
        do {
            sourceOrder = try await languages.sourceOrder(lang: lang, meaningsLang: meaningsLang)
        } catch {
            errorMessage = error.localizedDescription
        }
        await newRound()
    }

    /// Next round: five words picked again, once the answers are written.
    func nextRound() async {
        guard phase == .finished, !isAdvancing else { return }
        // Set before the first await, as the runs' Continue (#368).
        isAdvancing = true
        await writes?.value
        // #464: an answer whose write failed is written again first; the round's result stays while that fails.
        await writeUnwritten()
        isAdvancing = false
        guard unwritten.isEmpty else { return }
        await newRound()
    }

    /// The haptic of a pair; nil when Haptics is off.
    func haptic(for outcome: Outcome) -> SensoryFeedback? {
        player.haptic(for: outcome)
    }

    /// #340: the round is closed or its screen went: the sound still
    /// playing stops, and its end plays none.
    func leave() {
        let first = !isLeft
        isLeft = true
        player.stop()
        // #464: Close writes the kept answers once more, in the background; Close never waits on it.
        if first {
            closeWrite = Task { [self] in
                await writes?.value
                // Queued behind a Next round's write (`draining`), then writes what is still left.
                await writeUnwritten()
            }
        }
    }

    /// A tap on a tile. A right pair is matched, with the success haptic and
    /// sound, and its word's answer written at once; a wrong pair flashes
    /// red, with the error haptic and sound, and is charged to its word.
    func tap(_ tile: MatchRound.Tile) async {
        guard phase == .playing, var round else { return }
        let result = round.tap(tile)
        self.round = round
        switch result {
        case .ignored:
            return
        case .selected:
            flashing = []
            mismatch = nil
        case let .mismatched(word, meaning):
            flashing = Set([round.tiles(of: word)?.word, round.tiles(of: meaning)?.meaning].compactMap { $0 })
            mismatch = (word, meaning)
            give(.wrong)
            let id = feedbackCount
            Task {
                try? await Task.sleep(for: Self.flashDuration)
                if self.feedbackCount == id { self.flashing = [] }
            }
        case let .matched(word):
            flashing = []
            mismatch = nil
            give(.right)
            let now = clock.now()
            let durationMs = min(max(Int(now.timeIntervalSince(lastMatchAt) * 1000), 0), ReviewSummary.durationCapMs)
            lastMatchAt = now
            let record = AnswerRecord(card: CardKey(word: round.words[word].key, kind: .recognition), exercise: .match,
                                      mode: .trainer, runID: runID, outcome: round.outcome(of: word),
                                      durationMs: durationMs)
            let today = clock.today
            let previous = writes
            let write = Task { await previous?.value; await self.write(record, today: today) }
            writes = write
            if round.isComplete {
                finishedAt = now
                phase = .finished
            }
            await write.value
            // #340: no end sound once the round is left during the reads.
            if round.isComplete, let after = try? await db.answeredCount(on: today), !isLeft {
                player.playRunEnd(answeredBefore: answeredBefore, answeredAfter: after,
                                  goal: settings.learningDailyGoal, isDailyLesson: false)
            }
        }
    }

    /// Picks the round's words and introduces the list words among them,
    /// after the answers so far are written (they count toward the daily
    /// limit and move the cards).
    private func newRound() async {
        // Loading before the wait, so a second "Next round" meanwhile finds
        // no finished round to replace (#268).
        phase = .loading
        await writes?.value
        round = nil
        flashing = []
        mismatch = nil
        finishedAt = nil
        do {
            let today = clock.today
            // #424: a pick that `introduce` skips (an English lists update ended since the
            // pick) means a round of fewer than five words, so the round picks again from
            // the lists attached now. #430: so does a pick whose card is gone by the end of the setup.
            var picked: MatchWordPicker.Pick?
            for _ in 0..<3 {
                let newWords = try await NewWordPicker(db: db, settings: settings)
                    .pick(lang: lang, meaningsLang: meaningsLang, sourceOrder: sourceOrder, today: today)
                guard let pick = try await MatchWordPicker(db: db).pick(lang: lang, meaningsLang: meaningsLang,
                                                                        sourceOrder: sourceOrder, newWords: newWords) else {
                    phase = .unavailable
                    return
                }
                var skipped: Set<WordKey> = []
                if !pick.lists.isEmpty {
                    skipped = try await db.introduce(pick.lists, sourceOrder: sourceOrder, today: today)
                }
                guard skipped.isEmpty else { continue }
                // #430: the step can still delete a word's cards after `introduce` and before the round
                // shows, so each word of the round must have its card after this last await.
                let count = (try? await db.answeredCount(on: today)) ?? 0
                let keys = pick.words.map { CardKey(word: $0.key, kind: .recognition) }
                if try await db.cardStates(keys).count == keys.count {
                    picked = pick
                    answeredBefore = count
                    break
                }
            }
            guard let pick = picked else {
                phase = .unavailable
                return
            }
            round = MatchRound(words: pick.words, rng: &rng)
            runID = UUID()
            startedAt = clock.now()
            lastMatchAt = startedAt
            errorMessage = nil
            phase = .playing
        } catch {
            errorMessage = error.localizedDescription
            phase = .unavailable
        }
    }

    private func give(_ outcome: Outcome) {
        feedbackCount += 1
        feedback = PairFeedback(id: feedbackCount, outcome: outcome)
        player.play(outcome.isRight ? .pairRight : .pairWrong)
    }

    /// Writes the answer with the daily goal in force (E10's `learn_day`),
    /// then lets the reminder cancel today's when the goal is reached.
    private func write(_ record: AnswerRecord, today: LearnDay) async {
        unwritten.append(UnwrittenAnswer(record: record, today: today))
        await writeUnwritten()
    }

    /// #464: writes the answers left, oldest first. A failure keeps that answer and those after it.
    /// Calls queue one after another, so the same answer is never written by two at once.
    private func writeUnwritten() async {
        let previous = draining
        let run = Task { [self] in
            await previous?.value
            await drain()
        }
        draining = run
        await run.value
    }

    private func drain() async {
        while let next = unwritten.first {
            #if DEBUG
            await writeGate?()
            #endif
            do {
                try await db.recordAnswer(next.record, today: next.today, goal: settings.learningDailyGoal)
                await reminder?.answerRecorded(today: next.today)
                unwritten.removeFirst()
            } catch {
                errorMessage = error.localizedDescription
                return
            }
        }
        errorMessage = nil
    }
}

// MARK: - The goal and the streak on the Learn home (0166, #164)

extension LearnViewModel {
    /// The ring, as VoiceOver reads it: "Daily goal: 12 of 20 exercises".
    nonisolated static func goalLabel(_ goal: GoalProgress, locale: Locale) -> String {
        String(localized: "learn.goal.a11y \(goal.answered) \(goal.goal)",
               bundle: SettingsViewModel.localizedBundle(for: locale), locale: locale)
    }

    /// The flame and the snowflake, as VoiceOver reads them: "5-day streak,
    /// 2 freezes".
    nonisolated static func streakLabel(_ streak: StreakState, locale: Locale) -> String {
        let bundle = SettingsViewModel.localizedBundle(for: locale)
        let freezes = String(localized: "learn.streak.freezes \(streak.freezes)", bundle: bundle, locale: locale)
        return String(localized: "learn.streak.a11y \(streak.current) \(freezes)", bundle: bundle, locale: locale)
    }
}

// MARK: - Statistics (0166, #164)

/// The statistics screen (0166, "Statistics screen"). One `load()` reads
/// every block with `async let`, on `LearningClock.today` and the language
/// chosen on the Learn home (`learning_language`). The goal, the streak and
/// the 30-day chart count every language; the other blocks count the chosen
/// one, and the switch reloads only them. Every number comes from #163's
/// queries and aggregates.
@MainActor
final class StatisticsViewModel: ObservableObject {
    /// A list of the Lists block.
    struct ListRow: Identifiable, Equatable {
        let list: WordList
        let progress: ListProgress
        /// nil for an empty list: no forecast.
        let forecast: Forecast?
        var id: WordListID { list.id }
    }

    /// A row of the hardest words or verbs.
    struct WordRow: Identifiable, Equatable {
        let word: HardWord
        /// In the pair's meanings language (0131, "Meanings"); "" when none.
        let meaning: String
        /// The Definition it opens; nil when its entry does not resolve.
        let entry: DictionaryEntry?
        var id: WordKey { word.key }
    }

    /// A tense of the Conjugation block.
    struct TenseRow: Identifiable, Equatable {
        /// `ConjugationTense.rawValue`.
        let tense: String
        let tally: Tally
        var id: String { tense }
    }

    /// The chosen language's blocks.
    struct LanguageBlocks: Equatable {
        /// Today's answers of the language (`ReviewSummary`).
        var today = ReviewSummary()
        var lists: [ListRow] = []
        var accuracy = DirectionAccuracy()
        var hardestWords: [WordRow] = []
        /// In the tables' order; empty without drill answers: no block.
        var tenses: [TenseRow] = []
        var hardestVerbs: [WordRow] = []
    }

    /// The tab's language, whose numbers the screen shows (#295); nil while
    /// none is learned.
    let language: String?
    @Published private(set) var isLoaded = false
    /// No answer yet in any language: "Your statistics appear after your
    /// first exercise."
    @Published private(set) var isEmpty = true
    /// The day the numbers are for.
    @Published private(set) var today: LearnDay
    /// Today's exercises in every language and the current goal.
    @Published private(set) var goal = GoalProgress(answered: 0, goal: 0)
    /// Every language.
    @Published private(set) var streak = StreakState()
    /// The 30-day chart, every language: oldest first, today last.
    @Published private(set) var series: [DayPoint] = []
    @Published private(set) var blocks = LanguageBlocks()
    @Published var errorMessage: String?

    private let db: DatabaseService
    private let settings: SettingsService
    private let languages: LearningLanguageService
    private let clock: LearningClock

    init(lang: String?, db: DatabaseService = .shared, settings: SettingsService = .shared,
         languages: LearningLanguageService? = nil, clock: LearningClock = LearningClock()) {
        language = lang
        self.db = db
        self.settings = settings
        self.languages = languages ?? .shared
        self.clock = clock
        today = clock.today
    }

    /// Every block.
    func load() async {
        let day = clock.today
        today = day
        do {
            async let counts = db.dayCounts()
            async let goals = db.learnDayGoals()
            async let perLanguage = languageBlocks(language, today: day)
            let exercises = try await counts.mapValues(\.exercises)
            let current = settings.learningDailyGoal
            goal = GoalProgress(answered: exercises[day] ?? 0, goal: current)
            streak = Streak.compute(counts: exercises, goals: try await goals, currentGoal: current, today: day)
            series = DailySeries.last30(exercises, today: day)
            blocks = try await perLanguage
            isEmpty = language == nil || exercises.values.allSatisfy { $0 == 0 }
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoaded = true
    }

    /// Today, the lists, the accuracy, the hardest words and the Conjugation
    /// block of `lang`: the last 30 days are today and the 29 days before.
    private func languageBlocks(_ lang: String?, today: LearnDay) async throws -> LanguageBlocks {
        guard let lang else { return LanguageBlocks() }
        let since = DailySeries.start(today: today)
        async let rows = db.reviewRows(day: today, lang: lang)
        async let accuracy = db.directionAccuracy(since: since, lang: lang)
        async let words = db.hardestWords(since: since, lang: lang)
        async let tenses = db.tenseAccuracy(since: since, lang: lang)
        async let verbs = db.hardestVerbs(since: since, lang: lang)
        async let lists = listRows(lang: lang, today: today)
        var blocks = LanguageBlocks()
        blocks.today = ReviewSummary.of(try await rows)
        blocks.accuracy = try await accuracy
        blocks.tenses = ConjugationTense.ordered(try await tenses).map { TenseRow(tense: $0.tense, tally: $0.tally) }
        let hardWords = try await words
        let shown = try await wordRows(hardWords + (try await verbs), lang: lang)
        blocks.hardestWords = Array(shown.prefix(hardWords.count))
        blocks.hardestVerbs = Array(shown.dropFirst(hardWords.count))
        blocks.lists = try await lists
        return blocks
    }

    /// The checked lists of `lang` and every list of it with a started word,
    /// My words included with its words of `lang`, each with its forecast.
    private func listRows(lang: String, today: LearnDay) async throws -> [ListRow] {
        let checked = settings.learningListIDs
        let states = try await db.wordStates(lang: lang)
        let reader = ListProgressReader(db: db)
        var rows: [ListRow] = []
        for list in try await db.wordLists() where list.lang == lang || list.kind == .myWords {
            let progress = try await reader.progress(of: list.id, lang: lang, states: states)
            guard checked.contains(list.id) || !progress.startedDays.isEmpty else { continue }
            rows.append(ListRow(list: list, progress: progress,
                                forecast: Forecast.days(progress: progress, states: states, today: today)))
        }
        return rows
    }

    /// Each word with its meaning in the pair's meanings language (English
    /// for Greek via Russian), as the exercises show it, and its entry. The
    /// via changes only these meanings, never a number.
    private func wordRows(_ words: [HardWord], lang: String) async throws -> [WordRow] {
        guard !words.isEmpty else { return [] }
        let meaningsLang = try await languages.pair(for: lang)?.meaningsLang
        let sourceOrder = try await languages.sourceOrder(lang: lang, meaningsLang: meaningsLang)
        let queries = words.map {
            MeaningQuery(key: $0.key, lookup: $0.entry?.word ?? $0.term, translation: $0.translation,
                         translationLang: $0.translationLang, entry: $0.entry, partOfSpeech: $0.partOfSpeech)
        }
        let meanings = try await db.meanings(of: queries, lang: lang, meaningsLang: meaningsLang, sourceOrder: sourceOrder)
        var entries: [EntryKey: DictionaryEntry] = [:]
        for key in Set(words.compactMap(\.entry)) {
            entries[key] = try await db.entry(for: key)
        }
        return words.map { word in
            WordRow(word: word, meaning: meanings[word.key] ?? "", entry: word.entry.flatMap { entries[$0] })
        }
    }

    /// A list's forecast (0166, "Lists"): "All learned in ~129 days", over
    /// 365 days "All learned in over a year", "Start learning to see a
    /// forecast" or "All learned".
    nonisolated static func forecastText(_ forecast: Forecast, locale: Locale) -> String {
        let bundle = SettingsViewModel.localizedBundle(for: locale)
        switch forecast {
        case let .days(days) where days > 365:
            return String(localized: "stats.forecast.overYear", bundle: bundle, locale: locale)
        case let .days(days):
            return String(localized: "stats.forecast.days \(days)", bundle: bundle, locale: locale)
        case .noPace:
            return String(localized: "stats.forecast.noPace", bundle: bundle, locale: locale)
        case .done:
            return String(localized: "stats.forecast.done", bundle: bundle, locale: locale)
        }
    }
}

// MARK: - Grammar (0133, #172)

extension LearningLanguageService {
    /// The language `lang`'s topics are explained in: the via of its pair,
    /// its stored via or else its default (0131), whatever the UI language;
    /// English for a language without a pair.
    func explanationLanguage(of lang: String) async throws -> String {
        try await pair(for: lang)?.via ?? "eng"
    }
}

/// The Grammar screen (0133, "Grammar screen"): `lang`'s topics by level,
/// lowest first, each titled in the explanation language, with the note
/// "Topics are explained in English." when a topic has no text in it.
@MainActor
final class GrammarTopicsViewModel: ObservableObject {
    /// One section: a level's topics in their order.
    struct Level: Identifiable, Equatable {
        let level: String
        let topics: [GrammarTopicSummary]
        var id: String { level }
    }

    /// How the screen lays the levels out (0133, #297).
    struct Layout: Equatable {
        /// A header per level: two or more levels have topics.
        let headers: Bool
        let count: Int
        /// The subtitle's level ("17 topics · A1"): only while one level has topics.
        let level: String?
        /// The next level, for the "A2 · Coming soon" row: only while one
        /// level has topics, and never after C2.
        let comingSoon: String?
    }

    /// While only one level has topics (A1 in 2.0): no headers, the level in
    /// the subtitle and the next level as "Coming soon". With two or more:
    /// a header per level, the count alone, no "Coming soon".
    nonisolated static func layout(levels: [Level]) -> Layout {
        let count = levels.reduce(0) { $0 + $1.topics.count }
        guard levels.count == 1, let only = levels.first?.level else {
            return Layout(headers: levels.count > 1, count: count, level: nil, comingSoon: nil)
        }
        let all = WordListsViewModel.cefrLevels
        let next = all.firstIndex(of: only).flatMap { $0 + 1 < all.count ? all[$0 + 1] : nil }
        return Layout(headers: false, count: count, level: only, comingSoon: next)
    }

    /// "17 topics · A1", or "40 topics" (#297).
    nonisolated static func subtitle(_ layout: Layout, locale: Locale) -> String {
        let bundle = SettingsViewModel.localizedBundle(for: locale)
        let count = String(localized: "grammar.topicCount \(layout.count)", bundle: bundle, locale: locale)
        guard let level = layout.level else { return count }
        return count + " · " + WordListsViewModel.levelName(level, locale: locale)
    }

    /// The "A2 · Coming soon" row's text (#297).
    nonisolated static func comingSoonText(_ level: String, locale: Locale) -> String {
        WordListsViewModel.levelName(level, locale: locale) + " · "
            + WordListsViewModel.localized("grammar.comingSoon", locale: locale)
    }

    /// The same row as VoiceOver reads it: "A2, Coming soon".
    nonisolated static func comingSoonLabel(_ level: String, locale: Locale) -> String {
        WordListsViewModel.levelName(level, locale: locale) + ", "
            + WordListsViewModel.localized("grammar.comingSoon", locale: locale)
    }

    @Published private(set) var levels: [Level] = []
    /// A topic's title fell back from the explanation language to English.
    @Published private(set) var showsEnglishNote = false
    /// The language the titles were asked in.
    @Published private(set) var explainLang = "eng"
    @Published private(set) var isLoaded = false
    @Published var errorMessage: String?

    let lang: String
    private let db: DatabaseService
    private let languages: LearningLanguageService

    init(lang: String, db: DatabaseService = .shared, languages: LearningLanguageService? = nil) {
        self.lang = lang
        self.db = db
        self.languages = languages ?? .shared
    }

    func load() async {
        do {
            explainLang = try await languages.explanationLanguage(of: lang)
            let topics = try await db.grammarTopics(lang: lang, explainLang: explainLang)
            var levels: [Level] = []
            for topic in topics {
                if let last = levels.last, last.level == topic.level {
                    levels[levels.count - 1] = Level(level: last.level, topics: last.topics + [topic])
                } else {
                    levels.append(Level(level: topic.level, topics: [topic]))
                }
            }
            self.levels = levels
            showsEnglishNote = topics.contains { $0.explainLang != explainLang }
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoaded = true
    }
}

/// A grammar topic (0133, "Topic screen"): its text in the explanation
/// language (the English note above the title when it fell back to English,
/// however the topic opens), its blocks, its words with their meanings in
/// the meanings language of the pair, its related topics, and Practise for
/// a topic about verb tenses.
@MainActor
final class GrammarTopicViewModel: ObservableObject {
    enum State: Equatable {
        case loading
        /// The topic is gone, its pack removed: `grammar.unavailable`.
        case unavailable
        case ready
    }

    /// A Words row: the word, its short meaning ("" when none), and the
    /// entry it opens (nil when no dictionary of the language has it).
    struct WordRow: Identifiable, Equatable {
        let word: String
        let meaning: String
        let entry: DictionaryEntry?
        var id: String { word }
    }

    /// A drill of the topic's tenses, presented as E5's run
    /// (`ConjugationRunViewModel.Mode.tenses`): the pool of the checked
    /// Greek lists (or Greek A1), its level, and the meanings language of
    /// Greek's pair (the verbs' translations).
    struct PractiseRun: Identifiable {
        let id = UUID()
        let tenses: Set<ConjugationTense>
        let lists: [WordListID]
        let pool: [DrillVerb]
        let level: DrillLevel
        let meaningsLang: String
    }

    @Published private(set) var state = State.loading
    @Published private(set) var topic: GrammarTopic?
    @Published private(set) var blocks: [GrammarBlock] = []
    /// The text fell back from the explanation language to English.
    @Published private(set) var showsEnglishNote = false
    @Published private(set) var words: [WordRow] = []
    /// The meanings language of the pair: the Words rows' meanings, read in
    /// its voice.
    @Published private(set) var meaningsLang: String?
    /// The tenses Practise drills and names, in the topic's order: those
    /// with a question at the run's level. Empty: no Practise.
    @Published private(set) var practiseTenses: [ConjugationTense] = []
    /// "Learn Greek via English?" (Greek's pair), asked by Practise while
    /// Greek is not learned; nil when not shown.
    @Published var practiseQuestion: LearningPair?
    /// "No Greek list is checked. Practise the verbs of Greek A1, or choose
    /// lists?" (0133, Open question 1).
    @Published var asksForLists = false
    /// "Choose lists": New words from is pushed.
    @Published var showsNewWordsFrom = false
    /// The drill to present; nil when none.
    @Published var practiseRun: PractiseRun?
    @Published var errorMessage: String?
    /// False in the drill's Rule sheet (`\.allowsPractise`, #174): the topic
    /// has no Practise.
    var allowsPractise = true

    let id: String
    private let db: DatabaseService
    private let settings: SettingsService
    private let languages: LearningLanguageService

    init(id: String, db: DatabaseService = .shared, settings: SettingsService = .shared,
         languages: LearningLanguageService? = nil) {
        self.id = id
        self.db = db
        self.settings = settings
        self.languages = languages ?? .shared
    }

    /// The taught language, from the id (`ell-aorist-regular`).
    var lang: String { String(id.prefix { $0 != "-" }) }

    /// The title, its Greek in the Greek voice.
    var title: AttributedString {
        GrammarDocument.taggingGreek(AttributedString(topic?.summary.title ?? ""))
    }

    /// Reads the topic in the explanation language, then its words.
    func load() async {
        do {
            let pair = try await languages.pair(for: lang)
            let explainLang = pair?.via ?? "eng"
            guard let topic = try await db.grammarTopic(id: id, explainLang: explainLang) else {
                state = .unavailable
                return
            }
            self.topic = topic
            blocks = GrammarDocument.parse(body: topic.body)
            showsEnglishNote = topic.summary.explainLang != explainLang
            practiseTenses = allowsPractise ? DrillScope.askedTenses(topic.tenses, level: practiseLevel(topic)) : []
            state = .ready
            meaningsLang = pair?.meaningsLang
            words = try await wordRows(topic.words, meaningsLang: pair?.meaningsLang)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Each word with its short meaning in `meaningsLang`, from the pair's
    /// dictionaries (no list translation, #465), and its entry in
    /// the language's dictionaries, Dictionary Order first, enabled first,
    /// as a list word opens (E3).
    private func wordRows(_ words: [String], meaningsLang: String?) async throws -> [WordRow] {
        guard !words.isEmpty else { return [] }
        let sourceOrder = try await languages.sourceOrder(lang: lang, meaningsLang: meaningsLang)
        let queries = words.map { MeaningQuery(key: WordKey(lang: lang, word: $0), lookup: $0) }
        let meanings = try await db.meanings(of: queries, lang: lang, meaningsLang: meaningsLang,
                                             sourceOrder: sourceOrder, listTranslations: false)
        var rows: [WordRow] = []
        for query in queries {
            let entry = try await db.entry(headword: query.lookup, lang: lang, sourceOrder: sourceOrder)
            rows.append(WordRow(word: query.lookup, meaning: meanings[query.key] ?? "", entry: entry))
        }
        return rows
    }

    /// "Tenses up to" (or the checked lists' floor), raised to the first
    /// level with one of the topic's tenses.
    private func practiseLevel(_ topic: GrammarTopic) -> DrillLevel {
        let stored = DrillScope.tenseLevel(checked: settings.learningListIDs, stored: settings.learningDrillTenses)
        return DrillScope.tenseRunLevel(Set(topic.tenses), from: stored)
    }

    // MARK: Practise

    /// Practise: E4's "Learn Greek via English?" first while Greek is not
    /// learned; then, with no built-in Greek list checked, the Greek A1
    /// question; then the drill of the topic's tenses.
    func practise() async {
        guard allowsPractise, !practiseTenses.isEmpty else { return }
        guard languages.isLearned(ConjugationPlanner.lang) else {
            do {
                practiseQuestion = try await languages.pair(for: ConjugationPlanner.lang)
            } catch {
                errorMessage = error.localizedDescription
            }
            return
        }
        await startOrAskForLists()
    }

    /// The answer to `practiseQuestion`: Yes learns Greek through that pair,
    /// then goes on; No cancels, and nothing changes.
    func answerPractise(yes: Bool) async {
        practiseQuestion = nil
        guard yes else { return }
        do {
            try await languages.learn(language: ConjugationPlanner.lang)
        } catch {
            errorMessage = error.localizedDescription
            return
        }
        await startOrAskForLists()
    }

    /// "Greek A1": the drill on Greek A1's verbs; the checked lists stay as
    /// they are.
    func practiseGreekA1() async {
        asksForLists = false
        await start(lists: [DrillScope.greekA1])
    }

    /// "Choose lists": opens New words from and starts nothing.
    func chooseLists() {
        asksForLists = false
        showsNewWordsFrom = true
    }

    private func startOrAskForLists() async {
        let lists = DrillScope.greekLists(checked: settings.learningListIDs)
        guard !lists.isEmpty else {
            asksForLists = true
            return
        }
        await start(lists: lists)
    }

    /// The run of the topic's tenses over the lists' verbs. Nothing is
    /// stored here: the run writes E5's cards and log rows.
    private func start(lists: [WordListID]) async {
        guard let topic else { return }
        let level = practiseLevel(topic)
        let tenses = Set(DrillScope.askedTenses(topic.tenses, level: level))
        guard !tenses.isEmpty else { return }
        do {
            let meaningsLang = try await languages.pair(for: ConjugationPlanner.lang)?.meaningsLang ?? "eng"
            let pool = try await db.drillVerbs(lists: lists, meaningsLang: meaningsLang)
            practiseRun = PractiseRun(tenses: tenses, lists: lists, pool: pool, level: level,
                                      meaningsLang: meaningsLang)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: Texts

    /// "Practise · Aorist": E5's `drill.practise` and the tense terms,
    /// joined with " · " (not translated); right to left in Arabic.
    nonisolated static func practiseTitle(_ tenses: [ConjugationTense], locale: Locale) -> String {
        let parts = [SettingsViewModel.localizedString("drill.practise", locale: locale)]
            + tenses.map { $0.title(locale: locale) }
        let mark = locale.language.characterDirection == .rightToLeft ? "\u{200F}" : ""
        return mark + parts.joined(separator: " · ")
    }

    /// "No Greek list is checked. …", with the list's name "Greek A1".
    nonisolated static func greekA1Title(locale: Locale) -> String {
        let list = WordList(id: DrillScope.greekA1, kind: .builtIn, lang: ConjugationPlanner.lang, level: "A1",
                            title: "", count: 0)
        return WordListsViewModel.title(of: list, locale: locale)
    }
}
