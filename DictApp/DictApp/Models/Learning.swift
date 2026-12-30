// Learning.swift
// Learning words with spaced repetition (0131-learning.md): the pure models.
// Days, cards, the fixed ladder, word stages, the learned languages and
// their pairs (#157). SQL stays in `DatabaseService`.

import AVFoundation
import Foundation

// MARK: - Days

/// A learning day, `YYYY-MM-DD` in the Gregorian calendar, so days compare as
/// text. A day starts at 4 AM local time (`LearningClock`); a log row keeps
/// the day it was written in.
struct LearnDay: Hashable, Comparable, Sendable, CustomStringConvertible {
    let rawValue: String

    /// Days are computed in UTC, where every day has 24 hours.
    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    init(year: Int, month: Int, day: Int) {
        rawValue = String(format: "%04d-%02d-%02d", year, month, day)
    }

    /// A stored day; nil when `rawValue` is no `YYYY-MM-DD` date.
    init?(rawValue: String) {
        let parts = rawValue.split(separator: "-", omittingEmptySubsequences: false).compactMap { Int($0) }
        guard parts.count == 3,
              let date = Self.calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
        else { return nil }
        let day = LearnDay(date: date, calendar: Self.calendar)
        guard day.rawValue == rawValue else { return nil }
        self = day
    }

    /// The local day of `date` in `calendar`, midnight to midnight.
    init(date: Date, calendar: Calendar) {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        self.init(year: c.year!, month: c.month!, day: c.day!)
    }

    func adding(days: Int) -> LearnDay {
        let parts = rawValue.split(separator: "-").map { Int($0)! }
        let date = Self.calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))!
        return LearnDay(date: Self.calendar.date(byAdding: .day, value: days, to: date)!, calendar: Self.calendar)
    }

    static func < (lhs: LearnDay, rhs: LearnDay) -> Bool { lhs.rawValue < rhs.rawValue }

    var description: String { rawValue }
}

// MARK: - Cards

/// A card's direction. Every word has a recognition and a production card;
/// E5 adds conjugation cards.
enum CardKind: String, CaseIterable, Sendable {
    case recognition, production, conjugation

    /// The two cards of a word, which E4's planners pick.
    static let wordKinds: [CardKind] = [.recognition, .production]
}

struct CardKey: Hashable, Sendable {
    let word: WordKey
    let kind: CardKind
    /// `""` for word cards; E5: `<tense>.<voice>`.
    var facet = ""
}

/// One `learn_card` row.
struct CardState: Hashable, Sendable {
    let key: CardKey
    /// 0 learning, 1…6 the ladder's rungs (`FixedLadder.intervals`).
    var step: Int
    var dueDay: LearnDay
    /// The day of its last answer; nil = never answered (new).
    var lastDay: LearnDay?
    /// Paused by Stop learning, with its progress.
    var isSuspended = false

    var isNew: Bool { lastDay == nil }
}

/// How an answer was graded. `accent` (lenient mode) counts as right.
enum Outcome: String, CaseIterable, Sendable {
    case right, accent, wrong

    var isRight: Bool { self != .wrong }
}

/// The exercise an answer came from (`learn_review.exercise`).
enum ExerciseKind: String, CaseIterable, Sendable {
    case recognition
    case productionChoice = "production_choice"
    case productionTyped = "production_typed"
    case match
    case conjugation
    case conjugationGap = "conjugation_gap"
    /// 0408, #408: a drill question answered in a text field.
    case conjugationTyped = "conjugation_typed"
    /// 0408, #408: a gap question answered in a text field.
    case conjugationGapTyped = "conjugation_gap_typed"
    /// 0408, #432: the Sentences trainer's question, with options or typed.
    case gapChoice = "gap_choice"
    case gapTyped = "gap_typed"
    /// 0408, #443: a Dictation sentence, on the word's recognition card.
    case dictation
}

/// The run an answer came from (`learn_review.mode`).
enum RunMode: String, CaseIterable, Sendable {
    case session, trainer, mistakes, drill
}

/// One answer, as `DatabaseService.recordAnswer` logs it.
struct AnswerRecord: Hashable, Sendable {
    let card: CardKey
    let exercise: ExerciseKind
    let mode: RunMode
    /// One per run: the summary's rows.
    let runID: UUID
    let outcome: Outcome
    /// Question shown → answer.
    var durationMs = 0
    /// Per exercise; E5: the person asked.
    var detail: String?
    /// 0408, #442: a held answer. The card keeps its step and due day; only
    /// its last day moves, and the row's `step_after` is its `step_before`.
    /// A right second try after a slip is one.
    var holdsCard = false
}

/// Typed answers (`learning_answer_mode`): strict accents, lenient, or
/// multiple choice only.
enum AnswerMode: String, CaseIterable, Sendable {
    case strict, lenient, choice
}

// MARK: - Words

/// One `learn_word` row: a word in learning and what its questions show.
struct LearnWord: Hashable, Sendable {
    let key: WordKey
    /// Shown and expected: the list's term, or the headword.
    let term: String
    let endings: String
    let partOfSpeech: String
    /// The list's; `""` = the meaning comes from the pair's dictionary.
    let translation: String
    /// The language of `translation` (ISO 639-3, `eng` for Kirill's lists);
    /// `""` = an import's, shown in every pair.
    let translationLang: String
    /// nil for a list word without a dictionary entry.
    let entry: EntryKey?
    /// The E3 list it was picked from (a `WordListID` raw value); nil for My words.
    let listID: String?
    /// The local day of its first answer; nil = not started.
    let introducedDay: LearnDay?
}

/// A word in learning with every card of its key, paused ones included.
struct WordLearningState: Hashable, Sendable {
    let word: LearnWord
    let cards: [CardState]

    /// Its recognition and production cards.
    var wordCards: [CardState] { cards.filter { CardKind.wordKinds.contains($0.key.kind) } }

    /// Stop learning paused it: every word card is suspended.
    var isPaused: Bool { !wordCards.isEmpty && wordCards.allSatisfy(\.isSuspended) }
}

// MARK: - Scheduling

/// Schedules a card from its answers. `FixedLadder` is the only one; FSRS
/// could replace it later.
protocol Scheduler: Sendable {
    func next(_ card: CardState, outcome: Outcome, today: LearnDay) -> CardState
    func isLearned(_ card: CardState) -> Bool
}

/// Fixed intervals of 1, 3, 7, 14, 30 and 90 days.
struct FixedLadder: Scheduler {
    /// The interval of rung `step`, from 1.
    static let intervals = [1, 3, 7, 14, 30, 90]
    /// A card is learned from this interval on.
    static let learnedInterval = 30
    static var topStep: Int { intervals.count }

    /// The interval of `step` in days; nil for 0 (learning).
    static func interval(ofStep step: Int) -> Int? {
        (1...topStep).contains(step) ? intervals[step - 1] : nil
    }

    /// Wrong, due or not: back to learning, due today. Right or accent on a
    /// card that is due, learning or new: one rung up. Right on a card not
    /// due: unchanged. Every answer sets `lastDay`.
    func next(_ card: CardState, outcome: Outcome, today: LearnDay) -> CardState {
        var next = card
        next.lastDay = today
        if !outcome.isRight {
            next.step = 0
            next.dueDay = today
        } else if card.step == 0 || card.dueDay <= today {
            next.step = min(card.step + 1, Self.topStep)
            next.dueDay = today.adding(days: Self.intervals[next.step - 1])
        }
        return next
    }

    func isLearned(_ card: CardState) -> Bool {
        (Self.interval(ofStep: card.step) ?? 0) >= Self.learnedInterval
    }
}

/// What a card shows: New, Learning, Every 1 / 3 / 7 / 14 days, Learned.
enum CardStage: Hashable, Sendable {
    case new, learning, every(days: Int), learned
}

/// The stage of each word card and of the word, for My words, the Learn
/// button and E10.
struct WordStatus: Hashable, Sendable {
    enum Stage: Hashable, Sendable {
        /// No word card answered yet.
        case new
        case learning
        /// Both word cards at 30 days or more.
        case learned
    }

    let cards: [CardKind: CardStage]
    let stage: Stage
    let isPaused: Bool

    init(_ state: WordLearningState) {
        let ladder = FixedLadder()
        let wordCards = state.wordCards
        cards = Dictionary(wordCards.map { ($0.key.kind, Self.stage(of: $0)) }, uniquingKeysWith: { a, _ in a })
        if wordCards.allSatisfy(\.isNew) {
            stage = .new
        } else if Set(wordCards.map(\.key.kind)) == Set(CardKind.wordKinds), wordCards.allSatisfy(ladder.isLearned) {
            stage = .learned
        } else {
            stage = .learning
        }
        isPaused = state.isPaused
    }

    static func stage(of card: CardState) -> CardStage {
        if card.isNew { return .new }
        if FixedLadder().isLearned(card) { return .learned }
        guard let days = FixedLadder.interval(ofStep: card.step) else { return .learning }
        return .every(days: days)
    }
}

// MARK: - Languages and pairs

/// The learned languages (`learning_languages`).
enum LearningLanguages {
    /// The language the Learn home shows: the stored one when learned, else
    /// the first learned, nil when none.
    static func chosen(stored: String?, learned: [String]) -> String? {
        if let stored, learned.contains(stored) { return stored }
        return learned.first
    }
}

/// A pair tab of the Learn tab (0131, #293): a learned language with its
/// pair, nil for Other (`und`), which has none.
struct PairTab: Identifiable, Equatable {
    let lang: String
    let pair: LearningPair?

    var id: String { lang }

    /// The big flag: the language learned.
    var learnedFlag: LanguageFlag { LanguageFlag.of(lang) }

    /// The small flag before it: the via language; nil when the pair is
    /// learned via itself (English via English) or the tab has no pair.
    var viaFlag: LanguageFlag? {
        guard let pair, pair.via != lang else { return nil }
        return LanguageFlag.of(pair.via)
    }
}

/// What stands for a language on a pair tab (0131, "Pair tabs", #293): a
/// flag, or for a language without one a letter or its code in a circle.
/// The only place that maps languages (ISO 639-3) to flags.
enum LanguageFlag: Equatable {
    /// A flag emoji.
    case emoji(String)
    /// A letter in a circle, for a language that has no flag (Arabic).
    case letter(String)
    /// The language code in a circle: any other language.
    case code(String)

    static let table: [String: LanguageFlag] = [
        "ell": .emoji("\u{1F1EC}\u{1F1F7}"),
        "eng": .emoji("\u{1F1EC}\u{1F1E7}"),
        "spa": .emoji("\u{1F1EA}\u{1F1F8}"),
        "rus": .emoji("\u{1F1F7}\u{1F1FA}"),
        "arb": .letter("\u{0639}"),
    ]

    static func of(_ lang: String) -> LanguageFlag {
        table[lang] ?? .code(lang.uppercased())
    }
}

/// What the pair-tab strip shows (0131, "Pair tabs", #293): which tabs, in
/// which places, and whether "+" or "…" ends the strip. Pure; the strip's
/// layout measures the widths.
struct PairTabFit: Equatable {
    /// Indexes of the tabs shown, left to right. A selected tab that would
    /// be hidden takes the last place, for display only.
    let visible: [Int]
    /// Indexes of the tabs the "…" sheet lists, in order.
    let hidden: [Int]
    /// "+" ends the strip: every tab fits with it.
    let showsAdd: Bool

    /// "…" ends the strip: some tab did not fit.
    var showsMore: Bool { !hidden.isEmpty }

    /// Every tab and "+" when they fit `available`; else the most tabs that
    /// fit before "…" (no "+"), the selected one in the last visible place
    /// when it would be hidden; else the selected tab alone, which the
    /// layout cuts (as it cuts a single tab wider than the strip). `spacing` is the gap between two items.
    static func fit(tabWidths: [CGFloat], addWidth: CGFloat, moreWidth: CGFloat, available: CGFloat,
                    selected: Int?, spacing: CGFloat = 0) -> PairTabFit {
        let count = tabWidths.count
        let all = Array(0..<count)
        func width(_ items: [Int], plus extra: CGFloat) -> CGFloat {
            items.reduce(extra) { $0 + tabWidths[$1] } + spacing * CGFloat(items.count)
        }
        if width(all, plus: addWidth) <= available {
            return PairTabFit(visible: all, hidden: [], showsAdd: true)
        }
        // One tab wider than the strip: it is cut, "+" stays.
        if count <= 1 {
            return PairTabFit(visible: all, hidden: [], showsAdd: true)
        }
        let selected = selected.flatMap { all.contains($0) ? $0 : nil }
        func result(_ visible: [Int]) -> PairTabFit {
            PairTabFit(visible: visible, hidden: all.filter { !visible.contains($0) }, showsAdd: false)
        }
        for shown in stride(from: count - 1, through: 1, by: -1) {
            var visible = Array(0..<shown)
            if let selected, selected >= shown {
                visible = Array(0..<(shown - 1)) + [selected]
            }
            if width(visible, plus: moreWidth) <= available {
                return result(visible)
            }
        }
        return result(selected.map { [$0] } ?? (count > 0 ? [0] : []))
    }
}

/// The order of the pair tabs after a drag (#293).
enum PairTabOrder {
    /// The place `dragged` takes in the order once dropped on the leading or
    /// trailing half of `target`; nil when either is not in `order` or they
    /// are the same.
    static func index(of dragged: String, droppedOn target: String, after: Bool, in order: [String]) -> Int? {
        guard dragged != target, order.contains(dragged), order.contains(target) else { return nil }
        let rest = order.filter { $0 != dragged }
        guard let place = rest.firstIndex(of: target) else { return nil }
        return after ? place + 1 : place
    }

    /// `order` with `lang` moved to `index` (clamped); unchanged when
    /// `lang` is not in it.
    static func moving(_ lang: String, to index: Int, in order: [String]) -> [String] {
        guard order.contains(lang) else { return order }
        var rest = order.filter { $0 != lang }
        rest.insert(lang, at: min(max(index, 0), rest.count))
        return rest
    }
}

/// A language learned through another one, its via (0131, "Languages and
/// pairs"): Greek via English is (`ell`, `eng`). A pair exists when a
/// dictionary goes from `lang` into `via`, or it is limited. Cards belong to
/// `lang` alone; the pair decides what is shown and downloaded.
struct LearningPair: Hashable, Sendable {
    let lang: String
    /// The language of explanations (grammar, tips).
    let via: String
    /// The language of meanings and list translations: `via`, except in a
    /// limited pair.
    let meaningsLang: String

    init(lang: String, via: String, meaningsLang: String? = nil) {
        self.lang = lang
        self.via = via
        self.meaningsLang = meaningsLang ?? via
    }

    /// Offered without a dictionary from `lang` into `via` (Kirill,
    /// 2026-11-04): explanations in `via`, meanings in `meaningsLang`. The
    /// picker warns about it.
    var isLimited: Bool { meaningsLang != via }
}

/// The pairs the data offers and the via of each learned language
/// (`learning_via`). Pure: the offered pairs come from the dictionaries and
/// the catalog's limited pairs (`DatabaseService.learningPairs`). A
/// `uiLanguage` is the in-app language's code, `en` or `el`.
enum LearningPairs {
    /// The dictionaries whose senses come first among their pair's when
    /// learning (Kirill, 2026-11-07): El–En · FD before El–En · WN, whose
    /// first senses (κάνω "befriend", βλέπω "date") mislead learners.
    /// Search's Dictionary Order is not changed.
    static let preferredMeaningSources: Set<String> = ["freedict-ell-eng"]

    /// The pairs `dictionaries` give, each with its sources in the order
    /// given: every distinct (`from`, `to`) with both languages known, `und`
    /// left out; then each of `limited` (the catalog's `catalog_pair`, Kirill
    /// 2026-11-04: Greek via Russian, meanings in English) while its
    /// meanings pair is offered, with that pair's dictionaries, and no
    /// dictionary makes it a full pair.
    static func offered(_ dictionaries: [(source: String, from: String?, to: String?)],
                        limited: [LearningPair]) -> [LearningPair: [String]] {
        var pairs: [LearningPair: [String]] = [:]
        for dictionary in dictionaries {
            guard let from = dictionary.from, let to = dictionary.to,
                  ![from, to].contains(where: { $0.isEmpty || $0 == "und" }) else { continue }
            let pair = LearningPair(lang: from, via: to)
            if pairs[pair]?.contains(dictionary.source) != true {
                pairs[pair, default: []].append(dictionary.source)
            }
        }
        for pair in limited where pair.isLimited && pair.via != "und"
            && pairs[LearningPair(lang: pair.lang, via: pair.via)] == nil {
            pairs[pair] = pairs[LearningPair(lang: pair.lang, via: pair.meaningsLang)]
        }
        return pairs
    }

    /// The UI language's ISO 639-3 code as the dictionaries write it:
    /// `el` is `ell`, `ar` is `arb`.
    static func code(ofUILanguage uiLanguage: String) -> String {
        let base = uiLanguage.split(separator: "-").first.map(String.init) ?? uiLanguage
        return uiLanguageCodes[base] ?? base
    }

    private static let uiLanguageCodes = ["en": "eng", "el": "ell", "es": "spa", "ru": "rus", "ar": "arb"]

    /// The via a language gets when it is chosen: the UI language when that
    /// pair is offered, limited or not (a Russian UI learns Greek via
    /// Russian, Kirill 2026-11-04), else English when offered, else the
    /// first via by code; nil when the language has no pair.
    static func defaultVia(for lang: String, offered: some Collection<LearningPair>, uiLanguage: String) -> String? {
        let vias = Set(offered.filter { $0.lang == lang }.map(\.via))
        let ui = code(ofUILanguage: uiLanguage)
        if vias.contains(ui) { return ui }
        if vias.contains("eng") { return "eng" }
        return vias.min()
    }

    /// The pair of a learned language: its stored via's while offered, else
    /// its default via's; nil when the language has no pair. With no via
    /// stored, the pair "Learn %@ via %@?" offers.
    static func pair(for lang: String, stored: [String: String], offered: some Collection<LearningPair>,
                     uiLanguage: String) -> LearningPair? {
        func pair(via: String?) -> LearningPair? { offered.first { $0.lang == lang && $0.via == via } }
        return pair(via: stored[lang]) ?? pair(via: defaultVia(for: lang, offered: offered, uiLanguage: uiLanguage))
    }

    /// The vias offered for `lang`, as the Settings menu lists them: the
    /// default first, then the others by `name`.
    static func vias(for lang: String, offered: some Collection<LearningPair>, uiLanguage: String,
                     name: (String) -> String = { $0 }) -> [String] {
        guard let first = defaultVia(for: lang, offered: offered, uiLanguage: uiLanguage) else { return [] }
        let others = Set(offered.filter { $0.lang == lang && $0.via != first }.map(\.via))
        return [first] + byName(others, name)
    }

    /// The picker's rows: the pairs of the languages not learned. Languages
    /// with built-in lists first, then the others, each group by `name`;
    /// within a language, its vias as `vias(for:)` orders them.
    static func pickerRows(offered: some Collection<LearningPair>, withLists: Set<String>, learned: [String],
                           uiLanguage: String, name: (String) -> String = { $0 }) -> [LearningPair] {
        let languages = Set(offered.map(\.lang)).subtracting(learned)
        let ordered = byName(languages.intersection(withLists), name) + byName(languages.subtracting(withLists), name)
        return ordered.flatMap { lang in
            vias(for: lang, offered: offered, uiLanguage: uiLanguage, name: name).compactMap { via in
                offered.first { $0.lang == lang && $0.via == via }
            }
        }
    }

    /// Where a word's entry and meaning are looked up: the pair's
    /// dictionaries in Dictionary Order, then the rest of Dictionary Order,
    /// enabled sources first in each part (`enabled` nil: all enabled), and
    /// among the pair's enabled or disabled ones `preferredMeaningSources`
    /// first. A pair dictionary missing from the order follows the pair's
    /// others.
    static func sourceOrder(pair: LearningPair, pairSources: [LearningPair: [String]], dictionaryOrder: [String],
                            enabled: Set<String>? = nil) -> [String] {
        let own = pairSources[pair] ?? []
        let order = dictionaryOrder + own.filter { !dictionaryOrder.contains($0) }
        let isOwn = Set(own)
        func isOn(_ source: String) -> Bool { enabled?.contains(source) ?? true }
        func isPreferred(_ source: String) -> Bool { isOwn.contains(source) && preferredMeaningSources.contains(source) }
        return [true, false].flatMap { own in
            [true, false].flatMap { on in
                [true, false].flatMap { preferred in
                    order.filter { isOwn.contains($0) == own && isOn($0) == on && isPreferred($0) == preferred }
                }
            }
        }
    }

    /// `codes` by `name`, alike names by code.
    private static func byName(_ codes: Set<String>, _ name: (String) -> String) -> [String] {
        codes.map { (code: $0, name: name($0)) }
            .sorted {
                switch $0.name.localizedStandardCompare($1.name) {
                case .orderedAscending: return true
                case .orderedDescending: return false
                case .orderedSame: return $0.code < $1.code
                }
            }
            .map(\.code)
    }
}

// MARK: - Statistics (0166, #163)
//
// The numbers of 0166, "The numbers, defined": pure, over the answer log's
// rows or the store's grouped counts, and tested without a database. SQL
// stays in `DatabaseService` ("Learning statistics").

extension LearnDay {
    /// Midnight UTC of the day: days are counted in UTC, where every day has
    /// 24 hours.
    private var utcDate: Date {
        let parts = rawValue.split(separator: "-").map { Int($0)! }
        return Self.calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))!
    }

    /// Whole days from `self` to `other`: positive when `other` is later.
    func days(to other: LearnDay) -> Int {
        Self.calendar.dateComponents([.day], from: utcDate, to: other.utcDate).day!
    }

    /// Monday, the first day of an ISO week, whatever the locale's first
    /// weekday: the Gregorian weekday numbers do not depend on the locale.
    var isMonday: Bool { Self.calendar.component(.weekday, from: utcDate) == 2 }

    /// The days from `start` through `end`, oldest first; empty when `end`
    /// is earlier.
    static func range(_ start: LearnDay, through end: LearnDay) -> [LearnDay] {
        guard start <= end else { return [] }
        var days: [LearnDay] = []
        days.reserveCapacity(start.days(to: end) + 1)
        var date = start.utcDate
        let last = end.utcDate
        while date <= last {
            days.append(LearnDay(date: date, calendar: calendar))
            date = calendar.date(byAdding: .day, value: 1, to: date)!
        }
        return days
    }
}

/// One answer of the log, as the statistics read it (`learn_review`).
struct ReviewRow: Hashable, Sendable {
    let word: WordKey
    let kind: CardKind
    let outcome: Outcome
    /// The answer that started its word (`introduced = 1`).
    var introduced = false
    var durationMs = 0
    /// `''` for word cards; E5: `<tense>.<voice>`, for a drill run's
    /// summary by tense (#168).
    var facet = ""
}

/// Answers and right answers (right or accent) of a group.
struct Tally: Hashable, Sendable {
    var answers = 0
    var right = 0

    var wrong: Int { answers - right }
    /// Right ÷ all; nil without answers.
    var accuracy: Double? { answers > 0 ? Double(right) / Double(answers) : nil }

    static func + (lhs: Tally, rhs: Tally) -> Tally {
        Tally(answers: lhs.answers + rhs.answers, right: lhs.right + rhs.right)
    }

    static func += (lhs: inout Tally, rhs: Tally) { lhs = lhs + rhs }
}

/// The numbers of a set of answers: a day of one language (Today), a run
/// (0131's summary) or a day of the chart. Today and a summary use this one
/// function, so they always agree.
struct ReviewSummary: Hashable, Sendable {
    /// An answer counts for at most 60 s of time.
    static let durationCapMs = 60_000

    /// Rows of every kind.
    var exercises = 0
    /// Right and accent rows.
    var right = 0
    /// Rows with `introduced = 1`: a word counts on the day of its first
    /// answer, once.
    var newWords = 0
    /// Distinct words with a recognition or production row,
    /// `introduced = 0`, and no `introduced = 1` row among the same rows: a
    /// word started today is new, never also reviewed (PM, 2026-11-04).
    var reviewedWords = 0
    /// The sum of `duration_ms`, each capped at 60 s.
    var timeMs = 0

    /// Right ÷ all; nil without answers.
    var accuracy: Double? { Tally(answers: exercises, right: right).accuracy }

    static func of(_ rows: [ReviewRow]) -> ReviewSummary {
        var summary = ReviewSummary()
        var reviewed = Set<WordKey>(), started = Set<WordKey>()
        for row in rows {
            summary.exercises += 1
            if row.outcome.isRight { summary.right += 1 }
            if row.introduced {
                summary.newWords += 1
                started.insert(row.word)
            } else if CardKind.wordKinds.contains(row.kind) {
                reviewed.insert(row.word)
            }
            summary.timeMs += min(max(row.durationMs, 0), durationCapMs)
        }
        summary.reviewedWords = reviewed.subtracting(started).count
        return summary
    }
}

/// One active day of the log, every language (`DatabaseService.dayCounts`).
struct DayCount: Hashable, Sendable {
    var exercises = 0
    var right = 0
    /// Capped at 60 s per answer, as `ReviewSummary.timeMs`.
    var timeMs = 0
    var newWords = 0
}

/// A day of the 30-day chart.
struct DayPoint: Hashable, Sendable {
    let day: LearnDay
    let exercises: Int
}

/// The last 30 days: today and the 29 days before. The chart, the accuracy,
/// the hardest words and the forecast's pace use this window.
enum DailySeries {
    static let length = 30

    /// The window's first day.
    static func start(today: LearnDay) -> LearnDay { today.adding(days: -(length - 1)) }

    /// Exercises per day, oldest first, today last; days without answers
    /// are 0.
    static func last30(_ counts: [LearnDay: Int], today: LearnDay) -> [DayPoint] {
        LearnDay.range(start(today: today), through: today).map { DayPoint(day: $0, exercises: counts[$0] ?? 0) }
    }
}

// MARK: Streak

/// A day of the streak calendar.
enum DayMark: String, Sendable {
    /// The day's goal was met.
    case met
    /// Missed, saved by a freeze: the streak stayed.
    case frozen
    /// Missed: the streak went to 0, or stayed at 0.
    case missed
    /// Today, goal not met yet: not a miss before the day ends.
    case open
    /// Before the first answer, or after today.
    case none
}

/// The streak as of today (`Streak.compute`).
struct StreakState: Hashable, Sendable {
    var current = 0
    var best = 0
    /// Freezes in stock today, 0 to 3.
    var freezes = 0
    /// Every day from the first day with answers through today.
    var marks: [LearnDay: DayMark] = [:]

    func mark(on day: LearnDay) -> DayMark { marks[day] ?? DayMark.none }
}

/// The daily goal's streak (Kirill, 2026-10-22 and 2026-11-03). Weeks run
/// Monday to Sunday:
/// - a day whose goal is met adds 1;
/// - a missed day spends a freeze when one is in stock and the streak is
///   above 0: the streak stays;
/// - a missed day with no freeze, or with a streak of 0: the streak is 0;
/// - every Monday adds a freeze, up to 3 in stock; a first week that starts
///   after Monday has none;
/// - today counts once its goal is met and is no miss before it ends.
enum Streak {
    static let maxFreezes = 3

    /// - Parameters:
    ///   - counts: exercises per day, every language (`dayCounts`).
    ///   - goals: the goal in force when each past day ended (`learn_day`);
    ///     a day without one uses `currentGoal`.
    ///   - currentGoal: today's goal, the current setting.
    static func compute(counts: [LearnDay: Int], goals: [LearnDay: Int], currentGoal: Int,
                        today: LearnDay) -> StreakState {
        var state = StreakState()
        guard let first = counts.filter({ $0.value > 0 }).keys.min() else { return state }
        for day in LearnDay.range(first, through: today) {
            if day.isMonday {
                state.freezes = min(state.freezes + 1, maxFreezes)
            }
            let goal = day == today ? currentGoal : (goals[day] ?? currentGoal)
            let mark: DayMark
            if (counts[day] ?? 0) >= goal {
                state.current += 1
                mark = .met
            } else if day == today {
                mark = .open
            } else if state.current > 0 && state.freezes > 0 {
                state.freezes -= 1
                mark = .frozen
            } else {
                state.current = 0
                mark = .missed
            }
            state.marks[day] = mark
            state.best = max(state.best, state.current)
        }
        return state
    }
}

// MARK: Accuracy

/// Accuracy by direction over the last 30 days.
struct DirectionAccuracy: Hashable, Sendable {
    /// Match the pairs included: its rows are recognition rows.
    var recognition = Tally()
    var production = Tally()
}

enum Accuracy {
    /// Recognition and production from tallies grouped by card kind;
    /// conjugation rows are left out.
    static func byDirection(_ tallies: [CardKind: Tally]) -> DirectionAccuracy {
        DirectionAccuracy(recognition: tallies[.recognition] ?? Tally(), production: tallies[.production] ?? Tally())
    }

    /// The tense of an E5 facet `<tense>.<voice>`: the part before the dot,
    /// or the whole facet without one.
    static func tense(ofFacet facet: String) -> String {
        facet.firstIndex(of: ".").map { String(facet[..<$0]) } ?? facet
    }

    /// Conjugation tallies by facet, merged by tense: both voices of a tense
    /// are one group. E5 orders and names the tenses.
    static func byTense(_ facets: [String: Tally]) -> [String: Tally] {
        var tenses: [String: Tally] = [:]
        for (facet, tally) in facets { tenses[tense(ofFacet: facet), default: Tally()] += tally }
        return tenses
    }

    /// The conjugation rows of `rows` tallied by facet: with `byTense`, a
    /// drill run's summary by tense (0132, #168), from the run's log rows.
    static func byFacet(_ rows: [ReviewRow]) -> [String: Tally] {
        var facets: [String: Tally] = [:]
        for row in rows where row.kind == .conjugation {
            facets[row.facet, default: Tally()] += Tally(answers: 1, right: row.outcome.isRight ? 1 : 0)
        }
        return facets
    }
}

// MARK: Hardest words

/// A word or a verb with its answers in the window, for the hardest words
/// and the hardest verbs.
struct HardWord: Hashable, Sendable {
    let key: WordKey
    /// Shown: the stored term, else the key's word.
    let term: String
    /// The list's translation; `""` = the entry's meaning.
    let translation: String
    /// The language of `translation`, as `LearnWord.translationLang`: #164
    /// picks the meaning in the pair's meanings language with it.
    let translationLang: String
    /// Opens the Definition; nil for a word without an entry.
    let entry: EntryKey?
    let tally: Tally
    /// The log id of its latest wrong answer: a larger id is later.
    let latestMistake: Int64
    /// The list's part of speech, as `LearnWord.partOfSpeech`: its meaning
    /// is the one the exercises show (#320).
    var partOfSpeech = ""
}

enum HardestWords {
    static let wordLimit = 20
    static let verbLimit = 10

    /// The words with at least one mistake: most wrong first, then lower
    /// accuracy, then the latest mistake; at most `limit`.
    static func rank(_ words: [HardWord], limit: Int) -> [HardWord] {
        let ranked = words.filter { $0.tally.wrong > 0 }.sorted { a, b in
            if a.tally.wrong != b.tally.wrong { return a.tally.wrong > b.tally.wrong }
            // a.right / a.answers < b.right / b.answers, without division.
            let lhs = a.tally.right * b.tally.answers, rhs = b.tally.right * a.tally.answers
            if lhs != rhs { return lhs < rhs }
            if a.latestMistake != b.latestMistake { return a.latestMistake > b.latestMistake }
            return (a.key.lang, a.key.word) < (b.key.lang, b.key.word)
        }
        return Array(ranked.prefix(max(limit, 0)))
    }
}

// MARK: Entries that leave learning (#471)

/// A list entry whose term has a bracket or a slash is a phrase with an
/// optional part or an alternative, "(μου) αρέσει" or "Σε/Σας παρακαλώ!", not a
/// word (0131, "Entries that leave learning"). It stays on the Lists screen.
/// Learning never takes it: not as a new word, not in a run, not as an
/// option; the progress of its list does not count it. Only a list entry
/// leaves: a word that is in My words stays, with its cards and progress,
/// also when a list enrolled it first.
enum LeavesLearning {
    /// The marks: round, square and curly brackets, and the slash.
    static let marks: [Unicode.Scalar] = ["(", ")", "[", "]", "{", "}", "/"]

    /// Whether `term`, as a list writes it, has one of the marks. It tests
    /// Unicode scalars, as SQLite's `instr` does: a mark with a combining
    /// accent after it is one `Character`, not equal to the mark.
    static func term(_ term: String) -> Bool {
        term.unicodeScalars.contains { marks.contains($0) }
    }

    /// The same test in SQL on the `learn_word` row `alias`: a list word
    /// (`list_id` set) whose `term` has a mark, and that My words does not
    /// hold now. A word enrolled from a list and saved to My words later keeps
    /// its `list_id`, so the test asks My words itself (the last term, only
    /// for a marked row). Built from `marks`, so Swift and SQL agree.
    /// `instr` is exact: no case, no collation.
    static func sql(_ alias: String) -> String {
        """
        (\(alias).list_id IS NOT NULL AND (\(sql(termIn: "\(alias).term")))
         AND NOT EXISTS (SELECT 1 FROM (\(LearningSQL.myWordsKeys)) mw WHERE mw.lang = \(alias).lang AND mw.word = \(alias).word))
        """
    }

    /// The mark test alone, in SQL, on the text `column` (a list item's
    /// `term`, a dictionary headword).
    static func sql(termIn column: String) -> String {
        marks.map { "instr(\(column), '\($0)') > 0" }.joined(separator: " OR ")
    }

    /// The test in SQL for the card `alias`: its word is such a list word.
    static func sql(cardOf alias: String) -> String {
        "EXISTS (SELECT 1 FROM learn_word x WHERE x.lang = \(alias).lang AND x.word = \(alias).word AND \(sql("x")))"
    }
}

extension WordListItem {
    /// An entry of a built-in or imported list whose term has a bracket or a
    /// slash (`LeavesLearning`). My words' entries are the learner's own pick.
    var leavesLearning: Bool {
        listID.kind != .myWords && LeavesLearning.term(term)
    }
}

// MARK: List progress and forecast

/// A list's progress over its distinct words (0166): E3's list keys and the
/// language's word states (`DatabaseService.wordStates(lang:)`).
struct ListProgress: Hashable, Sendable {
    enum Stage: Hashable, Sendable {
        /// No cards, paused, or no word card answered yet, as `WordStatus`
        /// (PM, 2026-11-04).
        case new
        /// Unpaused, a word card answered, not learned.
        case learning
        /// Both word cards at 30 days or more.
        case learned
    }

    /// The list's distinct words, in list order.
    let words: [WordKey]
    let new: Int
    let learning: Int
    let learned: Int
    /// The day each started word was started on (`introduced_day`), oldest
    /// first.
    let startedDays: [LearnDay]

    var total: Int { words.count }

    /// Words started from `since` through `today`.
    func startedCount(since: LearnDay, through today: LearnDay) -> Int {
        startedDays.filter { $0 >= since && $0 <= today }.count
    }

    static func stage(of state: WordLearningState?) -> Stage {
        guard let state, !state.wordCards.isEmpty, !state.isPaused,
              !state.wordCards.allSatisfy(\.isNew) else { return .new }
        let ladder = FixedLadder()
        let cards = state.wordCards
        if Set(cards.map(\.key.kind)) == Set(CardKind.wordKinds), cards.allSatisfy(ladder.isLearned) {
            return .learned
        }
        return .learning
    }

    /// `items` may repeat a word: it counts once.
    static func of(items: [WordKey], states: [WordKey: WordLearningState]) -> ListProgress {
        var seen = Set<WordKey>()
        let words = items.filter { seen.insert($0).inserted }
        var counts: [Stage: Int] = [:]
        var startedDays: [LearnDay] = []
        for word in words {
            counts[stage(of: states[word]), default: 0] += 1
            if let day = states[word]?.word.introducedDay { startedDays.append(day) }
        }
        return ListProgress(words: words, new: counts[.new] ?? 0, learning: counts[.learning] ?? 0,
                            learned: counts[.learned] ?? 0, startedDays: startedDays.sorted())
    }
}

/// When a list is all learned, both cards at 30 days (Kirill, 2026-11-03).
/// An empty list has none (`days` returns nil): the forecast is hidden.
enum Forecast: Hashable, Sendable {
    /// All learned in about this many days, 1 or more: "~1 day", never
    /// "~0 days" (PM, 2026-11-04).
    case days(Int)
    /// New words left and none started in the window: "Start learning to
    /// see a forecast".
    case noPace
    /// "All learned".
    case done

    /// Days from a new card's first right answer to learned: 1 + 3 + 7 + 14.
    static var newWordDays: Int { daysToLearned(step: 0) }

    /// The intervals from the rung above `step` up to the last rung below
    /// learned (14 days): 25 on rung 0, 0 on rung 4.
    private static func daysToLearned(step: Int) -> Int {
        let learningRungs = FixedLadder.intervals.prefix { $0 < FixedLadder.learnedInterval }
        return learningRungs.dropFirst(max(step, 0)).reduce(0, +)
    }

    /// A card's days until learned: its days until due plus the rungs left
    /// below learned; 0 once learned.
    static func daysToLearned(_ card: CardState, today: LearnDay) -> Int {
        guard !FixedLadder().isLearned(card) else { return 0 }
        return max(0, today.days(to: card.dueDay)) + daysToLearned(step: card.step)
    }

    /// - an empty list: nil, no forecast (PM, 2026-11-04);
    /// - pace: words of the list started in the last 30 days ÷ 30, or ÷ the
    ///   days since its first started word, today included, when fewer;
    /// - a learning word needs the larger of its cards' `daysToLearned`;
    /// - no new words: the learning words' largest, at least 1, or `.done`;
    /// - new words and no pace: `.noPace`;
    /// - else the larger of `ceil(new ÷ pace) + 25` and the learning words'
    ///   largest.
    static func days(progress: ListProgress, states: [WordKey: WordLearningState], today: LearnDay) -> Forecast? {
        guard progress.total > 0 else { return nil }
        let learning = progress.words.compactMap { word -> Int? in
            guard let state = states[word], ListProgress.stage(of: state) == .learning else { return nil }
            return state.wordCards.map { daysToLearned($0, today: today) }.max()
        }.max()
        guard progress.new > 0 else { return learning.map { .days(max($0, 1)) } ?? .done }
        let started = progress.startedCount(since: DailySeries.start(today: today), through: today)
        guard started > 0, let first = progress.startedDays.first else { return .noPace }
        let window = min(DailySeries.length, max(first.days(to: today) + 1, 1))
        // ceil(new ÷ (started ÷ window)), in integers.
        let newDays = (progress.new * window + started - 1) / started + newWordDays
        return .days(max(newDays, learning ?? 0))
    }
}

// MARK: Word status on the Definition screen (#165)

extension LearnDay {
    /// "12 Dec" in the in-app language, Gregorian; with the year when it
    /// is not `today`'s.
    func shortDate(locale: Locale, today: LearnDay) -> String {
        var style = Date.FormatStyle(date: .omitted, time: .omitted, locale: locale, calendar: Self.calendar,
                                     timeZone: Self.calendar.timeZone).day().month(.abbreviated)
        if rawValue.prefix(4) != today.rawValue.prefix(4) { style = style.year() }
        return utcDate.formatted(style)
    }
}

/// A word's learning status under the part of speech (0166, "Word status
/// on the Definition screen"), composed with the in-app language's bundle:
///
///     Learning · next review tomorrow
///     Recognition: every 7 days · Production: learning
///     3 mistakes
///
/// - learned: "Learned · next review 12 Dec", then its cards and mistakes;
/// - started, not learned: "Learning", with the earlier due day of its two
///   cards: "today" (also when overdue), "tomorrow" or a short date;
/// - new: "New · not started yet", alone;
/// - paused, or without word cards: nothing.
///
/// Mistakes are every wrong answer on the two cards, ever; the line shows
/// from 1. In a right-to-left language each line starts with U+200F (#119).
enum WordStatusText {
    static func lines(state: WordLearningState, errors: Int, today: LearnDay, locale: Locale) -> [String] {
        let status = WordStatus(state)
        let cards = state.wordCards.sorted { order($0.key.kind) < order($1.key.kind) }
        guard let due = cards.map(\.dueDay).min(), !status.isPaused else { return [] }
        let bundle = SettingsViewModel.localizedBundle(for: locale)
        let mark = locale.language.characterDirection == .rightToLeft ? "\u{200F}" : ""
        func text(_ key: String) -> String { bundle.localizedString(forKey: key, value: key, table: nil) }
        func text(_ key: String, _ argument: String) -> String {
            String(format: text(key), locale: locale, argument)
        }

        guard status.stage != .new else { return [mark + text("status.new")] }
        let date = due <= today ? text("status.today")
            : due == today.adding(days: 1) ? text("status.tomorrow")
            : due.shortDate(locale: locale, today: today)
        var lines = [mark + text(status.stage == .learned ? "status.learned %@" : "status.learning %@", date)]
        lines.append(mark + cards.map { card in
            text(card.key.kind == .recognition ? "status.recognition %@" : "status.production %@",
                 stage(WordStatus.stage(of: card), bundle: bundle, locale: locale))
        }.joined(separator: " · "))
        if errors > 0 {
            lines.append(mark + String(localized: "status.mistakes \(errors)", bundle: bundle, locale: locale))
        }
        return lines
    }

    /// A card's stage in a sentence: "new", "learning", "every 7 days",
    /// "learned".
    private static func stage(_ stage: CardStage, bundle: Bundle, locale: Locale) -> String {
        switch stage {
        case .new: return bundle.localizedString(forKey: "status.card.new", value: nil, table: nil)
        case .learning: return bundle.localizedString(forKey: "status.card.learning", value: nil, table: nil)
        case .learned: return bundle.localizedString(forKey: "status.card.learned", value: nil, table: nil)
        case let .every(days): return String(localized: "status.card.every \(days)", bundle: bundle, locale: locale)
        }
    }

    /// Recognition first, then production.
    private static func order(_ kind: CardKind) -> Int {
        CardKind.wordKinds.firstIndex(of: kind) ?? CardKind.wordKinds.count
    }
}

// MARK: - Conjugation drill: tenses and levels (0132, #167)
//
// 0132-conjugation-drill.md, "Tenses and levels", "Verbs" and "Questions and
// options". Every form the drill asks or offers is a form of #144's tables
// (`ParadigmLayout.VoiceForms`), except the θα / να + present fallback of a
// verb without a dependent stem (Kirill, 2026-11-04).

/// A tense of the drill, in the tables' order (#144). The raw values are
/// ASCII without a dot: they are the first part of a card's facet, which
/// E10 groups on.
enum ConjugationTense: String, CaseIterable, Sendable {
    case present, imperfect, aorist, future
    case imperativeContinuous, imperativeSimple
    case futureContinuous, perfect, pluperfect, futurePerfect
    case subjunctiveContinuous, subjunctiveSimple

    typealias Person = ParadigmLayout.Person

    /// The tense as the drill, the statistics and the grammar topics name
    /// it (Kirill's terms, 2026-11-07, 0133): "Aorist", "Future perfect"
    /// from #144's labels; a tense or mood with its form, "Future: simple
    /// form", "Subjunctive: continuous form", from `drill.tense.*`.
    func title(locale: Locale) -> String {
        guard let label else {
            return SettingsViewModel.localizedString("drill.tense.\(rawValue)", locale: locale)
        }
        return label.title(locale: locale)
    }

    /// #144's label of a tense named by one word; nil for the six named
    /// with their form.
    private var label: FormLabel? {
        switch self {
        case .present: return .present
        case .imperfect: return .imperfect
        case .aorist: return .aorist
        case .perfect: return .perfect
        case .pluperfect: return .pluperfect
        case .futurePerfect: return .futurePerfect
        case .future, .futureContinuous, .imperativeContinuous, .imperativeSimple,
             .subjunctiveContinuous, .subjunctiveSimple: return nil
        }
    }

    /// The persons the tense has: εσύ and εσείς for the imperatives.
    var persons: [Person] {
        switch self {
        case .imperativeContinuous, .imperativeSimple: return [.secondSingular, .secondPlural]
        default: return Person.allCases
        }
    }

    /// The forms of `person` in this tense of `voice`, in table order. The
    /// simple tenses are the cells; the others are #144's generated forms.
    /// A voice with a present and no dependent form (είμαι, έχω) takes θα and
    /// να + the present as its Future and simple Subjunctive, and has no
    /// continuous ones of its own (Kirill, 2026-11-04).
    func forms(_ voice: ParadigmLayout.VoiceForms, _ person: Person) -> [String] {
        forms(voice, person, lacksDependent: Self.lacksDependent(voice))
    }

    /// `forms(_:_:)` with `lacksDependent(voice)` given, for a whole table.
    func forms(_ voice: ParadigmLayout.VoiceForms, _ person: Person, lacksDependent: Bool) -> [String] {
        switch self {
        case .present: return voice.forms(.present, person)
        case .imperfect: return voice.forms(.imperfect, person)
        case .aorist: return voice.forms(.aorist, person)
        case .imperativeContinuous: return voice.forms(.imperativeContinuous, person)
        case .imperativeSimple: return voice.forms(.imperativeSimple, person)
        case .future: return lacksDependent ? voice.futureContinuous(person) : voice.future(person)
        case .subjunctiveSimple: return lacksDependent ? voice.subjunctiveContinuous(person) : voice.subjunctiveSimple(person)
        case .futureContinuous: return lacksDependent ? [] : voice.futureContinuous(person)
        case .subjunctiveContinuous: return lacksDependent ? [] : voice.subjunctiveContinuous(person)
        case .perfect: return voice.perfect(person)
        case .pluperfect: return voice.pluperfect(person)
        case .futurePerfect: return voice.futurePerfect(person)
        }
    }

    /// The other aspect of the tense (0408, #413; `TWIN_TENSES` of
    /// `build_examples.py`, both ways): the continuous future and the future,
    /// the continuous and the simple subjunctive, the continuous and the
    /// simple imperative, the imperfect and the aorist. nil for the others.
    var twin: ConjugationTense? {
        switch self {
        case .futureContinuous: return .future
        case .future: return .futureContinuous
        case .subjunctiveContinuous: return .subjunctiveSimple
        case .subjunctiveSimple: return .subjunctiveContinuous
        case .imperativeContinuous: return .imperativeSimple
        case .imperativeSimple: return .imperativeContinuous
        case .imperfect: return .aorist
        case .aorist: return .imperfect
        case .present, .perfect, .pluperfect, .futurePerfect: return nil
        }
    }

    /// The tenses built on the aorist stem (#363), where an irregular aorist
    /// shows: the aorist, the simple future, subjunctive and imperative, and
    /// the perfect tenses (aorist infinitive).
    static let aoristStem: Set<ConjugationTense> = [
        .aorist, .future, .subjunctiveSimple, .imperativeSimple, .perfect, .pluperfect, .futurePerfect,
    ]

    /// A voice with present forms and no dependent form.
    static func lacksDependent(_ voice: ParadigmLayout.VoiceForms) -> Bool {
        func has(_ slot: ParadigmLayout.FiniteSlot) -> Bool {
            Person.allCases.contains { !voice.forms(slot, $0).isEmpty }
        }
        return has(.present) && !has(.dependent)
    }
}

// MARK: - What a form is for (0132, #329)

/// The ⓘ after the drill's tense line (#329): what the tense is for and
/// one Greek example. The examples are Greek in every UI language, so
/// they live here; the explanations and the examples' translations are
/// UI strings, `drill.tenseInfo.<tense>`, `.example1` and `.example2`.
extension ConjugationTense {
    /// Two Greek examples with different verbs; the popover shows the first
    /// with no form of the asked verb (`exampleIndex(avoiding:)`).
    var examples: [String] {
        switch self {
        case .present: return ["Μένω στην Αθήνα.", "Πίνουμε καφέ κάθε πρωί."]
        case .imperfect: return ["Διάβαζα όταν ήρθες.", "Παίζαμε στο πάρκο κάθε μέρα."]
        case .aorist: return ["Χθες έγραψα ένα γράμμα.", "Πήγαμε στη θάλασσα."]
        case .future: return ["Αύριο θα σου γράψω.", "Θα φάμε στις οκτώ."]
        case .futureContinuous: return ["Θα διαβάζω όλο το βράδυ.", "Θα σου τηλεφωνώ κάθε μέρα."]
        case .subjunctiveSimple: return ["Θέλω να σου πω κάτι.", "Πρέπει να φύγουμε τώρα."]
        case .subjunctiveContinuous: return ["Μου αρέσει να διαβάζω.", "Πρέπει να πίνεις πολύ νερό."]
        case .imperativeSimple: return ["Κλείσε την πόρτα, σε παρακαλώ.", "Ανοίξτε τα βιβλία σας."]
        case .imperativeContinuous: return ["Πίνε πολύ νερό.", "Διαβάζετε κάθε μέρα!"]
        case .perfect: return ["Έχω δει αυτή την ταινία.", "Έχουμε φάει."]
        case .pluperfect: return ["Είχα φάει όταν ήρθες.", "Το τρένο είχε φύγει."]
        case .futurePerfect: return ["Ως το βράδυ θα έχω τελειώσει.", "Θα έχουμε φύγει πριν έρθεις."]
        }
    }

    /// The catalog key of what the tense is for: `drill.tenseInfo.aorist`.
    var infoKey: String { "drill.tenseInfo.\(rawValue)" }

    /// The catalog key of `examples[index]`'s translation:
    /// `drill.tenseInfo.aorist.example1`.
    func exampleKey(_ index: Int) -> String { "\(infoKey).example\(index + 1)" }

    /// The first example with no form of `verb`, in any tense, voice or
    /// person the drill knows (`forms(_:_:)` of every person of its drilled
    /// voices, generated forms included); nil when every example has one.
    /// Every person also for an impersonal verb, whose `cells`, questions
    /// and options keep αυτός only (follow-up 4).
    func exampleIndex(avoiding verb: DrillVerb) -> Int? {
        Self.firstExample(examples, avoiding: verb.voices.values.flatMap { voice in
            let lacksDependent = Self.lacksDependent(voice)
            return Self.allCases.flatMap { tense in
                tense.persons.flatMap { tense.forms(voice, $0, lacksDependent: lacksDependent) }
            }
        })
    }

    /// The first of `examples` none of whose words is the last word of one
    /// of `forms` (έγραψα; γράψει of έχω γράψει), words compared lowercased,
    /// without punctuation, in NFC; nil when every example has one.
    static func firstExample(_ examples: [String], avoiding forms: some Sequence<String>) -> Int? {
        let taken = Set(forms.compactMap { form in
            form.split(whereSeparator: \.isWhitespace).last.map { exampleWord(String($0)) }
        })
        return examples.firstIndex { example in
            !example.split(whereSeparator: \.isWhitespace).contains { taken.contains(exampleWord(String($0))) }
        }
    }

    /// A word as the example rule compares it: lowercased, without
    /// punctuation, in NFC.
    static func exampleWord(_ word: String) -> String {
        let letters = word.precomposedStringWithCanonicalMapping.lowercased().unicodeScalars
            .filter { !CharacterSet.punctuationCharacters.contains($0) }
        return String(String.UnicodeScalarView(letters)).precomposedStringWithCanonicalMapping
    }
}

/// A tense in a voice: one drill card per verb (0131, "For E5"), a
/// `CardKind.conjugation` card whose `CardKey.facet` is `rawValue`.
struct ConjugationFacet: Hashable, Sendable {
    let tense: ConjugationTense
    let voice: ParadigmLayout.Voice

    init(_ tense: ConjugationTense, _ voice: ParadigmLayout.Voice) {
        self.tense = tense
        self.voice = voice
    }

    /// `<tense>.<voice>`: `aorist.active`, `present.passive`.
    var rawValue: String { "\(tense.rawValue).\(voice.rawValue)" }

    init?(rawValue: String) {
        let parts = rawValue.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 2,
              let tense = ConjugationTense(rawValue: String(parts[0])),
              let voice = ParadigmLayout.Voice(rawValue: String(parts[1])) else { return nil }
        self.init(tense, voice)
    }
}

/// The key of a drill cell in a pack's `example_word` (0132, "Example in the
/// answer panel"; 0134, "Drill examples"): `κάνω|imperativeSimple.active|2sg`,
/// in NFC. Pure.
enum DrillExampleKey {
    /// The card's word, so πάω reads πηγαίνω's cells and ντύνομαι its own.
    static func word(verb: DrillVerb, facet: ConjugationFacet, person: ParadigmLayout.Person) -> String {
        "\(verb.word)|\(facet.rawValue)|\(person.rawValue)".precomposedStringWithCanonicalMapping
    }

    /// The parts of a key (DEBUG `-drillPlan`), nil when it is not one.
    static func parse(_ key: String) -> (word: String, facet: ConjugationFacet, person: ParadigmLayout.Person)? {
        let parts = key.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
        guard parts.count == 3, !parts[0].isEmpty, let facet = ConjugationFacet(rawValue: parts[1]),
              let person = ParadigmLayout.Person(rawValue: parts[2]) else { return nil }
        return (parts[0].precomposedStringWithCanonicalMapping, facet, person)
    }
}

/// A tense level after the ΚΕΓ syllabus: each level adds tenses, and the
/// drill asks every tense up to its level. It never selects verbs.
enum DrillLevel: String, CaseIterable, Comparable, Sendable {
    case a1 = "A1", a2 = "A2", b1 = "B1", b2 = "B2"

    static func < (lhs: DrillLevel, rhs: DrillLevel) -> Bool {
        lhs.order < rhs.order
    }

    private var order: Int { Self.allCases.firstIndex(of: self) ?? 0 }

    /// The facets of a verb up to this level, its main voice first, each
    /// voice in the tables' order ("Levels"):
    /// - main voice active: A1 present, aorist, future, simple subjunctive
    ///   and imperative; B1 the imperfect and the continuous ones; B2 the
    ///   perfect tenses;
    /// - main voice passive (passive forms only): nothing at A1, then the
    ///   same tenses a level later for the A1 set (A1 is active only);
    /// - the passive of a verb with both voices (`hasPassive`): the present
    ///   at A2, the continuous future and subjunctive at B1, the rest at B2.
    func facets(mainVoice: ParadigmLayout.Voice, hasPassive: Bool) -> [ConjugationFacet] {
        var result = ConjugationTense.allCases
            .filter { Self.mainLevel(of: $0, voice: mainVoice) <= self }
            .map { ConjugationFacet($0, mainVoice) }
        if mainVoice == .active && hasPassive {
            result += ConjugationTense.allCases
                .filter { Self.passiveLevel(of: $0) <= self }
                .map { ConjugationFacet($0, .passive) }
        }
        return result
    }

    /// The tenses up to this level in any voice, in the tables' order: the
    /// Conjugation screen's list (#168). A1: the present, aorist, future and
    /// the simple subjunctive and imperative; B1 adds the imperfect and the
    /// continuous ones; B2 the perfect tenses.
    var tenses: [ConjugationTense] {
        let facets = facets(mainVoice: .active, hasPassive: true) + facets(mainVoice: .passive, hasPassive: false)
        let present = Set(facets.map(\.tense))
        return ConjugationTense.allCases.filter(present.contains)
    }

    /// The level that adds `tense` in the main voice.
    static func mainLevel(of tense: ConjugationTense, voice: ParadigmLayout.Voice) -> DrillLevel {
        let level: DrillLevel
        switch tense {
        case .present, .aorist, .future, .subjunctiveSimple, .imperativeSimple: level = .a1
        case .imperfect, .futureContinuous, .subjunctiveContinuous, .imperativeContinuous: level = .b1
        case .perfect, .pluperfect, .futurePerfect: level = .b2
        }
        // A1 is active only: a verb with passive forms only starts at A2.
        return voice == .passive ? max(level, .a2) : level
    }

    /// The level that adds `tense` in the passive of a verb with both voices.
    static func passiveLevel(of tense: ConjugationTense) -> DrillLevel {
        switch tense {
        case .present: return .a2
        case .futureContinuous, .subjunctiveContinuous: return .b1
        default: return .b2
        }
    }
}

/// What the drill asks, from the preferences (0132, "Tenses and levels"):
/// the checked built-in Greek lists choose the verbs, the highest of them
/// (or "Tenses up to", which only raises it) the tenses.
enum DrillScope {
    /// Kirill's Greek series (0130). There is no B2 list: B2 is a tense level only.
    static let series = "ky-ell"

    /// The series' lists by level, in level order.
    static let lists: [(id: WordListID, level: DrillLevel)] = [
        ("ky-ell-a1", .a1), ("ky-ell-a2", .a2), ("ky-ell-b1", .b1),
    ]

    /// The built-in Greek lists among `checked`, in level order. Imported
    /// lists never feed the drill.
    static func greekLists(checked: Set<WordListID>) -> [WordListID] {
        lists.map(\.id).filter(checked.contains)
    }

    /// The highest checked list's level, or A1 when none is checked.
    static func floor(checked: Set<WordListID>) -> DrillLevel {
        lists.filter { checked.contains($0.id) }.map(\.level).max() ?? .a1
    }

    /// The tense level: the stored "Tenses up to", which only raises the floor.
    static func tenseLevel(checked: Set<WordListID>, stored: DrillLevel?) -> DrillLevel {
        let floor = Self.floor(checked: checked)
        return max(stored ?? floor, floor)
    }

    /// The segments of "Tenses up to": the floor up to B2.
    static func offeredLevels(checked: Set<WordListID>) -> [DrillLevel] {
        let floor = Self.floor(checked: checked)
        return DrillLevel.allCases.filter { $0 >= floor }
    }
}

// MARK: - Conjugation drill: verbs (0132, #167)

/// A verb the drill asks, with the voices it drills.
struct DrillVerb: Equatable, Sendable {
    typealias Voice = ParadigmLayout.Voice
    typealias Person = ParadigmLayout.Person

    /// The card's word (NFC): the lemma, or a list word that is the passive
    /// of another verb's table (ντύνομαι in ντύνω's).
    let word: String
    /// The word the prompt shows: the main voice's present εγώ (γράφω,
    /// έρχομαι, πηγαίνω), αυτός for an impersonal verb (πρέπει), else `word`.
    let citation: String
    /// In the meanings language of Greek's pair (0131). From a list
    /// (`DatabaseService.drillVerbs(lists:meaningsLang:)`): the list's
    /// translation when it is in that language, else empty.
    let translation: String
    /// The list it came from, 1 … 3 (A1 … B1); nil from the Definition screen.
    let listLevel: Int?
    let rank: Int?
    let seq: Int
    /// Active, or the passive for a verb with passive forms only: its
    /// questions carry the "passive" note.
    let mainVoice: Voice
    /// Only the voices drilled.
    let voices: [Voice: ParadigmLayout.VoiceForms]
    /// Every finite form of the main voice is in the third person
    /// (πρέπει), or the list gives the word in the third person (υπάρχει,
    /// #330): only αυτός is asked, offered and shown.
    let isImpersonal: Bool
    /// Every non-empty cell of the drilled voices, generated forms included
    /// (`ConjugationTense.forms`), with its forms folded: computed once, so
    /// building questions folds nothing. An impersonal verb has its αυτός
    /// cells only, so its options and its tense table never use another
    /// person (#330).
    let cells: [ConjugationFacet: [Person: Cell]]

    struct Cell: Equatable, Sendable {
        /// In table order; the first is the one offered.
        let forms: [String]
        /// Each form folded (`ConjugationQuestionBuilder.fold`).
        let keys: [String]
    }

    init(word: String, citation: String, translation: String, listLevel: Int?, rank: Int?, seq: Int,
         mainVoice: Voice, voices: [Voice: ParadigmLayout.VoiceForms], isImpersonal: Bool) {
        self.word = word
        self.citation = citation
        self.translation = translation
        self.listLevel = listLevel
        self.rank = rank
        self.seq = seq
        self.mainVoice = mainVoice
        self.voices = voices
        self.isImpersonal = isImpersonal
        // #362: no imperative cell, of either form or voice, for a verb
        // whose imperative Greeks hardly use (θέλω). `voices` keep the forms.
        let asksImperative = !Self.noImperative.contains(word)
        var cells: [ConjugationFacet: [Person: Cell]] = [:]
        for (voice, voiceForms) in voices {
            let lacksDependent = ConjugationTense.lacksDependent(voiceForms)
            // #373: no passive voice asks a continuous imperative. The simple one
            // is asked in the passive of a verb with both voices only for
            // `passiveImperative`, and for εσείς only for `passiveImperativePlural`.
            let isActiveVerbsPassive = mainVoice == .active && voice == .passive
            let pluralOnly = isActiveVerbsPassive && Self.passiveImperativePlural.contains(word)
            for tense in ConjugationTense.allCases where asksImperative || !Self.imperatives.contains(tense) {
                if voice == .passive && tense == .imperativeContinuous { continue }
                if isActiveVerbsPassive && tense == .imperativeSimple
                    && !Self.passiveImperative.contains(word) && !pluralOnly { continue }
                for person in tense.persons where !isImpersonal || person == .thirdSingular {
                    if pluralOnly && tense == .imperativeSimple && person != .secondPlural { continue }
                    let forms = tense.forms(voiceForms, person, lacksDependent: lacksDependent)
                    guard !forms.isEmpty else { continue }
                    let keys = forms.map(ConjugationQuestionBuilder.fold)
                    cells[ConjugationFacet(tense, voice), default: [:]][person] = Cell(forms: forms, keys: keys)
                }
            }
        }
        self.cells = cells
    }

    /// The card words of the verbs the drill never asks, offers or shows an
    /// imperative (#362; kyukhin 2026-11-23, after a native speaker's read):
    /// orders Greeks hardly give (θέλησε). 83 verbs, by 0132's groups:
    /// the issue's, the A1 and A2 verbs #365 skipped, the B1 proposals and
    /// kyukhin's two. `drill_cells.py` has the same list (`NO_IMPERATIVE`).
    static let noImperative: Set<String> = Set([
        // The issue's (24).
        "θέλω", "μπορώ", "αρέσω", "νομίζω", "σημαίνω", "απορώ",
        "υπάρχω", "αρκώ", "μοιάζω", "κοστίζω", "διαρκώ", "λήγω", "αποτελώ", "αντιστοιχώ", "περισσεύω", "κατοικώ",
        "πεινάω", "διψάω", "πονάω", "αρρωσταίνω", "νυστάζω", "κρυώνω", "πεθαίνω",
        "ξημερώνω",
        // Skipped by #365 in every simple-imperative cell (16).
        "επιθυμώ", "ελπίζω", "ενδιαφέρω", "συμπαθώ", "φοβάμαι", "χρειάζομαι", "νευριάζω", "τρελαίνομαι",
        "λείπω", "περιλαμβάνω",
        "παθαίνω", "πνίγομαι", "γεννάω", "αργώ", "καταφέρνω",
        "αστράφτω",
        // B1 (41) and kyukhin's two (χωράω, βρομάω).
        "εννοώ", "ανησυχώ", "βαριέμαι", "απελπίζομαι", "αγχώνομαι", "ενοχλώ", "αισιοδοξώ",
        "αξίζω", "ανήκω", "χρωστάω", "διαφέρω", "εξαρτώμαι", "αποτελούμαι", "προέρχομαι", "συμβολίζω", "χωράω",
        "ιδρώνω", "αιμορραγώ", "ζαλίζομαι", "χασμουριέμαι", "γερνάω", "σαπίζω", "αναρρώνω", "κουράζομαι",
        "γεννιέμαι", "κινδυνεύω", "φταίω", "βρομάω",
        "δύω", "πνέω",
        "ακούγομαι", "συνεχίζομαι", "δημιουργούμαι", "συμπεριλαμβάνομαι", "αναπτύσσομαι", "παράγομαι",
        "βραβεύομαι", "εκδηλώνομαι", "συζητιέμαι", "καταστρέφομαι", "διατηρούμαι", "παρασκευάζομαι",
        "θεραπεύομαι",
    ].map(\.precomposedStringWithCanonicalMapping))

    /// The card words of the verbs with both voices whose passive keeps its
    /// simple imperative in the drill (#373; kyukhin 2026-12-11): the εσύ form
    /// is in real Greek text (19, group F), or kyukhin kept Claude's proposal
    /// (10, group C). No other verb with both voices asks, offers or shows a
    /// passive imperative, and no passive asks the continuous one. `voices` keep
    /// every form. `drill_cells.py` has the same list (`PASSIVE_IMPERATIVE`).
    static let passiveImperative: Set<String> = Set([
        // F (19).
        "αφήνω", "φέρνω", "χάνω", "κρατάω", "πιάνω", "μαζεύω", "καλύπτω", "συνδέω", "εξηγώ", "βεβαιώνω", "στρώνω", "κοιτάω",
        "εξαφανίζω", "παραδίδω", "συγκεντρώνω", "στηρίζω", "βολεύω", "φανερώνω", "σκεπάζω",
        // C (10).
        "γράφω", "συστήνω", "σερβίρω", "σκουπίζω", "προστατεύω", "κερνάω", "γυμνάζω", "ξυρίζω", "λούζω", "χτενίζω",
        // The reviewer's four with both cells (4).
        "οργανώνω", "τακτοποιώ", "τυλίγω", "βάφω",
    ].map(\.precomposedStringWithCanonicalMapping))

    /// The card words of the verbs whose passive keeps only the simple
    /// imperative for εσείς (#373; reciprocal verbs: the εσύ form is not said).
    /// `drill_cells.py` has the same list (`PASSIVE_IMPERATIVE_PLURAL`).
    static let passiveImperativePlural: Set<String> = Set([
        "γνωρίζω", "χωρίζω", "φιλάω", "αγκαλιάζω",
    ].map(\.precomposedStringWithCanonicalMapping))

    /// The tenses `noImperative` leaves out.
    private static let imperatives: Set<ConjugationTense> = [.imperativeContinuous, .imperativeSimple]

    private init(copying verb: DrillVerb, translation: String) {
        word = verb.word
        citation = verb.citation
        self.translation = translation
        listLevel = verb.listLevel
        rank = verb.rank
        seq = verb.seq
        mainVoice = verb.mainVoice
        voices = verb.voices
        isImpersonal = verb.isImpersonal
        cells = verb.cells
    }

    /// The same verb with `translation` (#168: Practise on Definition reads
    /// the meaning of the drilled word, πηγαίνω for πάω, once it is known).
    func translated(_ translation: String) -> DrillVerb {
        DrillVerb(copying: self, translation: translation)
    }

    /// A verb whose main voice is active and that also drills its passive.
    var hasPassive: Bool { mainVoice == .active && voices[.passive] != nil }

    /// One cell; nil when it has no form.
    func cell(_ facet: ConjugationFacet, _ person: Person) -> Cell? {
        cells[facet]?[person]
    }

    /// The forms of one cell, generated forms included.
    func forms(_ facet: ConjugationFacet, _ person: Person) -> [String] {
        cell(facet, person)?.forms ?? []
    }

    /// The drill verb of `word` and the table the Definition rule gives it
    /// (#144); nil when no level has a question for it.
    /// - Own table: the lemma, in its main voice, plus the passive when the
    ///   main voice is active and the passive has a present.
    /// - Linked table (the word is a form or an alternative of the table's
    ///   verb): the voices in which the word is a finite cell. Passive only
    ///   (ντύνομαι in ντύνω's): the word itself, passive as its main voice.
    ///   Active (πάω in πηγαίνω's): the table's lemma, as if it was given.
    ///   Neither (a participle listed as a verb): no verb.
    /// - `listTerm`, the list item's term: when it gives the main voice's
    ///   present αυτός (υπάρχει for υπάρχω, "(δεν) πειράζει" for πειράζω), the
    ///   verb is impersonal and cited as listed; when it gives the passive εγώ
    ///   of a verb whose active has only the third person (νοιάζομαι), the
    ///   verb is that passive, in every person (#330).
    static func make(word: String, paradigm: LemmaParadigm, translation: String,
                     listLevel: Int? = nil, rank: Int? = nil, seq: Int = 0, listTerm: String? = nil) -> DrillVerb? {
        guard paradigm.pos == "verb" else { return nil }
        let word = word.precomposedStringWithCanonicalMapping
        let all = ParadigmLayout.voiceForms(paradigm.cells)
        // The voices in which a linked word is a finite cell of the table.
        let linkedVoices = Set(paradigm.cells.compactMap { cell -> Voice? in
            guard paradigm.isLinked, cell.form == word, let match = ParadigmLayout.verbSlot(of: cell.tags),
                  case .finite = match.slot else { return nil }
            return match.voice
        })
        let key: String
        var main: Voice
        var voices: [Voice: ParadigmLayout.VoiceForms] = [:]
        if !paradigm.isLinked || linkedVoices.contains(.active) {
            key = paradigm.word
            main = ParadigmLayout.mainVoice(all)
            voices[main] = all[main]
            let passivePresent = Person.allCases.contains { !(all[.passive]?.forms(.present, $0).isEmpty ?? true) }
            if main == .active && passivePresent { voices[.passive] = all[.passive] }
            // #330: listed by its passive εγώ while its active has only the
            // third person (νοιάζομαι; νοιάζει, νοιάζουν), the verb is that
            // passive, in every person, as for a verb with passive forms only.
            let activePersons = all[.active]?.persons ?? []
            if main == .active, let listTerm, let passive = all[.passive], !activePersons.isEmpty,
               activePersons.isSubset(of: [.thirdSingular, .thirdPlural]),
               passive.forms(.present, .firstSingular).contains(where: { listWord($0) == listWord(listTerm) }) {
                main = .passive
                voices = [.passive: passive]
            }
        } else if linkedVoices.contains(.passive) {
            key = word
            main = .passive
            voices[.passive] = all[.passive]
        } else {
            return nil
        }
        let persons = voices[main]?.persons ?? []
        var isImpersonal = !persons.isEmpty && persons.isSubset(of: [.thirdSingular, .thirdPlural])
        var cited = voices[main]?.forms(.present, isImpersonal ? .thirdSingular : .firstSingular).first
        if let listTerm, let given = thirdPerson(listTerm: listTerm, voices[main]) {
            isImpersonal = true
            cited = given
        }
        let verb = DrillVerb(word: key, citation: cited ?? key, translation: translation, listLevel: listLevel,
                             rank: rank, seq: seq, mainVoice: main, voices: voices, isImpersonal: isImpersonal)
        // Levels add up, so B2 has every question a lower level has.
        return ConjugationQuestionBuilder.hasQuestion(verb: verb, level: .b2) ? verb : nil
    }

    /// The present αυτός form of `voice` that a list term gives (#330): the
    /// term without its parenthesised parts, punctuation and case
    /// ("(δεν) πειράζει" → πειράζει); nil when it gives another form.
    static func thirdPerson(listTerm: String, _ voice: ParadigmLayout.VoiceForms?) -> String? {
        let given = listWord(listTerm)
        return voice?.forms(.present, .thirdSingular).first { listWord($0) == given }
    }

    /// Whether a list term gives `verb` in its plain form, its citation or
    /// another form of its present εγώ (υπάρχω; προτιμώ for προτιμάω;
    /// "(Σε/Σας) παρακαλώ!" for παρακαλώ), not in the third person (#330).
    /// The pool prefers such a word: υπάρχω, listed after υπάρχει, makes
    /// the verb whole.
    static func isPlainForm(listTerm: String, of verb: DrillVerb) -> Bool {
        let main = verb.voices[verb.mainVoice]
        guard thirdPerson(listTerm: listTerm, main) == nil else { return false }
        let given = listWord(listTerm)
        return ([verb.citation] + (main?.forms(.present, .firstSingular) ?? [])).contains { listWord($0) == given }
    }

    /// A list term as `thirdPerson(listTerm:_:)` compares it: without
    /// parenthesised parts and punctuation, lowercased, in NFC, its words
    /// joined by one space.
    static func listWord(_ term: String) -> String {
        var depth = 0
        var kept = String.UnicodeScalarView()
        for scalar in term.precomposedStringWithCanonicalMapping.lowercased().unicodeScalars {
            if scalar == "(" { depth += 1; continue }
            if scalar == ")" { depth = max(depth - 1, 0); continue }
            if depth == 0 && !CharacterSet.punctuationCharacters.contains(scalar) { kept.append(scalar) }
        }
        return String(kept).split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// The pool with each passive drilled once (#169): an active verb drops
    /// its passive when a verb of the pool drills that same passive as its
    /// own, the list word linked to it (ντύνω and ντύνομαι). So ντύνομαι's
    /// questions, with the "passive" note, are the only ones on those forms,
    /// and no two cards ask them. The order is kept; a verb left with no
    /// question goes.
    static func droppingSharedPassives(_ verbs: [DrillVerb]) -> [DrillVerb] {
        // The passives drilled as a main voice, by their present εγώ.
        var own: [String: [ParadigmLayout.VoiceForms]] = [:]
        for verb in verbs where verb.mainVoice == .passive {
            guard let passive = verb.voices[.passive] else { continue }
            own[passive.forms(.present, .firstSingular).first ?? "", default: []].append(passive)
        }
        guard !own.isEmpty else { return verbs }
        return verbs.compactMap { verb in
            guard verb.hasPassive, let passive = verb.voices[.passive],
                  own[passive.forms(.present, .firstSingular).first ?? ""]?.contains(passive) == true
            else { return verb }
            let active = DrillVerb(word: verb.word, citation: verb.citation, translation: verb.translation,
                                   listLevel: verb.listLevel, rank: verb.rank, seq: verb.seq, mainVoice: verb.mainVoice,
                                   voices: verb.voices.filter { $0.key == .active }, isImpersonal: verb.isImpersonal)
            return ConjugationQuestionBuilder.hasQuestion(verb: active, level: .b2) ? active : nil
        }
    }
}

// MARK: - Conjugation drill: questions and options (0132, #167)

/// One question: "γράφω · Aorist · εγώ" and four options.
struct ConjugationQuestion: Sendable {
    typealias Person = ParadigmLayout.Person

    let verb: DrillVerb
    let facet: ConjugationFacet
    let person: Person
    /// Four options: the right one and three distractors, shuffled.
    let options: [String]
    let rightIndex: Int
    /// Every form of the asked cell; each one is right (γράφτηκα / γράφηκα).
    let rightForms: [String]
    /// The whole tense by person, every form, for the feedback.
    let tenseRows: [(person: Person, forms: [String])]
    /// For each option, the cell it was taken from (#299); the right
    /// option's is the question's.
    let optionSlots: [Slot]

    /// A cell of a verb's tenses: a tense and voice, and a person.
    struct Slot: Hashable, Sendable {
        let facet: ConjugationFacet
        let person: Person
    }

    /// The passive of a verb with both voices shows "passive" in a tense line.
    func showsVoice(of slot: Slot) -> Bool { slot.facet.voice == .passive && verb.mainVoice == .active }

    /// A verb with passive forms only: the "passive" note next to the tense.
    var showsPassiveNote: Bool { verb.mainVoice == .passive }
    /// The "irregular" note (#363): the aorist-stem form of a verb that
    /// "Irregular aorists" lists. Set by the run when it publishes the question.
    var showsIrregularNote = false
    /// 0408, #413: the cell's sentence with the asked form as a gap; nil for
    /// the question as before. With a gap the tense line, ⓘ, person and notes
    /// wait for the answer.
    var gap: SentenceGap?
    /// The passive of a verb with both voices: "passive" in the tense line.
    var showsVoice: Bool { facet.voice == .passive && verb.mainVoice == .active }
    /// 0408, #408: the options (`choice`), or a text field (`typed`), by the answer
    /// mode. Set by the run when it publishes the question.
    var input = Question.Input.choice
}

// MARK: - Conjugation drill: typed answers (0408, #408)

extension ConjugationQuestion {
    /// What the feedback shows as the right answer: the form the example shows (#389),
    /// else the cell's first form.
    var rightAnswer: String { options[rightIndex] }

    /// The log's exercise: `conjugation`, `conjugation_gap`, and the same with `_typed` for a typed question.
    var exercise: ExerciseKind {
        switch (gap != nil, input) {
        case (false, .choice): return .conjugation
        case (false, .typed): return .conjugationTyped
        case (true, .choice): return .conjugationGap
        case (true, .typed): return .conjugationGapTyped
        }
    }

    /// Grades a typed answer by 0131's checker. Every form of the asked cell is right
    /// (two spellings of one form, say); another form than `rightAnswer` is `isOtherForm`.
    func grade(_ typed: String, mode: AnswerMode, isFirstTry: Bool = false) -> TypedGrade {
        AnswerChecker.grade(typed, expected: rightAnswer, otherForms: rightForms, lang: ConjugationPlanner.lang,
                            mode: mode, isFirstTry: isFirstTry)
    }

    /// Every right form after `normalize`: the nearest of them is the typed line's.
    var acceptedForms: [String] {
        AnswerChecker.acceptedForms(expected: rightAnswer, otherForms: rightForms, lang: ConjugationPlanner.lang)
    }

    /// #472: the same forms with the leading article kept, for the typed line.
    var acceptedKeptForms: [String] {
        AnswerChecker.acceptedForms(expected: rightAnswer, otherForms: rightForms, lang: ConjugationPlanner.lang,
                                    keepsArticle: true)
    }
}

extension ConjugationQuestion {
    /// The last word of `text`, lowercased, without punctuation and after an
    /// elided clitic glued to it (σ'αγαπώ is αγαπώ); accents are kept.
    private static func lastWord(of text: String) -> String {
        let word = text.split(whereSeparator: { $0.isWhitespace }).last.map(String.init) ?? ""
        let tail = word.split(whereSeparator: { "'’ʼ".contains($0) }).last.map(String.init) ?? word
        return String(String.UnicodeScalarView(tail.unicodeScalars.filter { CharacterSet.letters.contains($0) })).lowercased()
    }

    /// The one of `rightForms` the sentence's highlight shows (#389): the form
    /// whose last word is the span's last word, ignoring case. nil when the
    /// span is empty or outside the text, or no form or several match.
    func shownForm(in sentence: ExampleSentence) -> String? {
        Self.shownForm(in: sentence, among: rightForms)
    }

    static func shownForm(in sentence: ExampleSentence, among forms: [String]) -> String? {
        let scalars = Array(sentence.text.unicodeScalars)
        guard sentence.form.lowerBound >= 0, sentence.form.lowerBound < sentence.form.upperBound,
              sentence.form.upperBound <= scalars.count else { return nil }
        var span = String.UnicodeScalarView()
        span.append(contentsOf: scalars[sentence.form])
        let shown = lastWord(of: String(span))
        guard !shown.isEmpty else { return nil }
        let matches = forms.filter { lastWord(of: $0) == shown }
        return matches.count == 1 ? matches[0] : nil
    }

    /// A copy whose right option is the form the sentence shows (#389).
    /// Unchanged for no sentence, no shown form, or the form already asked;
    /// the distractors, `rightIndex` and `optionSlots` stay as built.
    func following(_ sentence: ExampleSentence?) -> ConjugationQuestion {
        guard let sentence, let form = shownForm(in: sentence), options.indices.contains(rightIndex),
              options[rightIndex] != form else { return self }
        var copy = options
        copy[rightIndex] = form
        var question = ConjugationQuestion(verb: verb, facet: facet, person: person, options: copy,
                                           rightIndex: rightIndex, rightForms: rightForms,
                                           tenseRows: tenseRows, optionSlots: optionSlots)
        question.showsIrregularNote = showsIrregularNote
        question.gap = gap
        question.input = input
        return question
    }
}

/// Builds the drill's questions (0132, "Questions and options"). Pure.
enum ConjugationQuestionBuilder {
    typealias Person = ParadigmLayout.Person
    typealias Voice = ParadigmLayout.Voice

    static let distractorCount = 3

    /// The question of one cell at tense level `level`, or nil when the cell
    /// is empty or has fewer than 3 distractors:
    /// 1. the right option is the cell's first form; its other forms are right too;
    /// 2. candidates, each a cell's first form: A, the same person in another
    ///    facet of the level; B, the same facet in another person; C, another
    ///    facet of the level in another person; D, the asked voice's other
    ///    tenses outside the level, any person;
    /// 3. a candidate that folds like a right form or a taken option is dropped;
    /// 4. one from A, one from B, the third from A ∪ B; gaps from C, then D;
    /// 5. the options are shuffled with `rng`.
    ///
    /// `excluding` (0408, #413) are cells whose forms no option takes: a
    /// candidate that folds like one of their forms is dropped, as it does
    /// for the asked cell's. The gap question leaves out the forms that
    /// also fit its translation.
    static func build<G: RandomNumberGenerator>(verb: DrillVerb, facet: ConjugationFacet, person: Person,
                                                level: DrillLevel, excluding: Set<ConjugationQuestion.Slot> = [],
                                                rng: inout G) -> ConjugationQuestion? {
        guard let asked = verb.cell(facet, person), let right = asked.forms.first else { return nil }
        let rightForms = asked.forms
        let levelFacets = facets(of: verb, level: level)
        let persons = Person.allCases
        typealias Candidate = (form: String, key: String, slot: ConjugationQuestion.Slot)
        func first(_ facet: ConjugationFacet, _ person: Person) -> Candidate? {
            verb.cell(facet, person).map { ($0.forms[0], $0.keys[0], .init(facet: facet, person: person)) }
        }
        let otherFacets = levelFacets.filter { $0 != facet }
        let otherPersons = persons.filter { $0 != person }
        let groupA = otherFacets.compactMap { first($0, person) }
        let groupB = otherPersons.compactMap { first(facet, $0) }
        // A ∪ B, then C and D, which are read only when A and B run short.
        let fills: [() -> [Candidate]] = [
            { groupA + groupB },
            { otherFacets.flatMap { other in otherPersons.compactMap { first(other, $0) } } },
            { outside(levelFacets, voice: facet.voice).flatMap { other in persons.compactMap { first(other, $0) } } },
        ]

        var taken = Set(asked.keys)
        for slot in excluding {
            taken.formUnion(verb.cell(slot.facet, slot.person)?.keys ?? [])
        }
        var picked: [(form: String, slot: ConjugationQuestion.Slot)] = []
        /// Picks one candidate of `group` at random, if any is left.
        func pick(_ group: [Candidate]) -> Bool {
            var keys = Set<String>()
            let left = group.filter { !taken.contains($0.key) && keys.insert($0.key).inserted }
            guard !left.isEmpty else { return false }
            let candidate = left[randomIndex(left.count, using: &rng)]
            picked.append((candidate.form, candidate.slot))
            taken.insert(candidate.key)
            return true
        }
        _ = pick(groupA)
        _ = pick(groupB)
        for fill in fills where picked.count < distractorCount {
            let candidates = fill()
            while picked.count < distractorCount, pick(candidates) {}
        }
        guard picked.count == distractorCount else { return nil }

        var choices = [(form: right, slot: ConjugationQuestion.Slot(facet: facet, person: person))] + picked
        shuffle(&choices, using: &rng)
        let options = choices.map(\.form)
        let tenseRows: [(person: Person, forms: [String])] = facet.tense.persons.compactMap { row in
            let forms = verb.forms(facet, row)
            return forms.isEmpty ? nil : (row, forms)
        }
        return ConjugationQuestion(verb: verb, facet: facet, person: person, options: options,
                                   rightIndex: options.firstIndex(of: right) ?? 0, rightForms: rightForms,
                                   tenseRows: tenseRows, optionSlots: choices.map(\.slot))
    }

    /// The level's facets of `verb` with the persons that build a question:
    /// a form, three distractors, never the cited cell (the main voice's
    /// present εγώ, or αυτός for an impersonal verb), and only αυτός for an
    /// impersonal verb. The planner, the verb count and Practise use it.
    static func questions(verb: DrillVerb, level: DrillLevel) -> [(facet: ConjugationFacet, persons: [Person])] {
        var rule = AskRule(verb: verb, level: level)
        let levelFacets = rule.levelFacets
        return levelFacets.compactMap { facet in
            let persons = facet.tense.persons.filter { rule.builds(facet, $0) }
            return persons.isEmpty ? nil : (facet, persons)
        }
    }

    /// Whether `questions(verb:level:)` has any; stops at the first.
    static func hasQuestion(verb: DrillVerb, level: DrillLevel) -> Bool {
        var rule = AskRule(verb: verb, level: level)
        let levelFacets = rule.levelFacets
        return levelFacets.contains { facet in facet.tense.persons.contains { rule.builds(facet, $0) } }
    }

    /// Which cells of a level `questions` lists.
    private struct AskRule {
        let verb: DrillVerb
        let levelFacets: [ConjugationFacet]
        private let cited: ConjugationFacet
        private let citedPerson: Person
        private var candidateKeys: [Voice: Set<String>] = [:]

        init(verb: DrillVerb, level: DrillLevel) {
            self.verb = verb
            levelFacets = ConjugationQuestionBuilder.facets(of: verb, level: level)
            cited = ConjugationFacet(.present, verb.mainVoice)
            citedPerson = verb.isImpersonal ? .thirdSingular : .firstSingular
        }

        /// Every candidate of a question in a voice is the first form of a
        /// level cell or of a cell outside the level in that voice (A ∪ B ∪
        /// C ∪ D), and the asked cell's own is right. So a question builds
        /// when at least 3 of these keys fold like no right form.
        mutating func builds(_ facet: ConjugationFacet, _ person: Person) -> Bool {
            if verb.isImpersonal && person != .thirdSingular { return false }
            if facet == cited && person == citedPerson { return false }
            guard let cell = verb.cell(facet, person) else { return false }
            let candidates = keys(facet.voice)
            // The right keys take out at most as many candidates as they are.
            if candidates.count >= cell.keys.count + distractorCount { return true }
            return candidates.count - Set(cell.keys).filter(candidates.contains).count >= distractorCount
        }

        private mutating func keys(_ voice: Voice) -> Set<String> {
            if let cached = candidateKeys[voice] { return cached }
            let result = Set((levelFacets + outside(levelFacets, voice: voice)).flatMap { facet in
                Person.allCases.compactMap { verb.cell(facet, $0)?.keys[0] }
            })
            candidateKeys[voice] = result
            return result
        }
    }

    /// The level's facets in the voices `verb` drills.
    static func facets(of verb: DrillVerb, level: DrillLevel) -> [ConjugationFacet] {
        level.facets(mainVoice: verb.mainVoice, hasPassive: verb.hasPassive).filter { verb.voices[$0.voice] != nil }
    }

    /// The tenses of `voice` that are not among `levelFacets` (group D).
    private static func outside(_ levelFacets: [ConjugationFacet], voice: Voice) -> [ConjugationFacet] {
        ConjugationTense.allCases.map { ConjugationFacet($0, voice) }.filter { !levelFacets.contains($0) }
    }

    /// Options that read alike once accents, case and final sigma are
    /// folded are one option (0131's rule, as its `AnswerChecker.fold`,
    /// which #159 adds; until then the drill folds on its own):
    /// lowercased, NFD without nonspacing marks, ς as σ; for Greek forms the
    /// same key as `Search.foldGreek`. A form of Greek letters and spaces is
    /// folded letter by letter from a table of UTF-8 bytes indexed by code
    /// point, many times faster: every verb folds all its forms once
    /// (`DrillVerb.cells`), about 90,000 forms for the three Greek lists.
    static func fold(_ form: String) -> String {
        var bytes: [UInt8] = []
        bytes.reserveCapacity(form.utf8.count)
        for scalar in form.unicodeScalars {
            let value = scalar.value
            if greekLetters.contains(value) {
                bytes.append(contentsOf: foldedGreekLetters[Int(value - greekLetters.lowerBound)])
            } else if greekExtended.contains(value) {
                bytes.append(contentsOf: foldedGreekLetters[greekLetters.count + Int(value - greekExtended.lowerBound)])
            } else if scalar == " " {
                bytes.append(0x20)
            } else {
                return fullFold(form)
            }
        }
        return String(decoding: bytes, as: UTF8.self)
    }

    private static let greekLetters: ClosedRange<UInt32> = 0x0370...0x03FF
    private static let greekExtended: ClosedRange<UInt32> = 0x1F00...0x1FFF

    /// The UTF-8 of `fullFold` of each Greek, then Greek Extended, code point.
    private static let foldedGreekLetters: [[UInt8]] = (Array(greekLetters) + Array(greekExtended)).map { value in
        Unicode.Scalar(value).map { Array(fullFold(String($0)).utf8) } ?? []
    }

    private static func fullFold(_ form: String) -> String {
        var scalars = String.UnicodeScalarView()
        for scalar in form.lowercased().decomposedStringWithCanonicalMapping.unicodeScalars
        where scalar.properties.generalCategory != .nonspacingMark {
            scalars.append(scalar == "\u{03C2}" ? "\u{03C3}" : scalar)
        }
        return String(scalars)
    }

    /// A random index below `count`. Its own, with `shuffle`, so an order
    /// never changes with the standard library's. The planner uses it too.
    static func randomIndex<G: RandomNumberGenerator>(_ count: Int, using rng: inout G) -> Int {
        Int(rng.next() % UInt64(count))
    }

    /// Fisher–Yates.
    private static func shuffle<T, G: RandomNumberGenerator>(_ items: inout [T], using rng: inout G) {
        guard items.count > 1 else { return }
        for i in stride(from: items.count - 1, to: 0, by: -1) {
            items.swapAt(i, randomIndex(i + 1, using: &rng))
        }
    }
}

// MARK: - Exercises (#159)
//
// Meanings, answer checking, distractors and questions: pure, tested
// without a database (0131, "Meanings" and "Questions and answers").

/// A seeded generator for the option order and the distractors, so a run
/// can be replayed (`-learningSeed`). SplitMix64.
struct SplitMix64: RandomNumberGenerator, Sendable {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

/// The meaning shown in exercises, in the meanings language of the word's
/// pair (0131, "Meanings"): the list's translation when it is in that
/// language, else the first sense of the word in the pair's dictionaries,
/// shortened. Never translated into the UI language.
enum Gloss {
    /// A meaning is cut at this many characters.
    static let maxLength = 80

    /// English WordNet, which defines nouns, verbs, adjectives and adverbs
    /// only.
    static let partOfSpeechSources: Set<String> = ["wordnet"]

    /// Whether `source` may give a meaning to a word of `partOfSpeech` (the
    /// list's, comma-separated; `""` = unknown). English WordNet does not,
    /// to a list word none of whose parts of speech it defines: its sense
    /// would belong to another word (he → He "helium", us → US, or → OR;
    /// Kirill, 2026-11-07). Such a word has no meaning in English via
    /// English and is skipped (rule 4).
    static func gives(_ source: String, partOfSpeech: String) -> Bool {
        guard partOfSpeechSources.contains(source), !partOfSpeech.isEmpty else { return true }
        // A determiner alone gives none: WordNet's "a" is a unit of length.
        return labels(partOfSpeech).contains { $0 != "determiner" && !wordNetHeaders($0).isEmpty }
    }

    /// The meaning `source` gives a word of `partOfSpeech` (the list's,
    /// comma-separated; `""` = unknown): in English WordNet, the first sense
    /// of the first section, in WordNet's order, whose part of speech is one
    /// of the word's. So WordNet's first sense stays when its part of speech
    /// is the word's, and is passed over only when it is not (#320: was →
    /// be, a verb, not the noun Be "beryllium"). With no such section, an
    /// unknown part of speech or another dictionary, `short(definition:)`.
    ///
    /// #463: with a `headword` that has no hyphen, a prefix or suffix section
    /// is left out first (`withoutAffixSections`): FreeDict files the suffix
    /// -φέρνω ("ish") in φέρνω, before its verb. "" when nothing else is left.
    static func short(definition: String, source: String, partOfSpeech: String, headword: String? = nil) -> String {
        sense(definition: definition, source: source, partOfSpeech: partOfSpeech, headword: headword).text
    }

    /// A meaning and the affix class of the sense it took (#465).
    struct Sense: Hashable, Sendable {
        let text: String
        /// The sense is in a prefix or suffix section: the sense of a word
        /// part (-able). Only a headword with a hyphen keeps such sections
        /// (#463), so its meaning is no option of another word's question.
        var isAffix = false
    }

    /// `short(definition:source:partOfSpeech:headword:)` with the affix class
    /// of the sense it takes. A WordNet section is never an affix one.
    static func sense(definition: String, source: String, partOfSpeech: String, headword: String? = nil) -> Sense {
        let definition = headword.map { withoutAffixSections(definition, headword: $0) } ?? definition
        guard partOfSpeechSources.contains(source),
              let section = section(of: definition, partOfSpeech: partOfSpeech) else {
            return sense(definition: definition)
        }
        return Sense(text: short(definition: section))
    }

    /// `short(definition:)` of an entry of `headword`, without its prefix and
    /// suffix sections when the headword has no hyphen (#463).
    static func short(definition: String, headword: String) -> String {
        short(definition: withoutAffixSections(definition, headword: headword))
    }

    /// The headers of the sections that give the sense of an affix, as FreeDict
    /// writes them (#463).
    static let affixHeaders: Set<String> = ["prefix", "suffix"]

    /// #463: whether the first section of `definition` is a prefix or suffix
    /// one, so that its meaning is the sense of a word part (-ish). For the
    /// distractor sample, which still draws hyphenated headwords.
    static func startsWithAffixSection(_ definition: String) -> Bool {
        guard let first = definition.split(whereSeparator: \.isNewline)
            .map({ $0.trimmingCharacters(in: .whitespaces) }).first(where: { !$0.isEmpty }),
              isHeader(first) else { return false }
        return affixHeaders.contains(first.dropFirst(2).dropLast(2).trimmingCharacters(in: .whitespaces).lowercased())
    }

    /// #463: `definition` without its prefix and suffix sections (the header
    /// and the lines under it, up to the next blank line or header), when
    /// `headword` has no hyphen: such a section describes a word part (-ish),
    /// which a hyphenated headword (-φέρνω) is, and this one is not. The
    /// definition as it is for a headword with a hyphen. Empty when only
    /// affix sections were there, so the next dictionary gives the meaning.
    /// Pure; the Definition screen reads the whole entry and is not changed.
    static func withoutAffixSections(_ definition: String, headword: String) -> String {
        guard !headword.contains("-") else { return definition }
        var kept: [Substring] = []
        var skipping = false, dropped = false
        for line in definition.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if isHeader(trimmed) {
                skipping = affixHeaders.contains(trimmed.dropFirst(2).dropLast(2).trimmingCharacters(in: .whitespaces).lowercased())
            } else if trimmed.isEmpty, skipping {
                skipping = false
                dropped = true
                continue
            }
            if skipping { dropped = true } else { kept.append(line) }
        }
        return dropped ? kept.joined(separator: "\n") : definition
    }

    /// The lines under the first header (`**verb**`), in the definition's
    /// order, of a part of speech in `partOfSpeech`, up to the next header;
    /// nil when it has none. The list's own order (alphabetical) does not
    /// count.
    static func section(of definition: String, partOfSpeech: String) -> String? {
        var sections: [(header: String, lines: [Substring])] = []
        for line in definition.split(whereSeparator: \.isNewline) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if isHeader(trimmed) {
                let header = trimmed.dropFirst(2).dropLast(2).trimmingCharacters(in: .whitespaces).lowercased()
                sections.append((header, []))
            } else if !sections.isEmpty {
                sections[sections.count - 1].lines.append(line)
            }
        }
        let headers = labels(partOfSpeech).reduce(into: Set<String>()) { $0.formUnion(wordNetHeaders($1)) }
        return sections.first { headers.contains($0.header) }.map { $0.lines.joined(separator: "\n") }
    }

    /// A list's parts of speech, trimmed and lowercased.
    private static func labels(_ partOfSpeech: String) -> [String] {
        partOfSpeech.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
    }

    /// The WordNet headers of a list's part of speech: be-verb, do-verb and
    /// have-verb are verbs, and WordNet's adjective satellites adjectives.
    /// A determiner reads as an adjective, as WordNet files determiners
    /// (all: "quantifier; …"), but alone it gives no meaning (`gives`).
    /// Empty for the parts of speech WordNet does not define (pronoun,
    /// preposition…).
    private static func wordNetHeaders(_ label: String) -> Set<String> {
        switch label {
        case "noun", "verb", "adverb": return [label]
        case "adjective", "determiner": return ["adjective", "adjective satellite"]
        default: return label.hasSuffix("-verb") ? ["verb"] : []
        }
    }

    /// Rule 1: the stored `translation` when it is not empty and in
    /// `meaningsLang`, or an import's (`translationLang` `""`), which shows
    /// in every pair. With no pair (`meaningsLang` nil: Other, rule 3), any
    /// translation. nil: the meaning comes from a dictionary.
    static func listMeaning(translation: String, translationLang: String, meaningsLang: String?) -> String? {
        let translation = translation.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !translation.isEmpty else { return nil }
        guard let meaningsLang, !translationLang.isEmpty else { return translation }
        return translationLang == meaningsLang ? translation : nil
    }

    /// The first sense of a definition:
    /// 1. part-of-speech header lines (`**verb**`) and example lines
    ///    (`*"…"*`) dropped, then the remaining `*` stripped;
    /// 2. the text after `1. `, or else the first non-empty line;
    /// 3. what WordNet's examples left in it dropped (`dropExamples`);
    /// 4. a WordNet-style sense `X — Y` keeps X;
    /// 5. cut at 80 characters, at a space or comma, with "…".
    static func short(definition: String) -> String {
        sense(definition: definition).text
    }

    /// `short(definition:)` with the affix class of its sense (#465): the
    /// header of the section that holds the line it takes is `prefix` or
    /// `suffix`. A section ends at the next header or blank line, as in
    /// `withoutAffixSections`.
    static func sense(definition: String) -> Sense {
        var lines: [(text: String, header: String?)] = []
        var header: String?
        for raw in definition.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline) {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty {
                header = nil
            } else if isHeader(line) {
                header = line.dropFirst(2).dropLast(2).trimmingCharacters(in: .whitespaces).lowercased()
            } else if !isExample(line) {
                let text = line.replacingOccurrences(of: "*", with: "").trimmingCharacters(in: .whitespaces)
                if !text.isEmpty { lines.append((text, header)) }
            }
        }
        let first = lines.first { $0.text.hasPrefix("1. ") }.map { (text: String($0.text.dropFirst(3)), header: $0.header) }
            ?? lines.first ?? (text: "", header: nil)
        var sense = dropExamples(first.text.trimmingCharacters(in: .whitespaces))
        if let dash = sense.range(of: " — ") {
            let head = sense[..<dash.lowerBound].trimmingCharacters(in: .whitespaces)
            if !head.isEmpty { sense = head }
        }
        return Sense(text: cut(sense), isAffix: first.header.map { affixHeaders.contains($0) } ?? false)
    }

    /// What the dictionary build left in a WordNet gloss when it took its
    /// examples out (#320): an attribution (`; - Galsworthy`,
    /// `; -Wordsworth`), the empty `; ;` between examples, an example that
    /// lost one of its quotes (`close in; darkness enclosed him"`: from the
    /// `;` before it on, else the quote), a trailing `e.g.,` after other
    /// text and trailing `;` or `,`. "deserving or inciting pity; ; ; -
    /// Galsworthy" → "deserving or inciting pity". Balanced quotes stay
    /// (`hora "peak"`), and so does a lone "e.g." (π.χ.) or one in a lemma
    /// list before " — ", which runs before the split. With an odd count the
    /// unmatched quote is the last one, so quotes paired before it stay
    /// (`a "quoted" term; usage example"` → `a "quoted" term`).
    static func dropExamples(_ sense: String) -> String {
        var sense = sense
        if sense.filter({ $0 == "\"" }).count % 2 == 1, let quote = sense.lastIndex(of: "\"") {
            if let semicolon = sense[..<quote].lastIndex(of: ";") {
                sense = String(sense[..<semicolon])
            } else {
                sense.remove(at: quote)
            }
        }
        for (pattern, replacement) in [(#";\s*-[^;]*"#, ""), (#";(\s*;)+"#, ";"), (#"[\s;,]+e\.g\.[\s;,]*$"#, ""),
                                       (#"[\s;,]+$"#, "")] {
            sense = sense.replacingOccurrences(of: pattern, with: replacement, options: .regularExpression)
        }
        return sense.trimmingCharacters(in: .whitespaces)
    }

    /// `**verb**`: a part-of-speech header. Also `ExampleLinks`' (#417).
    static func isHeader(_ line: String) -> Bool {
        line.count > 4 && line.hasPrefix("**") && line.hasSuffix("**")
    }

    /// `*"…"*`: an example line, in italics. Also `ExampleLinks`' (#417).
    static func isExample(_ line: String) -> Bool {
        line.count > 2 && line.hasPrefix("*") && !line.hasPrefix("**") && line.hasSuffix("*")
    }

    private static func cut(_ text: String) -> String {
        guard text.count > maxLength else { return text }
        let prefix = text.prefix(maxLength)
        let end = prefix.lastIndex { $0 == " " || $0 == "," } ?? prefix.endIndex
        let head = prefix[..<end].trimmingCharacters(in: CharacterSet(charactersIn: " ,;"))
        return (head.isEmpty ? String(prefix) : head) + "…"
    }
}

// MARK: - Typed answers: the marks and the slip (0408, #442)

/// Where a typed answer differs from an accepted form, letter by letter: an
/// optimal string alignment (Damerau–Levenshtein where no part is edited
/// twice), so a swap of two neighbour letters is one change. Pure.
enum TypedDiff {
    /// One place of the typed line.
    struct Mark: Hashable, Sendable {
        enum Kind: String, Sendable {
            /// The letter is right.
            case same
            /// Underlined: the letter stands in the place of another.
            case changed
            /// Struck through: the form has no letter here.
            case extra
            /// A low line: the form has a letter here, which the answer lacks.
            case missing
        }

        let kind: Kind
        /// The typed letter; empty for a missing one: the marks show the
        /// place, never the right letter.
        let letter: String
    }

    /// The typed answer with its marks: what "You typed: …" shows.
    struct Line: Hashable, Sendable {
        /// The answer after `AnswerChecker.normalize`.
        let typed: String
        let marks: [Mark]

        /// The places that differ: what VoiceOver counts.
        var differing: Int { marks.filter { $0.kind != .same }.count }
    }

    /// The marks of `typed` against `expected`, in reading order (both
    /// after `normalize`; letters are characters, so a letter with its
    /// accent is one).
    static func marks(typed: String, expected: String) -> [Mark] {
        let a = Array(typed), b = Array(expected)
        let d = table(a, b)
        var reversed: [Mark] = []
        var i = a.count, j = b.count
        while i > 0 || j > 0 {
            if i > 0, j > 0 {
                let same = a[i - 1] == b[j - 1]
                if d[i][j] == d[i - 1][j - 1] + (same ? 0 : 1) {
                    reversed.append(Mark(kind: same ? .same : .changed, letter: String(a[i - 1])))
                    i -= 1
                    j -= 1
                    continue
                }
                if i > 1, j > 1, a[i - 1] == b[j - 2], a[i - 2] == b[j - 1], d[i][j] == d[i - 2][j - 2] + 1 {
                    reversed.append(Mark(kind: .changed, letter: String(a[i - 1])))
                    reversed.append(Mark(kind: .changed, letter: String(a[i - 2])))
                    i -= 2
                    j -= 2
                    continue
                }
            }
            if i > 0, d[i][j] == d[i - 1][j] + 1 {
                reversed.append(Mark(kind: .extra, letter: String(a[i - 1])))
                i -= 1
            } else {
                reversed.append(Mark(kind: .missing, letter: ""))
                j -= 1
            }
        }
        return reversed.reversed()
    }

    /// The number of changes: letters changed, added or missing, a swap of
    /// two neighbours counted once.
    static func distance(_ typed: String, _ expected: String) -> Int {
        let a = Array(typed), b = Array(expected)
        return table(a, b)[a.count][b.count]
    }

    /// The form with the fewest changes from `typed`; the first of equals.
    static func nearest(_ typed: String, among forms: [String]) -> String? {
        var best: (form: String, distance: Int)?
        for form in forms {
            let d = distance(typed, form)
            if best == nil || d < best!.distance { best = (form, d) }
        }
        return best?.form
    }

    /// The typed line of `typed` against the nearest of the accepted `forms`
    /// (after `normalize`, so an accent counts as a letter); nil for an
    /// empty answer or no form.
    ///
    /// #472: the answer is read as `grade` reads it, with its leading article dropped or kept, and
    /// each reading is paired with the forms of its kind: dropped with `forms`, kept with `keptForms`
    /// (`forms` when nil). The line takes the pair with the fewest changes, the dropped one on a tie.
    static func line(typed: String, forms: [String], keptForms: [String]? = nil, lang: String) -> Line? {
        let dropped = AnswerChecker.normalize(typed, lang: lang)
        guard !dropped.isEmpty else { return nil }
        let kept = AnswerChecker.normalize(typed, lang: lang, keepsArticle: true)
        var best: (answer: String, form: String, distance: Int)?
        for (answer, candidates) in [(dropped, forms), (kept, keptForms ?? forms)] {
            guard let form = nearest(answer, among: candidates) else { continue }
            let distance = distance(answer, form)
            if best == nil || distance < best!.distance { best = (answer, form, distance) }
        }
        guard let best else { return nil }
        return Line(typed: best.answer, marks: marks(typed: best.answer, expected: best.form))
    }

    private static func table(_ a: [Character], _ b: [Character]) -> [[Int]] {
        var d = Array(repeating: Array(repeating: 0, count: b.count + 1), count: a.count + 1)
        for i in 0...a.count { d[i][0] = i }
        for j in 0...b.count { d[0][j] = j }
        for i in stride(from: 1, through: a.count, by: 1) {
            for j in stride(from: 1, through: b.count, by: 1) {
                var best = min(d[i - 1][j] + 1, d[i][j - 1] + 1, d[i - 1][j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1))
                if i > 1, j > 1, a[i - 1] == b[j - 2], a[i - 2] == b[j - 1] {
                    best = min(best, d[i - 2][j - 2] + 1)
                }
                d[i][j] = best
            }
        }
        return d
    }
}

/// A first try that may be a slip: step 4 of the checker without the read of
/// the store (0408, "Typed answers").
struct SlipCandidate: Hashable, Sendable {
    /// The nearest accepted form, after `normalize`.
    let form: String
    /// The words of the answer that are not words of `form`, after `normalize`:
    /// the answer is a slip only when the store knows none of them.
    let words: [String]
}

/// What one typed submission came to (0408, #442, #408): "Almost" with one more try, or the
/// answer to show and write. Production and the conjugation drill share it.
enum TypedVerdict: Equatable {
    case almost(TypedDiff.Line)
    case answer(TypedGrade, typedLine: TypedDiff.Line?)

    /// The slip lookup and the typed line of `grade`. The line is built from `submitted`, the text
    /// as it was when the user submitted it (the field can change during the lookup), against the
    /// nearest of `forms`. A slip is a candidate none of whose differing words `knownWords` knows;
    /// a failed read counts them as real.
    static func of(_ grade: TypedGrade, submitted: String, forms: [String], keptForms: [String]? = nil, lang: String,
                   knownWords: ([String], String) async throws -> Set<String>) async -> TypedVerdict {
        let line = TypedDiff.line(typed: submitted, forms: forms, keptForms: keptForms, lang: lang)
        if let slip = grade.slip, let line, let known = try? await knownWords(slip.words, lang), known.isEmpty {
            return .almost(line)
        }
        return .answer(grade, typedLine: grade.outcome == .right ? nil : line)
    }
}

/// Step 4 of the checker: a slip is one letter changed, missing or extra, or
/// two neighbour letters swapped, after accents are removed, in a form of
/// 5 letters or more. Pure.
enum SlipRule {
    static let minimumLetters = 5

    /// The first of `forms` (all after `normalize`) that `answer` is a slip
    /// of, with the answer's words to check; nil when it is none.
    static func candidate(_ answer: String, forms: [String], lang: String) -> SlipCandidate? {
        let folded = AnswerChecker.foldNormalized(answer)
        for form in forms {
            let foldedForm = AnswerChecker.foldNormalized(form)
            guard foldedForm.filter(\.isLetter).count >= minimumLetters,
                  TypedDiff.distance(folded, foldedForm) == 1,
                  // CR #452: the edit is a letter. Digits, signs and spaces stay as the form has them.
                  folded.filter({ !$0.isLetter }) == foldedForm.filter({ !$0.isLetter }) else { continue }
            let formWords = Set(foldedForm.split(separator: " ").map(String.init))
            let words = answer.split(separator: " ").map(String.init)
                .filter { !formWords.contains(AnswerChecker.foldNormalized($0)) }
            guard !words.isEmpty else { continue }
            return SlipCandidate(form: form, words: words)
        }
        return nil
    }
}

/// A typed answer, graded.
struct TypedGrade: Hashable, Sendable {
    let outcome: Outcome
    /// Only the accents were off: "Mind the accent". The answer is wrong in
    /// Strict mode and right (`accent`) in Lenient mode.
    let mindTheAccent: Bool
    /// #337: right as one of the other forms (another gender), not as the
    /// word itself: the feedback then shows the word with its endings.
    var isOtherForm = false
    /// 0408, #442: a first try that may be a slip (step 4 of the checker).
    /// The outcome is `wrong` until the store has said that none of the
    /// differing words is a real word (`DatabaseService.knownWords`).
    var slip: SlipCandidate?
}

/// Grades typed answers (0131, "Questions and answers"). Case, extra
/// spaces, punctuation, apostrophes, a final σ typed as σ and one leading article never count; a
/// part of the expected term in parentheses is optional.
enum AnswerChecker {
    /// The articles dropped at the start of an answer and of the term.
    static let articles: [String: Set<String>] = [
        "ell": ["ο", "η", "το", "οι", "τα"],
        "eng": ["the", "a", "an", "to"],
        "spa": ["el", "la", "los", "las", "un", "una"],
    ]

    /// Strict: equal after `normalize` is right; equal only after `fold`
    /// is wrong, with the accent hint. Lenient (and Multiple choice, should
    /// a choice question fall back to a field): equal after `fold` is
    /// `accent`, which counts as right. Anything else, an empty answer
    /// included, is wrong.
    static func check(_ typed: String, expected: String, otherForms: [String] = [], lang: String,
                      mode: AnswerMode) -> Outcome {
        grade(typed, expected: expected, otherForms: otherForms, lang: lang, mode: mode).outcome
    }

    /// `otherForms` (#337) are right too, by the same rules: the other
    /// genders of a Greek word listed with its endings (`GenderForms`).
    ///
    /// 0408, #442: `isFirstTry` lets step 4 mark a one-letter slip: the grade
    /// is `wrong` with a `slip` candidate, for the caller to check against
    /// the store. The second try, and every caller that does not give a
    /// second try, passes false.
    static func grade(_ typed: String, expected: String, otherForms: [String] = [], lang: String,
                      mode: AnswerMode, isFirstTry: Bool = false) -> TypedGrade {
        // #472: the answer is right if it matches a form with the leading article dropped, or as written
        // (a hyphen after an article keeps it, so `to do` must match `to-do`).
        let answer = normalize(typed, lang: lang), answerKept = normalize(typed, lang: lang, keepsArticle: true)
        let ownForms = expectedForms(expected), otherList = otherForms.flatMap(expectedForms)
        let own = Set(ownForms.map { normalize($0, lang: lang) }).subtracting([""])
        let ownKept = Set(ownForms.map { normalize($0, lang: lang, keepsArticle: true) }).subtracting([""])
        guard !answer.isEmpty, !own.isEmpty else { return TypedGrade(outcome: .wrong, mindTheAccent: false) }
        let others = Set(otherList.map { normalize($0, lang: lang) }).subtracting([""])
        let othersKept = Set(otherList.map { normalize($0, lang: lang, keepsArticle: true) }).subtracting([""])
        let isOwnRight = own.contains(answer) || ownKept.contains(answerKept)
        if isOwnRight || others.contains(answer) || othersKept.contains(answerKept) {
            return TypedGrade(outcome: .right, mindTheAccent: false, isOtherForm: !isOwnRight)
        }
        // #440: an accent slip is another form's only when no own form matches folded.
        let folded = foldNormalized(answer), foldedKept = foldNormalized(answerKept)
        func matches(_ forms: Set<String>, _ keptForms: Set<String>) -> Bool {
            forms.contains { foldNormalized($0) == folded } || keptForms.contains { foldNormalized($0) == foldedKept }
        }
        let isOwn = matches(own, ownKept)
        guard isOwn || matches(others, othersKept) else {
            var wrong = TypedGrade(outcome: .wrong, mindTheAccent: false)
            if isFirstTry {
                // #472: the article-dropped reading first, then the article-kept one against the kept forms.
                wrong.slip = SlipRule.candidate(answer, forms: own.union(others).sorted(), lang: lang)
                    ?? SlipRule.candidate(answerKept, forms: ownKept.union(othersKept).sorted(), lang: lang)
            }
            return wrong
        }
        return TypedGrade(outcome: mode == .strict ? .wrong : .accent, mindTheAccent: true, isOtherForm: !isOwn)
    }

    /// 0408, #442: every form that is right, after `normalize`, in a fixed
    /// order: the term with and without its optional parts, and the other
    /// forms. #472: `keepsArticle` gives the forms with their leading article kept (`to eat`), the
    /// reading that `grade` pairs with the typed answer's article-kept reading.
    static func acceptedForms(expected: String, otherForms: [String] = [], lang: String,
                              keepsArticle: Bool = false) -> [String] {
        let forms = (expectedForms(expected) + otherForms.flatMap(expectedForms)).map {
            normalize($0, lang: lang, keepsArticle: keepsArticle)
        }
        return Array(Set(forms).subtracting([""])).sorted()
    }

    /// NFC, lowercased; only letters and digits stay, with single spaces:
    /// punctuation and apostrophes are dropped, a hyphen or a dash is a space
    /// (the rule of Dictation, 0408; #472); σ at a word end written ς and ς
    /// inside a word σ; one leading article of `lang` dropped when a space, not a hyphen or a dash, follows it.
    /// `keepsArticle`: the article stays in every case (0131: an answer matches with it or without it).
    static func normalize(_ raw: String, lang: String, keepsArticle: Bool = false) -> String {
        var text = ""
        // The first break of the text, as written: only a space after an article makes it an article.
        var firstBreakIsSpace: Bool?
        for character in raw.precomposedStringWithCanonicalMapping.lowercased() {
            if isWordCharacter(character) {
                text.append(character)
            } else if (character.isWhitespace || isDash(character)) && !text.isEmpty && text.last != " " {
                text.append(" ")
                if firstBreakIsSpace == nil { firstBreakIsSpace = character.isWhitespace }
            }
        }
        if text.last == " " { text.removeLast() }
        var characters = Array(text)
        for index in characters.indices where characters[index] == "σ" || characters[index] == "ς" {
            let atWordEnd = index + 1 == characters.count || !characters[index + 1].isLetter
            characters[index] = atWordEnd ? "ς" : "σ"
        }
        text = String(characters)
        if !keepsArticle, firstBreakIsSpace == true, let articles = articles[lang], let space = text.firstIndex(of: " "),
           articles.contains(String(text[..<space])) {
            text = String(text[text.index(after: space)...])
        }
        return text
    }

    /// A letter or a digit of a word. U+02BC (ʼ) is a letter to Unicode, but
    /// here it is an apostrophe, as ' and ’: it does not count (CR #470).
    static func isWordCharacter(_ character: Character) -> Bool {
        character != "\u{02BC}" && (character.isLetter || character.isNumber)
    }

    /// A hyphen or a dash: words split there ("eight-acre" is eight and acre).
    static func isDash(_ character: Character) -> Bool {
        character.unicodeScalars.count == 1 && character.unicodeScalars.first?.properties.generalCategory == .dashPunctuation
    }

    /// `normalize`, then without combining marks (accents, Greek
    /// dialytika, Arabic harakat) and the Arabic tatweel, with ς as σ, NFC.
    static func fold(_ text: String, lang: String) -> String {
        foldNormalized(normalize(text, lang: lang))
    }

    static func foldNormalized(_ text: String) -> String {
        let scalars = text.decomposedStringWithCanonicalMapping.unicodeScalars.filter { scalar in
            switch scalar.properties.generalCategory {
            case .nonspacingMark, .enclosingMark: return false
            default: return scalar != "\u{0640}"
            }
        }
        return String(String.UnicodeScalarView(scalars))
            .replacingOccurrences(of: "ς", with: "σ")
            .precomposedStringWithCanonicalMapping
    }

    /// The term with and without each part in parentheses: `(ένα) σωρό`
    /// gives `ένα σωρό` and `σωρό`. At most four parts are optional.
    static func expectedForms(_ term: String) -> [String] {
        var forms = [""]
        var rest = Substring(term)
        var optional = 0
        while optional < 4, let open = rest.firstIndex(of: "("),
              let close = rest[open...].firstIndex(of: ")") {
            let before = rest[..<open]
            let inner = rest[rest.index(after: open)..<close]
            forms = forms.flatMap { [$0 + before + inner, $0 + before + " "] }
            rest = rest[rest.index(after: close)...]
            optional += 1
        }
        return forms.map { $0 + rest }
    }
}

/// The genders of a Greek word listed with its endings (#337, 0131
/// "Questions and answers"): αυτός, -ή, -ό is αυτός, αυτή and αυτό, and a
/// typed answer may give any of them. Pure.
enum GenderForms {
    /// The genders, in the order the forms come.
    static let genders = ["masculine", "feminine", "neuter"]

    /// The endings `fromEndings` replaces: a masculine's, singular or plural.
    static let masculineEndings = ["ος", "ός", "ύς", "ής", "ης", "οι", "οί", "ων"]

    /// The feminine and neuter endings of a Greek list word, without their
    /// dashes: "-ή, -ό" and "-ή -ό" give ή and ό. Two endings, one at least
    /// with a dash, of Greek letters; of merged entries (" / ") the first,
    /// without a part in parentheses ("-ια (/-ία), -ο"). nil for anything
    /// else: a noun's article (η, το, ο/η), a noun's feminine (Άγγλος,
    /// -ίδα), a verb's other present (-ώ), whole words, other languages.
    static func endings(_ endings: String, lang: String) -> [String]? {
        guard lang == "ell" else { return nil }
        var text = endings.precomposedStringWithCanonicalMapping.components(separatedBy: " / ")[0]
        while let open = text.firstIndex(of: "("), let close = text[open...].firstIndex(of: ")") {
            text.removeSubrange(open...close)
        }
        let tokens = text.split { $0 == "," || $0.isWhitespace }
        guard tokens.count == 2, tokens.contains(where: { $0.hasPrefix("-") }) else { return nil }
        let parts = tokens.map { String($0.hasPrefix("-") ? $0.dropFirst() : $0[...]) }
        guard parts.allSatisfy({ !$0.isEmpty && $0.allSatisfy(isGreekLetter) }) else { return nil }
        return parts
    }

    /// #355: the other spellings of a list word kept in its endings, whole
    /// words a typed answer may give. Greek (εννέα, εννιά): a part of the
    /// endings (split at " / ") of one word of Greek letters, not an article
    /// (ο, η, το, οι, τα), without a dash, parentheses or a comma; none at all
    /// after an "&" (κοιτάω, "& -ώ / κοιτάζω"). English
    /// ("A.M., am, AM"): each of the variants separated by commas or " / "
    /// (#361: "check-in counter / check-in desk"), one that is only part of
    /// the term too ("modal" for "modal verb"); none when the
    /// endings hold a semicolon, as a forms line does (#418: be's "I am, you
    /// are, …; was, were; …" lists forms, which a typed answer must not
    /// give). Empty for anything else, other languages and gender endings.
    static func variants(_ endings: String, lang: String) -> [String] {
        let endings = endings.precomposedStringWithCanonicalMapping
        switch lang {
        case "eng":
            guard !isFormsLine(endings, lang: lang) else { return [] }
            return endings.components(separatedBy: " / ").flatMap { $0.split(separator: ",") }
                .map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        case "ell":
            guard !endings.contains("&") else { return [] }
            let articles = ["ο", "η", "το", "οι", "τα"]
            return endings.components(separatedBy: " / ").map { $0.trimmingCharacters(in: .whitespaces) }.filter {
                !$0.isEmpty && !articles.contains($0.lowercased()) && $0.allSatisfy(isGreekLetter)
            }
        default:
            return []
        }
    }

    /// #418: whether a list word's endings are a forms line (be, do and
    /// have: "I am, you are, …; was, were; …"): English endings that hold a
    /// semicolon, which the build allows in no spelling variant. A forms
    /// line is no list of spellings, and where the word is shown large it
    /// goes on its own line under it.
    static func isFormsLine(_ endings: String, lang: String?) -> Bool {
        lang == "eng" && endings.contains(";")
    }

    private static func isGreekLetter(_ character: Character) -> Bool {
        character.isLetter && character.unicodeScalars.allSatisfy {
            (0x0370...0x03FF).contains($0.value) || (0x1F00...0x1FFF).contains($0.value)
        }
    }

    /// The nominative of every gender, the word's first: from the first of
    /// `tables` (the word's gender tables, `DatabaseService.genderTables`)
    /// that has them (`fromTable`), else built from its endings
    /// (`fromEndings`). Empty for a word without gender endings, and for one
    /// that neither gives.
    static func forms(of term: String, endings: String, lang: String, tables: [[ParadigmCell]]) -> [String] {
        guard let parts = self.endings(endings, lang: lang) else { return [] }
        for cells in tables {
            let forms = fromTable(term, cells: cells)
            if !forms.isEmpty { return forms }
        }
        let built = fromEndings(term, endings: parts)
        return built.isEmpty ? [] : [term] + built
    }

    /// The nominatives of each gender in the number the table has `term` as
    /// a nominative (αυτός: αυτός, αυτή, αυτό; λίγοι in λίγος's table:
    /// λίγοι, λίγες, λίγα), so a plural stays wrong for a singular word.
    /// Hidden (rare, archaic, dated) and degree cells do not count. Empty
    /// when the table does not have `term` as a nominative, or lacks a gender.
    static func fromTable(_ term: String, cells: [ParadigmCell]) -> [String] {
        let nominatives = cells.filter {
            $0.tags.contains("nominative") && $0.tags.isDisjoint(with: ParadigmLayout.hiddenTags)
                && !$0.tags.contains("comparative") && !$0.tags.contains("superlative")
        }
        guard let number = ["singular", "plural"].first(where: { number in
            nominatives.contains { $0.form == term && $0.tags.contains(number) }
        }) else { return [] }
        var forms: [String] = []
        for gender in genders {
            let ofGender = nominatives.filter { $0.tags.contains(number) && $0.tags.contains(gender) }.map(\.form)
            guard !ofGender.isEmpty else { return [] }
            for form in ofGender where !forms.contains(form) { forms.append(form) }
        }
        return forms
    }

    /// `endings` put in place of the masculine's ending (`masculineEndings`):
    /// αγαπημένος, -η, -ο gives αγαπημένη, αγαπημένο; βαθύς, -ιά, -ύ gives
    /// βαθιά, βαθύ; μερικοί, -ές, -ά gives μερικές, μερικά. An ending of two
    /// letters or more that starts with the stem's last letter replaces it
    /// (καινούριος, -ια, ιο: καινούρια, καινούριο). Parts in parentheses
    /// after the word stay (καλός (πολύ), -ή: καλή (πολύ)). Empty for a
    /// word with no such ending.
    static func fromEndings(_ term: String, endings: [String]) -> [String] {
        let term = term.precomposedStringWithCanonicalMapping
        // #440: parts in parentheses after the word stay as they are.
        var end = term.endIndex
        while term[..<end].last == ")", let open = term[..<end].lastIndex(of: "(") {
            end = open
            while let before = term[..<end].last, before.isWhitespace { end = term.index(before: end) }
        }
        let word = term[..<end], tail = term[end...]
        guard let masculine = masculineEndings.first(where: { word.hasSuffix($0) && word.count > $0.count })
        else { return [] }
        let stem = word.dropLast(masculine.count)
        return endings.map { ending in
            var stem = stem
            if ending.count > 1, let last = stem.last, let first = ending.first,
               AnswerChecker.fold(String(last), lang: "ell") == AnswerChecker.fold(String(first), lang: "ell") {
                stem = stem.dropLast()
            }
            return String(stem) + ending + tail
        }
    }
}

/// #418 (kyukhin, 2026-12-06): a list word's part of speech as the app
/// shows it. CEFR-J tags be, do and have be-verb, do-verb and have-verb;
/// they show as "verb". The data keeps the tags. Pure.
enum PartOfSpeechText {
    static let verbTags: Set<String> = ["be-verb", "do-verb", "have-verb"]

    /// `pos` with each CEFR-J verb tag as "verb", a repeated label once:
    /// "be-verb" gives "verb", "noun, verb" stays.
    static func shown(_ pos: String) -> String {
        let labels = pos.components(separatedBy: ", ").map { verbTags.contains($0) ? "verb" : $0 }
        var seen: Set<String> = []
        return labels.filter { seen.insert($0).inserted }.joined(separator: ", ")
    }

    /// #463: an entry's part of speech ("suffix, verb") without prefix and
    /// suffix when its `headword` has no hyphen, as `Gloss.withoutAffixSections`
    /// leaves out their sense: "verb". "" when nothing else is left.
    static func withoutAffixes(_ pos: String, headword: String) -> String {
        guard !headword.contains("-") else { return pos }
        return pos.components(separatedBy: ", ").filter { !Gloss.affixHeaders.contains($0) }.joined(separator: ", ")
    }
}

/// #418 (0130 and 0131, "One card for be, do and have"): the English lists
/// fold the forms of be, do and have into their verb, which shows them in
/// its forms line. `DatabaseService.foldVerbForms` moves a learner's cards
/// of the forms to the verb's with this map; the forms lines themselves
/// come from the pack. Pure.
enum VerbFormFold {
    /// The language and the series of the lists that fold.
    static let lang = "eng"
    static let series = "cefr-eng"

    /// Each verb's folded terms (`WordKey.word`), the 15 of 0130.
    static let folded: [String: [String]] = [
        "be": ["'m", "'re", "'s", "am", "are", "is", "was", "were", "been"],
        "do": ["did", "does", "doing", "done"],
        "have": ["had", "has"],
    ]

    /// The three verbs, in a fixed order.
    static let verbs = ["be", "do", "have"]

    /// The verbs and their folded terms: the 18 keys the step reads.
    static var terms: [String] { verbs + verbs.flatMap { folded[$0] ?? [] } }

    /// Whether the English lists attached are the folded ones: they hold
    /// the verb `be` and none of the folded terms. The 2.0 lists hold both.
    static func isFolded(listTerms: Set<String>) -> Bool {
        listTerms.contains("be") && listTerms.isDisjoint(with: folded.values.joined())
    }

    /// The verb a folded term belongs to (was is be, did is do, had is have);
    /// nil for any other word, the verbs included (#424).
    static func verb(of term: String) -> String? {
        verbs.first { folded[$0]?.contains(term) ?? false }
    }

    /// The card that wins among one kind's cards of a verb and its folded
    /// words: the highest `step`, then the latest `lastDay` (never answered
    /// last). On a tie the first wins, so the caller lists the verb's own
    /// card first.
    static func mostAdvanced(_ cards: [CardState]) -> CardState? {
        cards.enumerated().max { a, b in
            let left = (a.element.step, a.element.lastDay?.rawValue ?? ""), right = (b.element.step, b.element.lastDay?.rawValue ?? "")
            return left != right ? left < right : a.offset > b.offset
        }?.element
    }
}

/// A word whose meaning `DatabaseService.meanings` looks up (0131,
/// "Meanings").
struct MeaningQuery: Hashable, Sendable {
    let key: WordKey
    /// Looked up in the pair's dictionaries: the headword, else the term.
    let lookup: String
    /// The list's; `""` = none.
    let translation: String
    /// Its language; `""` = an import's, shown in every pair.
    let translationLang: String
    /// The word's own entry: its meaning without a pair (Other, rule 3).
    var entry: EntryKey?
    /// The list's part of speech ("pronoun", "noun, verb"); `""` = unknown.
    var partOfSpeech: String

    init(key: WordKey, lookup: String, translation: String = "", translationLang: String = "", entry: EntryKey? = nil,
         partOfSpeech: String = "") {
        self.key = key
        self.lookup = lookup
        self.translation = translation
        self.translationLang = translationLang
        self.entry = entry
        self.partOfSpeech = partOfSpeech
    }

    init(_ word: LearnWord) {
        self.init(key: word.key, lookup: word.entry?.word ?? word.term, translation: word.translation,
                  translationLang: word.translationLang, entry: word.entry, partOfSpeech: word.partOfSpeech)
    }
}

/// A word as a question asks it, or as another option next to it.
struct WordChoice: Hashable, Sendable {
    let key: WordKey
    /// Shown and expected, without its endings.
    let term: String
    var endings = ""
    /// In the pair's meanings language (`DatabaseService.meanings`); `""` =
    /// none in this pair: never asked, never an option.
    let meaning: String
    /// The list's or the entry's part of speech.
    var partOfSpeech = ""
    /// The E3 list it was picked from.
    var listID: String?
    /// Its dictionary entry; nil for a list word without one.
    var entry: EntryKey?
    /// In learning; false for a headword of the source sample.
    var isEnrolled = true
    /// The pair dictionary that gave `meaning`, where the source sample is
    /// drawn from; nil for a list translation.
    var meaningSource: String?
    /// #465: `meaning` is the sense of a prefix or suffix section of a
    /// hyphenated headword (-able), as `Gloss.sense` classed the sense it took;
    /// for a translation, `DistractorPicker.translationIsAffix`.
    var meaningIsAffix = false
}

/// Chooses the other options of a question (0131, "Questions and answers").
enum DistractorPicker {
    /// A choice question shows the right option and up to 3 others.
    static let defaultCount = 3

    /// The first label of a part of speech, mapped as the inflection tables
    /// map it (#144: adjective satellite → adj); `""` for none.
    static func primaryPOS(_ pos: String) -> String {
        guard let first = pos.split(separator: ",").first?.trimmingCharacters(in: .whitespaces).lowercased(),
              !first.isEmpty else { return "" }
        return InflectionLookup.lemmaPOS(forEntryPOS: first).first ?? first
    }

    /// Up to `count` options besides `word`. Candidates come in order of
    /// preference: the word's own list, then the enrolled words, then the
    /// source sample; within each, the same primary part of speech first,
    /// in an order shuffled by `rng`. A candidate is dropped if it is the
    /// word itself, is an affix (#463), has no meaning, folds like an option already taken
    /// (term or meaning), or shares a comma- or semicolon-separated part of
    /// its meaning with one: no two options read alike. The caller gives every
    /// candidate its meaning in the word's meanings language, so the four
    /// options are in one language.
    static func pick(for word: WordChoice, candidates: [WordChoice], count: Int = defaultCount,
                     rng: inout some RandomNumberGenerator) -> [WordChoice] {
        let pos = primaryPOS(word.partOfSpeech)
        func rank(_ candidate: WordChoice) -> Int {
            let origin = word.listID != nil && candidate.listID == word.listID ? 0 : candidate.isEnrolled ? 1 : 2
            let samePOS = !pos.isEmpty && primaryPOS(candidate.partOfSpeech) == pos
            return origin * 2 + (samePOS ? 0 : 1)
        }
        let groups = Dictionary(grouping: candidates, by: rank)
        var taken: [WordChoice] = []
        var terms: Set<String> = [AnswerChecker.fold(word.term, lang: word.key.lang)]
        var parts = meaningParts(word.meaning)
        for group in groups.keys.sorted() {
            for candidate in groups[group, default: []].shuffled(using: &rng) {
                guard taken.count < count else { return taken }
                guard candidate.key != word.key, !isAffix(candidate) else { continue }
                let candidateParts = meaningParts(candidate.meaning)
                let term = AnswerChecker.fold(candidate.term, lang: candidate.key.lang)
                guard !candidateParts.isEmpty, candidateParts.isDisjoint(with: parts), !terms.contains(term) else { continue }
                taken.append(candidate)
                terms.insert(term)
                parts.formUnion(candidateParts)
            }
        }
        return taken
    }

    /// #463: an enrolled or sampled hyphenated affix (-able): its meaning
    /// is the sense of a word part, so it is no option for another word. A
    /// question on the affix itself keeps it. #465: the class of the sense the
    /// meaning took (`WordChoice.meaningIsAffix`), not the part of speech, which
    /// can be empty or list another label first (`adjective, suffix`). A
    /// translation's flag comes from `translationIsAffix`.
    static func isAffix(_ candidate: WordChoice) -> Bool {
        candidate.meaningIsAffix
    }

    /// #465 (CodeRabbit, PR #475): the affix class of a meaning that a
    /// translation gives (the word's own or a list's), which has no sense to
    /// class. The rule of #463: a hyphenated term with a prefix or suffix
    /// label anywhere in its part of speech (an imported -able, "suffix" or
    /// "adjective, suffix").
    static func translationIsAffix(term: String, partOfSpeech: String) -> Bool {
        term.contains("-") && partOfSpeech.split(separator: ",").contains {
            Gloss.affixHeaders.contains($0.trimmingCharacters(in: .whitespaces).lowercased())
        }
    }

    /// The comma- or semicolon-separated parts of a meaning, folded; a
    /// whole meaning folds to the union of its parts. #386: a semicolon
    /// separates senses (`to erase; to switch off`), so `to erase` is a part.
    static func meaningParts(_ meaning: String) -> Set<String> {
        Set(meaning.split(whereSeparator: { $0 == "," || $0 == ";" })
            .map { AnswerChecker.fold(String($0), lang: "") }.filter { !$0.isEmpty })
    }
}

/// #473: a typed answer that names another word with the asked meaning (0408, "Typed answers").
/// Pure.
enum SynonymRule {
    /// Whether `typed` names one of `candidates` (the words in learning, or the
    /// list words the store found for it) that is a synonym of `word`: another
    /// word of its language whose meaning shares a comma- or semicolon-separated
    /// part with `word`'s (`DistractorPicker.meaningParts`). The answer names a
    /// word when the checker takes it for the word's term in Lenient mode: case,
    /// a leading article, a part in parentheses and the accents do not count.
    /// A candidate with another key that the checker takes for the word's own term ("the dad" for
    /// dad) is the word itself, not another word (#476).
    static func isSynonym(_ typed: String, of word: WordChoice, among candidates: [WordChoice]) -> Bool {
        let parts = DistractorPicker.meaningParts(word.meaning)
        guard !parts.isEmpty else { return false }
        let lang = word.key.lang
        return candidates.contains { candidate in
            candidate.key != word.key && candidate.key.lang == lang
                && !DistractorPicker.meaningParts(candidate.meaning).isDisjoint(with: parts)
                // #476: another key for the asked word itself ("the dad", "(my) dad" for dad) is no synonym:
                // each term is right for the other, with its optional parts and article.
                && !AnswerChecker.grade(candidate.term, expected: word.term, lang: lang, mode: .lenient).outcome.isRight
                && !AnswerChecker.grade(word.term, expected: candidate.term, lang: lang, mode: .lenient).outcome.isRight
                && AnswerChecker.grade(typed, expected: candidate.term, lang: lang, mode: .lenient).outcome.isRight
        }
    }
}

/// One question of a run.
struct Question: Hashable, Sendable {
    enum Input: Hashable, Sendable {
        /// Up to 4 options.
        case choice
        /// A text field, Check and "Don't know".
        case typed
    }

    struct Option: Hashable, Sendable {
        let text: String
        /// A word's endings, shown in the secondary colour.
        var endings = ""
        /// What the option means (#299): a meaning option's word, a word option's meaning.
        var counterpart = ""
    }

    /// The card asked, as it was when the question was built.
    let card: CardState
    let word: WordChoice
    /// The language of every meaning, as prompt or option: the pair's
    /// meanings language; nil without a pair (Other).
    let meaningsLang: String?
    let input: Input
    /// Empty for a typed question.
    let options: [Option]
    /// nil for a typed question.
    let rightIndex: Int?
    /// #337: what a typed answer may give besides the word: a Greek list
    /// word's genders (`GenderForms`), resolved as the question is built, so
    /// Check never reads the database. Empty for other words.
    var otherForms: [String] = []
    /// 0408, #432: the Sentences trainer's question: an example of the word
    /// with the form as a gap. The answer is the form as the sentence spells
    /// it; `hint` is the line under the sentence (its translation by
    /// learning's rule, or the word's meaning when the sentence is in the
    /// via language); `example` is the full sentence the bar shows after the
    /// answer. nil for every other question.
    var gap: SentenceGap?
    var hint: ExampleTranslation?
    var example: ShownExample?

    var isRecognition: Bool { card.key.kind == .recognition }
    /// A card's first question carries the "New word" badge.
    var isNew: Bool { card.isNew }
    /// The word (recognition) or its meaning (production).
    var prompt: String { isRecognition ? word.term : word.meaning }
    var promptEndings: String { isRecognition ? word.endings : "" }
    /// The word's language for a recognition prompt, the meanings language
    /// for a production one.
    var promptLanguage: String? { isRecognition ? word.key.lang : meaningsLang }
    /// The options' language: meanings for recognition, words for production.
    var optionLanguage: String? { isRecognition ? meaningsLang : word.key.lang }
    /// The option or the word that answers it. A gap question's is the form,
    /// as an option shows it (0408, #432).
    var rightAnswer: String {
        if let gap { return gap.optionText(word: word.term) }
        return isRecognition ? word.meaning : word.term
    }
    /// What a typed answer is graded against: the word, or a gap question's
    /// form as the sentence spells it (0408, #432).
    var expected: String { gap?.answer ?? word.term }
    /// #337: the endings the feedback shows after the word: a production
    /// question's word listed with its gender endings; empty for others,
    /// nouns' articles included.
    var rightEndings: String {
        gap == nil && !isRecognition && GenderForms.endings(word.endings, lang: word.key.lang) != nil ? word.endings : ""
    }

    var exercise: ExerciseKind {
        if isRecognition { return .recognition }
        if gap != nil { return input == .typed ? .gapTyped : .gapChoice }
        return input == .typed ? .productionTyped : .productionChoice
    }
}

/// Which sound ends a run (0131, Sounds; #300). Pure.
enum RunEndSound {
    /// `goalReached` when the run took today's answers from below `goal` to
    /// `goal` or more, else `lessonComplete`.
    static func of(answeredBefore: Int, answeredAfter: Int, goal: Int) -> FeedbackSound {
        answeredBefore < goal && goal <= answeredAfter ? .goalReached : .lessonComplete
    }
}

/// Builds a question from a card (0131, "Questions and answers").
enum QuestionBuilder {
    /// Recognition is always a choice. Production on rung 0 (new or
    /// learning) is a choice; on rung 1 or higher it is typed, unless the
    /// mode is Multiple choice.
    static func wantsChoice(_ card: CardState, mode: AnswerMode) -> Bool {
        card.key.kind == .recognition || card.step == 0 || mode == .choice
    }

    /// The question for `card` of `word`, its options shuffled by `rng`.
    /// `word` and `candidates` carry their meanings in `meaningsLang`, the
    /// pair's. nil, so the run skips the card without a log row, for a word
    /// without a meaning, a card that is not a word card, and a recognition
    /// card without any other option. A production card without one is typed.
    static func build(card: CardState, word: WordChoice, candidates: [WordChoice], mode: AnswerMode,
                      meaningsLang: String?, rng: inout some RandomNumberGenerator) -> Question? {
        guard CardKind.wordKinds.contains(card.key.kind), !word.meaning.isEmpty else { return nil }
        let isRecognition = card.key.kind == .recognition
        if wantsChoice(card, mode: mode) {
            let others = DistractorPicker.pick(for: word, candidates: candidates, rng: &rng)
            if !others.isEmpty {
                func option(_ choice: WordChoice) -> Question.Option {
                    isRecognition ? Question.Option(text: choice.meaning, counterpart: choice.term)
                        : Question.Option(text: choice.term, endings: choice.endings, counterpart: choice.meaning)
                }
                var options = others.map(option)
                let rightIndex = Int.random(in: 0...options.count, using: &rng)
                options.insert(option(word), at: rightIndex)
                return Question(card: card, word: word, meaningsLang: meaningsLang, input: .choice, options: options,
                                rightIndex: rightIndex)
            }
            if isRecognition { return nil }
        }
        return Question(card: card, word: word, meaningsLang: meaningsLang, input: .typed, options: [], rightIndex: nil)
    }
}

// MARK: - Sentences trainer (0408, #432)

/// The Sentences question and its parts. Pure.
extension QuestionBuilder {
    /// The Sentences question for `card`, the production card of `word`, on
    /// `gap`, the gap of one of its examples. Production's rule decides
    /// choice or typed (`wantsChoice`): a card on rung 0 gets options, a card
    /// on rung 1 or higher a field unless the mode is Multiple choice. With
    /// no option to show, the question is typed. The right option sits at a
    /// random place among the others.
    static func buildGap(card: CardState, word: WordChoice, example: ShownExample, gap: SentenceGap,
                         hint: ExampleTranslation, mode: AnswerMode, meaningsLang: String?,
                         candidates: [GapOptions.Candidate], forbidden: [String],
                         rng: inout some RandomNumberGenerator) -> Question {
        var question = Question(card: card, word: word, meaningsLang: meaningsLang, input: .typed, options: [],
                                rightIndex: nil)
        if wantsChoice(card, mode: mode) {
            let others = GapOptions.pick(answer: gap.answer, word: word, candidates: candidates, forbidden: forbidden,
                                         rng: &rng)
            if !others.isEmpty {
                var options = others.map { Question.Option(text: $0) }
                let rightIndex = Int.random(in: 0...options.count, using: &rng)
                options.insert(Question.Option(text: gap.optionText(word: word.term)), at: rightIndex)
                question = Question(card: card, word: word, meaningsLang: meaningsLang, input: .choice,
                                    options: options, rightIndex: rightIndex)
            }
        }
        question.gap = gap
        question.hint = hint
        question.example = example
        return question
    }
}

/// The options of a Sentences question (0408, "#432: the Sentences trainer").
enum GapOptions {
    /// A form of another word in learning: the form of its first example.
    struct Candidate: Hashable, Sendable {
        let word: WordChoice
        let form: String
    }

    /// Up to 3 forms besides the answer, as options show them (`SentenceGap.optionText`):
    /// - candidates come from other words in learning, those with the same
    ///   primary part of speech first, each group shuffled by `rng`;
    /// - no two options fold alike, the answer included;
    /// - no option folds like a form of the asked word's own examples
    ///   (`forbidden`): it could be right too;
    /// - #473: no option is a form of a word that shares a comma- or
    ///   semicolon-separated part of its meaning with the asked word
    ///   (`DistractorPicker.meaningParts`): μπαμπάς fits the gap of πατέρας.
    static func pick(answer: String, word: WordChoice, candidates: [Candidate], forbidden: [String] = [],
                     count: Int = DistractorPicker.defaultCount, rng: inout some RandomNumberGenerator) -> [String] {
        let lang = word.key.lang
        let pos = DistractorPicker.primaryPOS(word.partOfSpeech)
        func fold(_ text: String) -> String { AnswerChecker.fold(text, lang: lang) }
        var taken: Set<String> = [fold(SentenceGap.optionText(answer, word: word.term))]
        let blocked = Set(forbidden.map(fold))
        let parts = DistractorPicker.meaningParts(word.meaning)
        let others = candidates.filter {
            $0.word.key != word.key && DistractorPicker.meaningParts($0.word.meaning).isDisjoint(with: parts)
        }
        let samePOS = !pos.isEmpty ? others.filter { DistractorPicker.primaryPOS($0.word.partOfSpeech) == pos } : []
        let rest = !pos.isEmpty ? others.filter { DistractorPicker.primaryPOS($0.word.partOfSpeech) != pos } : others
        var picked: [String] = []
        for group in [samePOS, rest] {
            for candidate in group.shuffled(using: &rng) {
                guard picked.count < count else { return picked }
                let text = SentenceGap.optionText(candidate.form, word: word.term)
                let key = fold(text)
                guard !key.isEmpty, !taken.contains(key), !blocked.contains(key) else { continue }
                taken.insert(key)
                picked.append(text)
            }
        }
        return picked
    }
}

/// The order of a word's sentences in the Sentences trainer (0408, "#432:
/// the Sentences trainer"). Pure.
enum SentenceOrder {
    /// The `word_rank` key of a word: folded Greek, other words lowercase,
    /// as the build keys it.
    static func rankKey(_ word: String, lang: String) -> String {
        lang == "ell" ? Search.foldGreek(word) : word.lowercased()
    }

    /// The keys of the words of an example outside the form's span.
    static func otherKeys(of example: ExampleSentence) -> [String] {
        guard let gap = SentenceGap.split(example) else { return [] }
        return (SentenceGap.rawTokens(gap.before) + SentenceGap.rawTokens(gap.after))
            .map { rankKey($0, lang: example.lang) }
    }

    /// `examples` (the word's usable ones, in the build's order), with first:
    /// 1. the sentences whose other words are all more frequent than the
    ///    asked word (`askedRank`, nil: unranked, so every ranked word is
    ///    more frequent), in the build's order; a word without a rank
    ///    in `ranks` is not more frequent than any;
    /// 2. the others, in the build's order.
    ///
    /// The sentence of the word's last Sentences answer (`lastShown`) goes to
    /// the end, so another sentence is taken while one is usable.
    static func order(_ examples: [ExampleSentence], askedRank: Int?, ranks: [String: Int],
                      lastShown: Int64? = nil) -> [ExampleSentence] {
        let limit = askedRank ?? Int.max
        func isFrequent(_ example: ExampleSentence) -> Bool {
            otherKeys(of: example).allSatisfy { key in ranks[key].map { $0 < limit } ?? false }
        }
        let frequent = examples.filter(isFrequent)
        var ordered = frequent + examples.filter { example in !frequent.contains { $0.id == example.id } }
        if let lastShown, let index = ordered.firstIndex(where: { $0.id == lastShown }) {
            ordered.append(ordered.remove(at: index))
        }
        return ordered
    }
}

// MARK: - Dictation trainer (0408, #443)

/// Which example sentences Dictation asks (0408, "#443: the Dictation
/// trainer"). Pure.
enum DictationSentence {
    /// A usable sentence has this many words.
    static let wordCount = 3...8

    /// The words of `text` as the rule counts them: the runs between spaces
    /// that hold a letter. A dash alone is no word.
    static func words(_ text: String) -> [Substring] {
        text.split(whereSeparator: \.isWhitespace).filter { $0.contains(where: \.isLetter) }
    }

    /// A usable sentence has 3 to 8 words and no digit. In Greek it has no
    /// elided word: no apostrophe right after a letter, with a space after it
    /// (the Θ' of "Θ' αγοράσω") or without one (the απ' of "απ'τον", which the
    /// grader would read as one word, απτον).
    static func isUsable(_ text: String, lang: String) -> Bool {
        guard wordCount.contains(words(text).count),
              !text.unicodeScalars.contains(where: { $0.properties.generalCategory == .decimalNumber }) else {
            return false
        }
        guard lang == "ell" else { return true }
        return !zip(text, text.dropFirst()).contains { previous, character in
            previous.isLetter && character.unicodeScalars.count == 1
                && character.unicodeScalars.first.map { apostrophes.contains($0) } == true
        }
    }

    /// The apostrophe as Greek texts type it: also ’, ʼ and the spacing tonos ΄ (U+0384, "μετ΄αποδοχών").
    private static let apostrophes: Set<Unicode.Scalar> = ["'", "\u{2019}", "\u{02BC}", "\u{0384}"]
}

/// The voice's rate in Dictation (0408): the sentence plays a little slower
/// than the voice's default, and Slower slower still. Pure.
enum DictationSpeech {
    /// Times `AVSpeechUtteranceDefaultSpeechRate`: as the question appears and on Replay.
    static let normalFactor: Float = 0.85
    /// Times the default rate: Slower.
    static let slowerFactor: Float = 0.6

    static func rate(slower: Bool) -> Float {
        (slower ? slowerFactor : normalFactor) * AVSpeechUtteranceDefaultSpeechRate
    }
}

/// Grades a typed sentence word by word (0408, "#443: the Dictation
/// trainer"). Words split at spaces and hyphens. Case, punctuation and
/// apostrophes do not count, and a final σ counts as in 0131 (`AnswerChecker.
/// normalize`). The typed words are aligned with the sentence words by the
/// fewest changes; each pair then takes steps 2 to 4 of the typed answers
/// (`AnswerChecker.grade`). Pure.
enum DictationGrader {
    /// A word of the sentence or of the answer.
    struct Word: Hashable, Sendable {
        /// The word as the text spells it, from its first letter or digit to
        /// its last: "Πού" of "Πού;", "don't" of "don't,".
        let text: String
        /// Where `text` is in the whole text, in characters.
        let range: Range<Int>
        /// What is graded: the letters and digits of the word, after `normalize`.
        let key: String
    }

    /// How a word of the sentence came out.
    enum Mark: String, Hashable, Sendable {
        /// Equal after `normalize`.
        case right
        /// Equal only without accents, in Lenient (and Multiple choice): counts as right.
        case accent
        /// First try only: one letter off (`SlipRule`), until the store says the typed word is real.
        case slip
        /// Anything else, an accent slip in Strict included.
        case wrong
        /// No typed word stands for it.
        case missing
    }

    /// A graded sentence.
    struct Grade: Hashable, Sendable {
        /// The sentence as the pack spells it, and the answer as typed: the words' ranges are in these.
        let sentenceText: String
        let answerText: String
        let sentence: [Word]
        /// One per sentence word.
        let marks: [Mark]
        let typed: [Word]
        /// For each sentence word, the index of its typed word; nil when missing.
        let partners: [Int?]
        /// The typed words with no sentence word: extra.
        let extra: Set<Int>
        let outcome: Outcome
        /// Every word that is not right differs only in its accents: "Mind the
        /// accent". Lenient: the outcome is `accent`. Strict: it is wrong.
        let mindTheAccent: Bool
        let isFirstTry: Bool
        /// "Don't know" (kyukhin, 2026-12-28): the sentence shows with no
        /// marks, and VoiceOver reads it with no words to check.
        fileprivate(set) var isDontKnow = false

        /// "Almost" can come (first try only): every word that is not right is
        /// a slip or, in Lenient, an accent word (kyukhin, 2026-12-28), at
        /// least one is a slip, and no word is missing or extra. The store then
        /// checks the typed words of the slips (`slipWords`): a real word is no
        /// slip. In Strict an accent word is wrong, so it blocks "Almost".
        var mayBeAlmost: Bool {
            isFirstTry && extra.isEmpty && marks.contains(.slip)
                && marks.allSatisfy { $0 == .right || $0 == .slip || $0 == .accent }
        }

        /// The typed words of the slips, after `normalize`.
        var slipWords: [String] {
            zip(marks, partners).compactMap { mark, partner in
                mark == .slip ? partner.map { typed[$0].key } : nil
            }
        }

        /// The sentence words to check: every word that is not right, as the
        /// sentence spells it; none after "Don't know".
        var wordsToCheck: [String] {
            isDontKnow ? [] : zip(sentence, marks).filter { $0.1 != .right }.map(\.0.text)
        }

        /// "You typed: …" after the answer: the answer as typed, each extra
        /// word struck through; nil for an empty answer ("Don't know").
        var typedLine: TypedDiff.Line? {
            let characters = Array(answerText)
            let extraIndices = Set(extra.flatMap { typed[$0].range })
            var marks = characters.enumerated().map { index, character in
                TypedDiff.Mark(kind: extraIndices.contains(index) ? .extra : .same, letter: String(character))
            }
            while marks.first?.letter.allSatisfy(\.isWhitespace) == true { marks.removeFirst() }
            while marks.last?.letter.allSatisfy(\.isWhitespace) == true { marks.removeLast() }
            guard !marks.isEmpty else { return nil }
            return TypedDiff.Line(typed: marks.map(\.letter).joined(), marks: marks)
        }

        /// What "Almost" shows: the typed words (after `normalize`), each slip
        /// with the places where it differs from its sentence word (0408, #442:
        /// places, never the right letters).
        var almostLine: TypedDiff.Line {
            var slipOf: [Int: String] = [:]
            for (index, partner) in partners.enumerated() where marks[index] == .slip {
                if let partner { slipOf[partner] = sentence[index].key }
            }
            var marksOfLine: [TypedDiff.Mark] = []
            for (index, word) in typed.enumerated() {
                if index > 0 { marksOfLine.append(TypedDiff.Mark(kind: .same, letter: " ")) }
                if let expected = slipOf[index] {
                    marksOfLine += TypedDiff.marks(typed: word.key, expected: expected)
                } else {
                    marksOfLine += word.key.map { TypedDiff.Mark(kind: .same, letter: String($0)) }
                }
            }
            return TypedDiff.Line(typed: typed.map(\.key).joined(separator: " "), marks: marksOfLine)
        }
    }

    /// The words of `text`: the runs between spaces and dashes that hold a
    /// letter or a digit. A run of punctuation alone is no word.
    static func words(_ text: String, lang: String) -> [Word] {
        let characters = Array(text)
        var words: [Word] = []
        var start = 0
        func close(at end: Int) {
            defer { start = end + 1 }
            guard start < end,
                  let first = characters[start..<end].firstIndex(where: AnswerChecker.isWordCharacter),
                  let last = characters[start..<end].lastIndex(where: AnswerChecker.isWordCharacter) else { return }
            let key = String(characters[first...last].filter(AnswerChecker.isWordCharacter))
            words.append(Word(text: String(characters[first...last]), range: first..<(last + 1),
                              key: AnswerChecker.normalize(key, lang: lang)))
        }
        for (index, character) in characters.enumerated() where character.isWhitespace || AnswerChecker.isDash(character) {
            close(at: index)
        }
        close(at: characters.count)
        return words
    }

    /// Grades `typed` against `sentence` in `mode` (Multiple choice grades as
    /// Lenient). `isFirstTry` lets a word one letter off be a slip.
    static func grade(_ typed: String, sentence: String, lang: String, mode: AnswerMode, isFirstTry: Bool) -> Grade {
        let expected = words(sentence, lang: lang)
        let answer = words(typed, lang: lang)
        let partners = align(answer, expected)
        var marks: [Mark] = []
        var accentOnly = 0
        for (index, partner) in partners.enumerated() {
            guard let partner else {
                marks.append(.missing)
                continue
            }
            let grade = AnswerChecker.grade(answer[partner].key, expected: expected[index].key, lang: lang, mode: mode,
                                            isFirstTry: isFirstTry)
            switch grade.outcome {
            case .right: marks.append(.right)
            case .accent: marks.append(.accent)
            case .wrong:
                if grade.mindTheAccent { accentOnly += 1 }
                marks.append(grade.slip == nil ? .wrong : .slip)
            }
        }
        let paired = Set(partners.compactMap { $0 })
        let extra = Set(answer.indices).subtracting(paired)
        let outcome: Outcome
        if expected.isEmpty || !extra.isEmpty {
            outcome = .wrong
        } else if marks.allSatisfy({ $0 == .right }) {
            outcome = .right
        } else if marks.allSatisfy({ $0 == .right || $0 == .accent }) {
            outcome = .accent
        } else {
            outcome = .wrong
        }
        let notRight = marks.filter { $0 != .right }.count
        let mindTheAccent = outcome == .accent
            || (extra.isEmpty && accentOnly > 0 && accentOnly == notRight && !marks.contains(.missing))
        return Grade(sentenceText: sentence, answerText: typed, sentence: expected, marks: marks, typed: answer,
                     partners: partners, extra: extra, outcome: outcome, mindTheAccent: mindTheAccent,
                     isFirstTry: isFirstTry)
    }

    /// "Don't know": wrong, every word missing, shown with no marks.
    static func dontKnow(sentence: String, lang: String, mode: AnswerMode) -> Grade {
        var grade = grade("", sentence: sentence, lang: lang, mode: mode, isFirstTry: false)
        grade.isDontKnow = true
        return grade
    }

    /// For each sentence word, its typed word, by the fewest changes (a word
    /// changed, missing or extra). Among the alignments with the fewest
    /// changes, the one with the most words equal without accents; then the
    /// one whose changed words are nearest letter by letter, so a slip keeps
    /// its partner. Order is kept.
    static func align(_ typed: [Word], _ sentence: [Word]) -> [Int?] {
        let n = typed.count, m = sentence.count
        // The costs: changes first, then the matches (negative), then the letters.
        let change = 1_000_000_000, match = 1_000_000
        func pair(_ i: Int, _ j: Int) -> Int {
            let a = typed[i].key, b = sentence[j].key
            if a == b { return -match }
            let foldedA = AnswerChecker.foldNormalized(a), foldedB = AnswerChecker.foldNormalized(b)
            if foldedA == foldedB { return -match + 1 }
            return change + min(TypedDiff.distance(foldedA, foldedB), 999)
        }
        var cost = Array(repeating: Array(repeating: 0, count: m + 1), count: n + 1)
        for i in 0...n { cost[i][0] = i * change }
        for j in 0...m { cost[0][j] = j * change }
        for i in stride(from: 1, through: n, by: 1) {
            for j in stride(from: 1, through: m, by: 1) {
                cost[i][j] = min(cost[i - 1][j - 1] + pair(i - 1, j - 1), cost[i - 1][j] + change, cost[i][j - 1] + change)
            }
        }
        var partners = [Int?](repeating: nil, count: m)
        var i = n, j = m
        while i > 0 || j > 0 {
            if i > 0, j > 0, cost[i][j] == cost[i - 1][j - 1] + pair(i - 1, j - 1) {
                partners[j - 1] = i - 1
                i -= 1
                j -= 1
            } else if j > 0, cost[i][j] == cost[i][j - 1] + change {
                j -= 1
            } else {
                i -= 1
            }
        }
        return partners
    }
}

// MARK: - Runs (#159; the session and mistakes in #161)
//
// A run's summary is `ReviewSummary` over its log rows (#163,
// `reviewRows(run:)`), the same function as Today's numbers.

/// One item of a run's plan.
struct PlannedItem: Hashable, Sendable {
    /// The card as it was when planned, or after the answer that requeued it.
    var card: CardState
    /// Requeued after a wrong answer: it does not come back again.
    var isRetry = false
}

/// Plans the runs (0131, "Runs"). Pure.
enum SessionPlanner {
    /// The items of a trainer.
    static let trainerLength = 10

    /// A trainer of `kind`: due cards first, then the new words' cards,
    /// then practice, the lowest rungs first; at most 10, each card once.
    /// `newWords` come within the daily limit; their cards are new, as
    /// created.
    static func trainer(kind: CardKind, due: [CardState], newWords: [LearnWord], practice: [CardState],
                        today: LearnDay, count: Int = trainerLength) -> [PlannedItem] {
        let new = newWords.map { CardState(key: CardKey(word: $0.key, kind: kind), step: 0, dueDay: today) }
        var seen = Set<CardKey>()
        var items: [PlannedItem] = []
        for card in due + new + practice where items.count < count && card.key.kind == kind && !card.isSuspended {
            if seen.insert(card.key).inserted { items.append(PlannedItem(card: card)) }
        }
        return items
    }

    /// A wrong answer to the item at `index`: the card, as it is after the
    /// answer, goes to the end once.
    static func requeue(_ plan: [PlannedItem], wrongAt index: Int, card: CardState) -> [PlannedItem] {
        guard plan.indices.contains(index), !plan[index].isRetry else { return plan }
        return plan + [PlannedItem(card: card, isRetry: true)]
    }

    // MARK: Session and mistakes (#161)

    /// A session asks at most this many due cards.
    static let sessionDueLimit = 30
    /// New words come in groups of this many: their recognitions, then
    /// their productions.
    static let newWordGroup = 3
    /// Mistakes practice looks back this many days, today included.
    static let mistakeDays = 7

    /// The first day of mistakes practice: today and the 6 days before.
    static func mistakesSince(today: LearnDay) -> LearnDay {
        today.adding(days: -(mistakeDays - 1))
    }

    /// The daily session: the due cards first, as read (most overdue
    /// first), at most 30; then each new word twice, recognition then
    /// production, in groups of 3: three recognitions, then those three
    /// productions. The new words' cards are new, as created. Each card
    /// once, paused cards never, and the two cards of a word apart while
    /// other cards remain (`separatingWords`).
    static func session(due: [CardState], newWords: [LearnWord], today: LearnDay) -> [PlannedItem] {
        var seen = Set<CardKey>()
        var cards: [CardState] = []
        for card in due where cards.count < sessionDueLimit && !card.isSuspended
            && CardKind.wordKinds.contains(card.key.kind) {
            if seen.insert(card.key).inserted { cards.append(card) }
        }
        var started = Set(cards.map(\.key.word))
        let fresh = newWords.map(\.key).filter { started.insert($0).inserted }
        for start in stride(from: 0, to: fresh.count, by: newWordGroup) {
            let group = fresh[start..<min(start + newWordGroup, fresh.count)]
            for kind in CardKind.wordKinds {
                for word in group {
                    cards.append(CardState(key: CardKey(word: word, kind: kind), step: 0, dueDay: today))
                }
            }
        }
        return separatingWords(cards.map { PlannedItem(card: $0) })
    }

    /// Mistakes practice: the cards as given (`mistakeCards`, the latest
    /// mistake first), each once, the two cards of a word apart.
    static func mistakes(cards: [CardState]) -> [PlannedItem] {
        var seen = Set<CardKey>()
        let items = cards.filter { !$0.isSuspended && seen.insert($0.key).inserted }.map { PlannedItem(card: $0) }
        return separatingWords(items)
    }

    /// From `start` on, a card of the same word as the one before it swaps
    /// with the next card of another word, so the two cards of a word are
    /// never back to back while other cards remain. A new card never moves
    /// ahead of a card already answered (due cards come first): such a
    /// card stays next to its word's other card instead. Items before
    /// `start` (asked or showing) stay.
    static func separatingWords(_ plan: [PlannedItem], from start: Int = 0) -> [PlannedItem] {
        var plan = plan
        var index = max(start, 1)
        while index < plan.count {
            let previous = plan[index - 1].card.key.word
            let current = plan[index].card
            if current.key.word == previous,
               let other = plan.indices.dropFirst(index + 1).first(where: { candidate in
                   plan[candidate].card.key.word != previous && (current.isNew || !plan[candidate].card.isNew)
               }) {
                plan.swapAt(index, other)
            }
            index += 1
        }
        return plan
    }
}

// MARK: - Match the pairs (#160)

/// A round of match the pairs (0131, "Match the pairs"): five words of one
/// language and their meanings, in two columns, each shuffled. A tap selects
/// a tile; a tap in the other column grades the pair. A wrong pair is
/// charged to the word whose tile is in the word column. Pure.
struct MatchRound: Hashable, Sendable {
    /// The pairs of a round.
    static let size = 5

    /// A tile by its column and its position in it, from the top.
    enum Tile: Hashable, Sendable {
        case word(Int)
        case meaning(Int)

        var isWord: Bool {
            if case .word = self { return true }
            return false
        }
    }

    /// What a tap did.
    enum Tap: Hashable, Sendable {
        /// A tile selected or deselected; nothing graded.
        case selected
        /// A right pair: `words[word]`, matched.
        case matched(word: Int)
        /// A wrong pair, by the `words` indexes of its word tile and of its
        /// meaning tile.
        case mismatched(word: Int, meaning: Int)
        /// A matched tile, or a position out of range.
        case ignored
    }

    /// The round's words, in the order picked.
    let words: [WordChoice]
    /// The word column, top to bottom: indexes into `words`.
    let wordColumn: [Int]
    /// The meaning column, top to bottom: indexes into `words`.
    let meaningColumn: [Int]
    /// The tile waiting for its pair.
    private(set) var selection: Tile?
    /// The `words` indexes matched.
    private(set) var matched: Set<Int> = []
    /// The `words` indexes charged with a wrong pair.
    private(set) var mistaken: Set<Int> = []
    /// Wrong pairs so far: the round's mistakes.
    private(set) var mistakes = 0

    /// Shuffles each column by `rng`; the meanings never stand row by row
    /// next to their words.
    init(words: [WordChoice], rng: inout some RandomNumberGenerator) {
        self.words = words
        let indices = Array(words.indices)
        wordColumn = indices.shuffled(using: &rng)
        var meanings = indices.shuffled(using: &rng)
        while words.count > 1 && meanings == wordColumn {
            meanings.shuffle(using: &rng)
        }
        meaningColumn = meanings
    }

    var isComplete: Bool { !words.isEmpty && matched.count == words.count }

    /// A word matched after a wrong pair is a wrong recognition answer.
    func outcome(of word: Int) -> Outcome {
        mistaken.contains(word) ? .wrong : .right
    }

    /// The `words` index a tile shows; nil out of range.
    func word(at tile: Tile) -> Int? {
        switch tile {
        case let .word(position): return wordColumn.indices.contains(position) ? wordColumn[position] : nil
        case let .meaning(position): return meaningColumn.indices.contains(position) ? meaningColumn[position] : nil
        }
    }

    /// The tile of `words[index]` in each column.
    func tiles(of index: Int) -> (word: Tile, meaning: Tile)? {
        guard let word = wordColumn.firstIndex(of: index), let meaning = meaningColumn.firstIndex(of: index) else {
            return nil
        }
        return (.word(word), .meaning(meaning))
    }

    /// A tap on `tile`, in either column first. In the selection's column,
    /// or with none: the tile becomes the selection, or a second tap
    /// deselects it. In the other column: the pair is graded and the
    /// selection cleared.
    mutating func tap(_ tile: Tile) -> Tap {
        guard let index = word(at: tile), !matched.contains(index) else { return .ignored }
        guard let selected = selection, selected.isWord != tile.isWord, let other = word(at: selected) else {
            selection = selection == tile ? nil : tile
            return .selected
        }
        selection = nil
        guard other != index else {
            matched.insert(index)
            return .matched(word: index)
        }
        let word = tile.isWord ? index : other
        mistaken.insert(word)
        mistakes += 1
        return .mismatched(word: word, meaning: tile.isWord ? other : index)
    }

    /// The words of a round, in order of preference (0131): the words on
    /// the Learning stage, then new words within the daily limit, then the
    /// lowest rungs, as the caller lists them. Each word once and with a
    /// meaning; no two that read alike: a meaning sharing a comma- or
    /// semicolon-separated part with one taken (folded, as `DistractorPicker`
    /// compares them), or a term folding like one taken. nil with fewer than
    /// `count`.
    static func pick(_ candidates: [WordChoice], count: Int = size) -> [WordChoice]? {
        var taken: [WordChoice] = []
        var keys = Set<WordKey>()
        var terms = Set<String>()
        var parts = Set<String>()
        for candidate in candidates where taken.count < count && !keys.contains(candidate.key) {
            let candidateParts = DistractorPicker.meaningParts(candidate.meaning)
            let term = AnswerChecker.fold(candidate.term, lang: candidate.key.lang)
            guard !candidateParts.isEmpty, candidateParts.isDisjoint(with: parts), !terms.contains(term) else { continue }
            taken.append(candidate)
            keys.insert(candidate.key)
            terms.insert(term)
            parts.formUnion(candidateParts)
        }
        return taken.count == count ? taken : nil
    }
}

// MARK: - Conjugation drill: spaced repetition (0132, #169)

/// One planned question of a drill run: a verb's facet in one person, at
/// the run's tense level. Its card is Greek's (the verb's word, the facet).
struct DrillItem: Equatable, Sendable {
    typealias Person = ParadigmLayout.Person

    /// Why the item is in the run.
    enum Origin: Sendable {
        /// An answered card due by today.
        case due
        /// A verb's facet never answered: its card starts on the answer.
        case new
        /// An answered card not due: a right answer leaves it as it is.
        case practice
        /// A wrong answer asked once more (`ConjugationPlanner.afterWrong`).
        case retry
    }

    let verb: DrillVerb
    let facet: ConjugationFacet
    let person: Person
    /// The run's tense level, which the options come from.
    let level: DrillLevel
    let origin: Origin
    /// The card's rung when the run was planned (0408, #413): 0 for a card
    /// with no answer and for a retry. A gap question starts at 1.
    var step = 0

    var card: CardKey { ConjugationPlanner.card(word: verb.word, facet: facet) }

    /// The question, built just before it shows with the run's generator
    /// (0131), so its options follow `-learningSeed`. `excluding`: the cells
    /// whose forms no option takes (`ConjugationQuestionBuilder.build`).
    func question<G: RandomNumberGenerator>(excluding: Set<ConjugationQuestion.Slot> = [],
                                            rng: inout G) -> ConjugationQuestion? {
        ConjugationQuestionBuilder.build(verb: verb, facet: facet, person: person, level: level,
                                         excluding: excluding, rng: &rng)
    }

    /// The answer `DatabaseService.recordAnswer` logs (0132, "Answers and
    /// cards"): exercise `conjugation` (`conjugation_gap` for a gap question,
    /// 0408), mode `drill`, the person as
    /// `detail`, the time capped at 60 s (`ReviewSummary.durationCapMs`).
    ///
    /// 0408, #408: a typed answer is exercise `conjugation_typed` (`conjugation_gap_typed` for a gap
    /// question); a right second try after a slip holds the card (`holdsCard`).
    func answer(_ outcome: Outcome, runID: UUID, durationMs: Int, exercise: ExerciseKind = .conjugation,
                holdsCard: Bool = false) -> AnswerRecord {
        AnswerRecord(card: card, exercise: exercise, mode: .drill, runID: runID, outcome: outcome,
                     durationMs: min(max(durationMs, 0), ReviewSummary.durationCapMs), detail: person.rawValue,
                     holdsCard: holdsCard)
    }
}

/// Plans a drill run (0132, "Planner"). Pure: the caller reads Greek's
/// conjugation cards (`DatabaseService.cards(lang:kinds:)`) and the tense
/// accuracy of the last 30 days (E10's `tenseAccuracy` since
/// `DailySeries.start(today:)`), and passes today and the run's generator.
enum ConjugationPlanner {
    typealias Person = ParadigmLayout.Person
    typealias Origin = DrillItem.Origin

    /// The drill's cards are Greek's, whatever the via (0131).
    static let lang = "ell"
    /// Questions in a run.
    static let length = 15

    /// The card of a verb's facet.
    static func card(word: String, facet: ConjugationFacet) -> CardKey {
        CardKey(word: WordKey(lang: lang, word: word), kind: .conjugation, facet: facet.rawValue)
    }

    /// `1 + 4 × (1 − (right + 1) / (answers + 2))`: 3 for a tense never
    /// answered, 1.36 for 19 of 20 right, 3.36 for 8 of 20.
    static func weight(_ tally: Tally?) -> Double {
        let tally = tally ?? Tally()
        return 1 + 4 * (1 - Double(tally.right + 1) / Double(tally.answers + 2))
    }

    /// The level Practise drills `verb` at: `level`, or the first level
    /// above it with a question (έρχομαι at A1 → A2); nil when none has one.
    static func practiceLevel(of verb: DrillVerb, from level: DrillLevel) -> DrillLevel? {
        DrillLevel.allCases.first { $0 >= level && ConjugationQuestionBuilder.hasQuestion(verb: verb, level: $0) }
    }

    /// A drill of `pool` (the checked lists' verbs, in pool order) at tense
    /// level `level`: up to `length` items, each card at most once. For each
    /// place:
    /// 1. the group: due cards while any is left, then new pairs, then
    ///    practice;
    /// 2. one of the group's tenses, at random by `weight`;
    /// 3. the group's first item in that tense: due cards by due day, step
    ///    and pool order; new pairs by pool order (list, then frequency);
    ///    practice by step, last day and pool order;
    /// 4. a random person of the facet.
    ///
    /// The previous item's verb is skipped while another one can be asked:
    /// a group with only that verb left waits one place when a later group
    /// has another. Paused cards, and cards outside the pool or the level,
    /// are not asked and stay as they are.
    ///
    /// `tenses` (0133, #172: Practise on a grammar topic) keeps only the
    /// questions of those tenses in each verb's main voice; nil keeps all.
    static func session<G: RandomNumberGenerator>(pool: [DrillVerb], level: DrillLevel,
                                                  tenses: Set<ConjugationTense>? = nil, cards: [CardState],
                                                  accuracy: [ConjugationTense: Tally], today: LearnDay,
                                                  length: Int = length, rng: inout G) -> [DrillItem] {
        let states = cardsByWord(cards)
        var groups: [(origin: Origin, items: [Candidate])] = [(.due, []), (.new, []), (.practice, [])]
        var words = Set<String>()
        var order = 0
        for verb in pool where words.insert(verb.word).inserted {
            let verbStates = states[WordKey(lang: lang, word: verb.word).word]
            for question in ConjugationQuestionBuilder.questions(verb: verb, level: level)
            where tenses.map({ $0.contains(question.facet.tense) && question.facet.voice == verb.mainVoice }) ?? true {
                let state = verbStates.flatMap { $0[question.facet.rawValue] }
                guard let origin = Self.origin(of: state, today: today),
                      let group = groups.firstIndex(where: { $0.origin == origin }) else { continue }
                order += 1
                groups[group].items.append(Candidate(verb: verb, verbIndex: words.count, facet: question.facet,
                                                     persons: question.persons, state: state, order: order))
            }
        }
        func dueOrder(_ c: Candidate) -> (LearnDay, Int, Int) { (c.state?.dueDay ?? today, c.state?.step ?? 0, c.order) }
        func practiceOrder(_ c: Candidate) -> (Int, LearnDay, Int) { (c.state?.step ?? 0, c.state?.lastDay ?? today, c.order) }
        groups[0].items.sort { dueOrder($0) < dueOrder($1) }
        groups[2].items.sort { practiceOrder($0) < practiceOrder($1) }

        var plan: [DrillItem] = []
        var previous = 0
        while plan.count < length {
            let other = groups.firstIndex { $0.items.contains { $0.verbIndex != previous } }
            guard let group = other ?? groups.firstIndex(where: { !$0.items.isEmpty }) else { break }
            let eligible = groups[group].items.indices.filter {
                other == nil || groups[group].items[$0].verbIndex != previous
            }
            let present = Set(eligible.map { groups[group].items[$0].facet.tense })
            let tenses = ConjugationTense.allCases.filter(present.contains)
            let tense = tenses[weightedIndex(tenses.map { weight(accuracy[$0]) }, rng: &rng)]
            guard let index = eligible.first(where: { groups[group].items[$0].facet.tense == tense }) else { break }
            let candidate = groups[group].items.remove(at: index)
            previous = candidate.verbIndex
            let person = candidate.persons[ConjugationQuestionBuilder.randomIndex(candidate.persons.count, using: &rng)]
            plan.append(DrillItem(verb: candidate.verb, facet: candidate.facet, person: person, level: level,
                                  origin: groups[group].origin, step: candidate.state?.step ?? 0))
        }
        return plan
    }

    /// Practise on one verb (0132, "A single verb"): its questions at
    /// `practiceLevel(of:from:)`, at most `length`, each (facet, person)
    /// once. The run goes round the verb's facets, each round in a weighted
    /// shuffle (weaker tenses first more often), with one new person per
    /// facet. A facet's first item has its card's origin; its later ones
    /// are practice, as the card was answered in this run.
    static func verbRun<G: RandomNumberGenerator>(verb: DrillVerb, level: DrillLevel, cards: [CardState],
                                                  accuracy: [ConjugationTense: Tally], today: LearnDay,
                                                  length: Int = length, rng: inout G) -> [DrillItem] {
        guard let level = practiceLevel(of: verb, from: level) else { return [] }
        let states = cardsByWord(cards)[WordKey(lang: lang, word: verb.word).word] ?? [:]
        var open = ConjugationQuestionBuilder.questions(verb: verb, level: level)
        var planned = Set<ConjugationFacet>()
        var plan: [DrillItem] = []
        while plan.count < length && !open.isEmpty {
            var round = Array(open.indices)
            var order: [Int] = []
            while !round.isEmpty {
                let picked = weightedIndex(round.map { weight(accuracy[open[$0].facet.tense]) }, rng: &rng)
                order.append(round.remove(at: picked))
            }
            for index in order where plan.count < length {
                let facet = open[index].facet
                let person = open[index].persons.remove(
                    at: ConjugationQuestionBuilder.randomIndex(open[index].persons.count, using: &rng))
                let origin = planned.insert(facet).inserted
                    ? (Self.origin(of: states[facet.rawValue], today: today) ?? .practice)
                    : .practice
                plan.append(DrillItem(verb: verb, facet: facet, person: person, level: level, origin: origin,
                                      step: states[facet.rawValue]?.step ?? 0))
            }
            open.removeAll { $0.persons.isEmpty }
        }
        return plan
    }

    /// After a wrong answer on `plan[index]`: the item comes back once, at
    /// the end, with another person when its facet has one (one the run
    /// does not ask, if any). It is one of the run's `length`: in a full
    /// run it takes the place of the last item not asked yet that is a new
    /// pair or practice, and with none left it is not repeated (its card is
    /// due today, so the next drill starts with it). A repeat is never
    /// repeated again. This is the only way a card is asked twice in a drill.
    static func afterWrong<G: RandomNumberGenerator>(_ plan: [DrillItem], at index: Int, length: Int = length,
                                                     rng: inout G) -> [DrillItem] {
        guard plan.indices.contains(index), plan[index].origin != .retry else { return plan }
        let wrong = plan[index]
        var result = plan
        if result.count >= length {
            guard let replaced = result.indices.last(where: {
                $0 > index && (result[$0].origin == .new || result[$0].origin == .practice)
            }) else { return plan }
            result.remove(at: replaced)
        }
        let persons = ConjugationQuestionBuilder.questions(verb: wrong.verb, level: wrong.level)
            .first { $0.facet == wrong.facet }?.persons ?? []
        let asked = Set(result.filter { $0.verb.word == wrong.verb.word && $0.facet == wrong.facet }.map(\.person))
        let others = persons.filter { $0 != wrong.person }
        let fresh = others.filter { !asked.contains($0) }
        let choices = !fresh.isEmpty ? fresh : !others.isEmpty ? others : [wrong.person]
        let person = choices[ConjugationQuestionBuilder.randomIndex(choices.count, using: &rng)]
        result.append(DrillItem(verb: wrong.verb, facet: wrong.facet, person: person, level: wrong.level,
                                origin: .retry))
        return result
    }

    /// A verb's facet the session can ask.
    private struct Candidate {
        let verb: DrillVerb
        /// The verb's place in the pool, from 1.
        let verbIndex: Int
        let facet: ConjugationFacet
        let persons: [Person]
        let state: CardState?
        /// Pool order: the verb's place, then the facet's.
        let order: Int
    }

    /// Greek's conjugation cards by word, then facet.
    private static func cardsByWord(_ cards: [CardState]) -> [String: [String: CardState]] {
        var result: [String: [String: CardState]] = [:]
        for card in cards where card.key.kind == .conjugation && card.key.word.lang == lang {
            result[card.key.word.word, default: [:]][card.key.facet] = card
        }
        return result
    }

    /// The group of a card: new when it has no answer, due when answered and
    /// due by today, else practice; nil when paused.
    private static func origin(of card: CardState?, today: LearnDay) -> Origin? {
        guard let card else { return .new }
        if card.isSuspended { return nil }
        if card.isNew { return .new }
        return card.dueDay <= today ? .due : .practice
    }

    /// An index of `weights` at random, each as likely as its weight.
    private static func weightedIndex<G: RandomNumberGenerator>(_ weights: [Double], rng: inout G) -> Int {
        var remaining = Double(rng.next() >> 11) * 0x1p-53 * weights.reduce(0, +)
        for (index, weight) in weights.enumerated() {
            if remaining < weight { return index }
            remaining -= weight
        }
        return weights.count - 1
    }
}

// MARK: - Conjugation drill: screens (0132, #168)

/// The drill's composed texts in the in-app language of `locale`. The
/// pronouns are Greek constants (#144) and the " · " separator is not
/// translated. In a right-to-left language a composed line starts with
/// U+200F and its Greek parts are isolated (FSI…PDI, #119); VoiceOver
/// reads the Greek parts in the Greek voice.
enum DrillText {
    typealias Person = ParadigmLayout.Person

    /// "Aorist · εγώ"; "Present · passive · εγώ" for the passive of a verb
    /// with both voices. A verb with passive forms only shows its note on
    /// its own (`drill.passiveNote`), not here.
    static func tenseLine(_ question: ConjugationQuestion, locale: Locale) -> String {
        tenseLine(ConjugationQuestion.Slot(facet: question.facet, person: question.person),
                  showsVoice: question.showsVoice, locale: locale)
    }

    /// The same line for any cell of the question's verb (#299).
    static func tenseLine(_ slot: ConjugationQuestion.Slot, showsVoice: Bool, locale: Locale) -> String {
        let labels = tenseLabels(slot.facet, showsVoice: showsVoice, locale: locale)
        guard isRightToLeft(locale) else { return (labels + [slot.person.pronoun]).joined(separator: " · ") }
        return "\u{200F}" + (labels + [isolated(slot.person.pronoun)]).joined(separator: " · ")
    }

    /// The question's tense line on screen (#329): the form's name, "Aorist";
    /// "Present · passive" for the passive of a verb with both voices. The
    /// person has a line of its own (`personLabel`). A composed Arabic line
    /// starts with U+200F.
    static func formName(_ question: ConjugationQuestion, locale: Locale) -> String {
        let labels = tenseLabels(question, locale: locale)
        let line = labels.joined(separator: " · ")
        return isRightToLeft(locale) && labels.count > 1 ? "\u{200F}" + line : line
    }

    /// The form's name alone, as its element reads with VoiceOver off (UI
    /// tests): "Aorist"; "Present, passive".
    static func formLabel(_ question: ConjugationQuestion, locale: Locale) -> AttributedString {
        spoken(tenseLabels(question, locale: locale).map { ($0, false) }, locale: locale)
    }

    /// The form's name, the person and the "passive" note as VoiceOver
    /// reads them, in one stop as before #329: "Aorist, εγώ"; "Present,
    /// passive, εσύ" for γράφομαι; "Aorist, εγώ, passive" for έρχομαι.
    static func promptLabel(_ question: ConjugationQuestion, locale: Locale) -> AttributedString {
        var note = question.showsPassiveNote ? [(localized("drill.passiveNote", locale), false)] : []
        if question.showsIrregularNote { note.append((localized("drill.irregularNote", locale), false)) }
        return spoken(tenseLabels(question, locale: locale).map { ($0, false) } + [(question.person.pronoun, true)]
                      + note, locale: locale)
    }

    /// The person line, "εγώ", in the Greek voice.
    static func personLabel(_ person: Person) -> AttributedString {
        spoken([(person.pronoun, true)], locale: Locale(identifier: "el"))
    }

    /// "About Aorist" (`drill.a11y.tenseInfo`): the ⓘ after the form's
    /// name (#329), as VoiceOver reads it.
    static func tenseInfoLabel(_ tense: ConjugationTense, locale: Locale) -> String {
        let mark = isRightToLeft(locale) ? "\u{200F}" : ""
        return mark + String(format: localized("drill.a11y.tenseInfo %@", locale), locale: locale,
                             tense.title(locale: locale))
    }

    /// What the ⓘ popover shows (#329).
    struct TenseInfo: Equatable {
        /// What the tense is for, in the UI language.
        let explanation: String
        /// The Greek example as shown: in Arabic it starts with U+200F and
        /// is isolated (FSI…PDI), as the feedback lines are (0131). Nil when
        /// both examples have a form of the asked verb.
        let example: String?
        /// The example in the UI language; nil in a Greek UI or with no example.
        let translation: String?
    }

    /// The popover of `tense` asked of `verb`: the explanation, then the
    /// first example with no form of the verb (`exampleIndex(avoiding:)`)
    /// and its translation.
    static func tenseInfo(_ tense: ConjugationTense, verb: DrillVerb, locale: Locale) -> TenseInfo {
        let explanation = localized(tense.infoKey, locale)
        guard let index = tense.exampleIndex(avoiding: verb) else {
            return TenseInfo(explanation: explanation, example: nil, translation: nil)
        }
        let greek = tense.examples[index]
        let example = isRightToLeft(locale) ? "\u{200F}" + isolated(greek) : greek
        let isGreekUI = locale.language.languageCode?.identifier == "el"
        return TenseInfo(explanation: explanation, example: example,
                         translation: isGreekUI ? nil : localized(tense.exampleKey(index), locale))
    }

    /// A row of the tense table as VoiceOver reads it: "εγώ, γράφτηκα / γράφηκα".
    static func rowLabel(_ person: Person, forms: [String], locale: Locale) -> AttributedString {
        spoken([(person.pronoun, true), (forms.joined(separator: " / "), true)], locale: locale)
    }

    /// "Verbs from Greek A1, Greek A2" (`drill.verbsFrom`): the checked
    /// Greek lists by name (`wordLists.listTitle`).
    static func verbsFrom(_ lists: [WordListID], locale: Locale) -> String {
        let titles = lists.compactMap { id -> String? in
            guard let level = DrillScope.lists.first(where: { $0.id == id })?.level else { return nil }
            let list = WordList(id: id, kind: .builtIn, lang: ConjugationPlanner.lang, level: level.rawValue,
                                title: "", count: 0)
            return WordListsViewModel.title(of: list, locale: locale)
        }
        let separator = isRightToLeft(locale) ? "\u{060C} " : ", "
        return String(format: localized("drill.verbsFrom %@", locale), locale: locale,
                      titles.joined(separator: separator))
    }

    /// "Practise conjugating γράφω" (`drill.a11y.practise`): the Practise
    /// button on the Definition screen, as VoiceOver reads it.
    static func practiseLabel(_ citation: String, locale: Locale) -> String {
        let mark = isRightToLeft(locale) ? "\u{200F}" : ""
        return mark + String(format: localized("drill.a11y.practise %@", locale), locale: locale, isolated(citation))
    }

    /// "Grammar rule: Aorist" (`grammar.a11y.rule`): the drill's Rule
    /// button (0133, #174), as VoiceOver reads it.
    static func ruleLabel(_ tense: ConjugationTense, locale: Locale) -> String {
        let mark = isRightToLeft(locale) ? "\u{200F}" : ""
        return mark + String(format: localized("grammar.a11y.rule %@", locale), locale: locale,
                             tense.title(locale: locale))
    }

    /// A tense level as the UI writes it: Α1 in Greek (E3's `wordLists.level.*`).
    static func levelName(_ level: DrillLevel, locale: Locale) -> String {
        WordListsViewModel.levelName(level.rawValue, locale: locale)
    }

    /// The tense, then "passive" for the passive of a verb with both voices.
    private static func tenseLabels(_ question: ConjugationQuestion, locale: Locale) -> [String] {
        tenseLabels(question.facet, showsVoice: question.showsVoice, locale: locale)
    }

    private static func tenseLabels(_ facet: ConjugationFacet, showsVoice: Bool, locale: Locale) -> [String] {
        var labels = [facet.tense.title(locale: locale)]
        if showsVoice { labels.append(FormLabel.passive.text(locale: locale)) }
        return labels
    }

    /// The parts joined as VoiceOver reads them: with commas (the Arabic
    /// comma in Arabic), the Greek ones in the Greek voice.
    private static func spoken(_ parts: [(text: String, isGreek: Bool)], locale: Locale) -> AttributedString {
        let separator = isRightToLeft(locale) ? "\u{060C} " : ", "
        var label = AttributedString()
        for (index, part) in parts.enumerated() {
            if index > 0 { label += AttributedString(separator) }
            var run = AttributedString(part.text)
            if part.isGreek { run.languageIdentifier = "el" }
            label += run
        }
        return label
    }

    private static func isolated(_ text: String) -> String { "\u{2068}\(text)\u{2069}" }

    private static func isRightToLeft(_ locale: Locale) -> Bool {
        locale.language.characterDirection == .rightToLeft
    }

    private static func localized(_ key: String, _ locale: Locale) -> String {
        SettingsViewModel.localizedString(key, locale: locale)
    }
}

// MARK: - Sentence gaps (0408, #413)

/// An example with its highlighted form left out (0408, "The gap"): the
/// text before and after the form, and the form as the sentence spells it.
/// The drill's gap question and the Sentences trainer draw it
/// (`GapSentenceView`). Pure.
struct SentenceGap: Hashable, Sendable {
    /// Four low lines: the same width for every answer, so it gives no hint.
    static let mark = "____"

    /// ISO 639-3 of the sentence: its voice.
    let lang: String
    /// The text up to the form, and after it. The characters next to the
    /// form stay (an apostrophe, a hyphen, punctuation).
    let before: String
    let after: String
    /// The form as the sentence spells it: a capital at the start of the sentence.
    let answer: String

    /// A word example's gap, nil when the example gives none: all of
    /// - the span is not empty and is inside the text;
    /// - no apostrophe follows the span (an elided form: the Θ of "Θ' αγοράσω μία.");
    /// - no hyphen touches the span (a part of a word: "eight-acre");
    /// - the form does not occur again in the sentence, case and accents ignored.
    static func word(_ example: ExampleSentence) -> SentenceGap? {
        guard let gap = split(example) else { return nil }
        if let next = gap.after.unicodeScalars.first, apostrophes.contains(next) { return nil }
        if let next = gap.after.unicodeScalars.first, hyphens.contains(next) { return nil }
        if let last = gap.before.unicodeScalars.last, hyphens.contains(last) { return nil }
        return occursOnce(gap, in: example) ? gap : nil
    }

    /// Whether the form of `gap` occurs once in the sentence, as a word or a
    /// run of words, case and accents ignored: a second one would show the answer.
    private static func occursOnce(_ gap: SentenceGap, in example: ExampleSentence) -> Bool {
        let form = tokens(gap.answer)
        guard !form.isEmpty else { return false }
        let text = tokens(example.text)
        var found = 0
        if text.count >= form.count {
            for start in 0...(text.count - form.count) where Array(text[start..<start + form.count]) == form {
                found += 1
            }
        }
        return found <= 1
    }

    /// A drill cell's gap, nil when the cell gives none: the span holds
    /// exactly the words of `shownForm`, the form the sentence shows
    /// (`ConjugationQuestion.shownForm`, #389), case ignored. A clitic or
    /// μη(ν) between the words (θα σ' αγαπούμε), or an elided clitic glued
    /// to the form, blocks it, and so does a second occurrence of the form in
    /// the sentence (it would show the answer): the drill asks the cell as before.
    static func cell(_ example: ExampleSentence, shownForm: String?) -> SentenceGap? {
        guard let shownForm, let gap = split(example) else { return nil }
        let spanWords = words(gap.answer)
        guard !spanWords.isEmpty, spanWords == words(shownForm) else { return nil }
        return occursOnce(gap, in: example) ? gap : nil
    }

    /// The text of an option that shows the answer (0408): its first letter
    /// lower case, unless `word`, the word in learning, starts with a capital.
    func optionText(word: String) -> String { Self.optionText(answer, word: word) }

    /// `optionText` of any form: the Sentences options (0408, #432) show every
    /// form, the answer's and the other words', in the same way.
    static func optionText(_ form: String, word: String) -> String {
        guard let first = form.first, let wordFirst = word.first, !wordFirst.isUppercase else { return form }
        return first.lowercased() + form.dropFirst()
    }

    /// The sentence as VoiceOver reads it: the Greek or English words in
    /// their own voice, "blank" (the UI language's, `exercise.gap.blank`) at
    /// the gap, then the citation of the verb in `citationLang`'s voice. A
    /// composed Arabic line starts with U+200F (#119).
    func accessibilityLabel(blank: String, citation: String?, citationLang: String = ConjugationPlanner.lang,
                            locale: Locale) -> AttributedString {
        func spaced(_ text: String, leading: Bool) -> String {
            // A space only between words: none before punctuation ("blank?").
            guard !text.isEmpty, let edge = leading ? text.first : text.last, edge.isLetter || edge.isNumber else {
                return text
            }
            return leading ? " " + text : text + " "
        }
        var label = ExampleText.spoken(spaced(before, leading: false), lang: lang) + AttributedString(blank)
        label += ExampleText.spoken(spaced(after, leading: true), lang: lang)
        if let citation, !citation.isEmpty {
            label += AttributedString(locale.language.characterDirection == .rightToLeft ? "\u{060C} " : ", ")
                + ExampleText.spoken(citation, lang: citationLang)
        }
        return locale.language.characterDirection == .rightToLeft ? AttributedString("\u{200F}") + label : label
    }

    private static let apostrophes: Set<Unicode.Scalar> = ["'", "\u{2019}", "\u{02BC}"]
    private static let hyphens: Set<Unicode.Scalar> = ["-", "\u{2010}", "\u{2011}"]

    /// The example cut at its span, nil for an empty span or one outside the text.
    static func split(_ example: ExampleSentence) -> SentenceGap? {
        let scalars = Array(example.text.unicodeScalars)
        let span = example.form
        guard span.lowerBound >= 0, span.lowerBound < span.upperBound, span.upperBound <= scalars.count else {
            return nil
        }
        func text(_ part: ArraySlice<Unicode.Scalar>) -> String {
            var view = String.UnicodeScalarView()
            view.append(contentsOf: part)
            return String(view)
        }
        return SentenceGap(lang: example.lang, before: text(scalars[..<span.lowerBound]),
                           after: text(scalars[span.upperBound...]), answer: text(scalars[span]))
    }

    /// The words of a text, folded (`ConjugationQuestionBuilder.fold`): runs
    /// of letters, digits and marks, so "don't" is don and t.
    private static func tokens(_ text: String) -> [String] {
        rawTokens(text).map(ConjugationQuestionBuilder.fold)
    }

    /// The words of a text as it spells them: runs of letters, digits and marks.
    static func rawTokens(_ text: String) -> [String] {
        var result: [String] = []
        var current = String.UnicodeScalarView()
        for scalar in text.unicodeScalars {
            if CharacterSet.alphanumerics.contains(scalar) || scalar.properties.generalCategory == .nonspacingMark
                || scalar == "_" {
                current.append(scalar)
            } else if !current.isEmpty {
                result.append(String(current))
                current = String.UnicodeScalarView()
            }
        }
        if !current.isEmpty { result.append(String(current)) }
        return result
    }

    /// The words of a span or a form as the cell rule compares them: split
    /// at spaces, lowercased, NFC, without punctuation (accents kept).
    private static func words(_ text: String) -> [String] {
        text.split(whereSeparator: \.isWhitespace).map { ConjugationTense.exampleWord(String($0)) }.filter { !$0.isEmpty }
    }
}

/// When the drill asks a gap, and which forms its options leave out (0408,
/// "#413: the form in a sentence"). Pure.
enum DrillGapRule {
    typealias Slot = ConjugationQuestion.Slot

    /// The drill asks a gap question when the card is on rung 1 or higher
    /// (it has an answer), the cell's sentence gives a gap, and the sentence
    /// has a translation by learning's rule. `forced` (DEBUG `-drillGaps`)
    /// asks it on any rung. Otherwise the drill asks the cell as before.
    static func asksGap(step: Int, gap: SentenceGap?, hasTranslation: Bool, forced: Bool = false) -> Bool {
        gap != nil && hasTranslation && (forced || step >= 1)
    }

    /// The cells whose forms the options leave out, since with the tense
    /// hidden they also fit the translation: the twin cell (the same verb,
    /// voice and person in the other aspect of the tense, #390), and, with
    /// an English translation, the other "you" in the same tense (εσύ for
    /// εσείς, and the reverse).
    static func leftOut(facet: ConjugationFacet, person: ParadigmLayout.Person,
                        translationLang: String?) -> Set<Slot> {
        var slots: Set<Slot> = []
        if let twin = facet.tense.twin {
            slots.insert(Slot(facet: ConjugationFacet(twin, facet.voice), person: person))
        }
        if translationLang == "eng" {
            switch person {
            case .secondSingular: slots.insert(Slot(facet: facet, person: .secondPlural))
            case .secondPlural: slots.insert(Slot(facet: facet, person: .secondSingular))
            default: break
            }
        }
        return slots
    }
}

// MARK: - Statistics screen (0166, #164)

/// The statistics screen's use of the tenses (#164).
extension ConjugationTense {
    /// As in running text: "aorist", "subjunctive: simple form" (the title
    /// with its first letter in lower case).
    func text(locale: Locale) -> String {
        let title = title(locale: locale)
        guard let first = title.first else { return title }
        // No locale: Greek lowercasing in `el` keeps the accent anyway.
        return String(first).lowercased() + title.dropFirst()
    }

    /// The title of a stored tense; an unknown one as stored.
    static func title(of tense: String, locale: Locale) -> String {
        ConjugationTense(rawValue: tense)?.title(locale: locale) ?? tense
    }

    /// The tenses of `tallies` in the tables' order, unknown ones last.
    static func ordered(_ tallies: [String: Tally]) -> [(tense: String, tally: Tally)] {
        let known = allCases.compactMap { tense in tallies[tense.rawValue].map { (tense: tense.rawValue, tally: $0) } }
        let others = tallies.keys.filter { ConjugationTense(rawValue: $0) == nil }.sorted().map { (tense: $0, tally: tallies[$0]!) }
        return known + others
    }
}

extension LearnDay {
    /// "3 November" in the in-app language: day and month, Gregorian.
    func dayAndMonth(locale: Locale) -> String {
        var style = Date.FormatStyle(date: .omitted, time: .omitted, locale: locale, calendar: Self.calendar,
                                     timeZone: Self.calendar.timeZone)
        style = style.day().month(.wide)
        return utcDate.formatted(style)
    }

    /// The day of the month, as the calendar shows it.
    func dayOfMonth(locale: Locale) -> String {
        let style = Date.FormatStyle(date: .omitted, time: .omitted, locale: locale, calendar: Self.calendar,
                                     timeZone: Self.calendar.timeZone).day()
        return utcDate.formatted(style)
    }
}

/// The streak calendar: the last 5 weeks, Monday first whatever the
/// locale, today's week last; days after today are in it, blank.
enum StreakCalendar {
    static let weeks = 5

    /// 5 rows of 7 days, oldest first.
    static func days(today: LearnDay) -> [[LearnDay]] {
        var monday = today
        while !monday.isMonday { monday = monday.adding(days: -1) }
        let first = monday.adding(days: -7 * (weeks - 1))
        return (0..<weeks).map { week in (0..<7).map { first.adding(days: week * 7 + $0) } }
    }
}

/// What VoiceOver reads for the charts and the calendar (0166, "VoiceOver"),
/// composed with the in-app language's bundle. In a right-to-left language
/// each text starts with U+200F (#119).
enum ChartSummary {
    /// "Last 30 days: 412 exercises on 21 days. Goal met on 18 days. Best
    /// day: 2 November, 45 exercises." A day's goal comes from `streak`.
    /// The best day is the latest of the days with the most exercises.
    static func last30(_ points: [DayPoint], streak: StreakState, locale: Locale) -> String {
        let bundle = SettingsViewModel.localizedBundle(for: locale)
        let active = points.filter { $0.exercises > 0 }
        guard let best = active.max(by: { ($0.exercises, $0.day) < ($1.exercises, $1.day) }) else {
            return mark(locale) + localized("stats.chart.a11y.empty", bundle)
        }
        let total = active.reduce(0) { $0 + $1.exercises }
        let met = points.filter { streak.mark(on: $0.day) == .met }.count
        let sentences = [
            String(localized: "stats.chart.a11y.total \(exercises(total, bundle, locale)) \(days(active.count, bundle, locale))",
                   bundle: bundle, locale: locale),
            String(localized: "stats.chart.a11y.goalMet \(days(met, bundle, locale))", bundle: bundle, locale: locale),
            String(localized: "stats.chart.a11y.bestDay \(best.day.dayAndMonth(locale: locale)) \(exercises(best.exercises, bundle, locale))",
                   bundle: bundle, locale: locale),
        ]
        return mark(locale) + sentences.joined(separator: " ")
    }

    /// "Conjugation, last 30 days: aorist 82%, present 91%, future 64%."
    /// in the tables' order.
    static func tenses(_ tenses: [(tense: String, tally: Tally)], locale: Locale) -> String {
        let bundle = SettingsViewModel.localizedBundle(for: locale)
        let items = tenses.map { item in
            let name = ConjugationTense(rawValue: item.tense)?.text(locale: locale) ?? item.tense
            return "\(name) \(percent(item.tally.accuracy ?? 0, locale))"
        }
        let list = items.formatted(.list(type: .and, width: .narrow).locale(locale))
        return mark(locale) + String(localized: "stats.conjugation.a11y \(list)", bundle: bundle, locale: locale)
    }

    /// A calendar day: "3 November, goal met".
    static func day(_ day: LearnDay, mark dayMark: DayMark, locale: Locale) -> String {
        let bundle = SettingsViewModel.localizedBundle(for: locale)
        let date = day.dayAndMonth(locale: locale)
        let text: String
        switch dayMark {
        case .met: text = String(localized: "stats.day.met \(date)", bundle: bundle, locale: locale)
        case .frozen: text = String(localized: "stats.day.frozen \(date)", bundle: bundle, locale: locale)
        case .missed: text = String(localized: "stats.day.missed \(date)", bundle: bundle, locale: locale)
        case .open: text = String(localized: "stats.day.open \(date)", bundle: bundle, locale: locale)
        case .none: text = String(localized: "stats.day.none \(date)", bundle: bundle, locale: locale)
        }
        return mark(locale) + text
    }

    /// A share as a whole percent: "82%".
    static func percent(_ value: Double, _ locale: Locale) -> String {
        value.formatted(.percent.precision(.fractionLength(0)).locale(locale))
    }

    private static func exercises(_ count: Int, _ bundle: Bundle, _ locale: Locale) -> String {
        String(localized: "stats.count.exercises \(count)", bundle: bundle, locale: locale)
    }

    private static func days(_ count: Int, _ bundle: Bundle, _ locale: Locale) -> String {
        String(localized: "stats.count.days \(count)", bundle: bundle, locale: locale)
    }

    private static func localized(_ key: String, _ bundle: Bundle) -> String {
        bundle.localizedString(forKey: key, value: key, table: nil)
    }

    /// U+200F in a right-to-left language (#119).
    private static func mark(_ locale: Locale) -> String {
        locale.language.characterDirection == .rightToLeft ? "\u{200F}" : ""
    }
}

// MARK: - Grammar reference (0133, #172)
//
// 0133-grammar.md, "Reading" and "Pure model". A taught language's topics
// come from its pack (`grammar_topic`, `grammar_text`, `grammar_link`),
// read by `DatabaseService`. A body has the fixed shape
// `Scripts/build_grammar.py` writes; `GrammarDocument` parses it into
// blocks, which the views only render.

/// A topic as the Grammar screen lists it, with its title in the language
/// of the text it was read from: the explanation language asked, else
/// English.
struct GrammarTopicSummary: Hashable, Identifiable, Sendable {
    let id: String
    /// The language taught, ISO 639-3.
    let lang: String
    /// `A1` … `C2`.
    let level: String
    let ord: Int
    let title: String
    /// The text's language: the one asked, or `eng` when the topic has no
    /// text in it (the "explained in English" note).
    let explainLang: String
}

/// A class of words a topic applies to, as the files write it
/// (`grammar_link` kind `class`). #174 maps an entry to its classes
/// (`classes(paradigm:entryPOS:)`).
enum GrammarClass: String, CaseIterable, Sendable {
    case verb
    case verbConj1 = "verb.conj1"
    case verbConj2 = "verb.conj2"
    case verbPassive = "verb.passive"
    case noun, adj
}

/// One link of a topic's front matter.
struct GrammarLink: Hashable, Sendable {
    enum Kind: String, Sendable {
        case word, topic, tense
        case wordClass = "class"
    }

    let topicID: String
    let kind: Kind
    /// A Greek headword (NFC), a topic id, a `ConjugationTense` raw value or a class.
    let key: String
    let ord: Int
}

/// A topic with its text and links.
struct GrammarTopic: Equatable, Sendable {
    let summary: GrammarTopicSummary
    /// The Markdown after the title, forms tables rendered.
    let body: String
    /// The Words section: headwords, in order.
    let words: [String]
    /// The Related topics section, in order, titled in the explanation language.
    let related: [GrammarTopicSummary]
    /// The tenses the topic is about, in order: its Practise.
    let tenses: [ConjugationTense]
    let classes: Set<GrammarClass>

    /// `links` are the topic's own; unknown tenses and classes are skipped.
    init(summary: GrammarTopicSummary, body: String, links: [GrammarLink], related: [GrammarTopicSummary]) {
        let ordered = links.filter { $0.topicID == summary.id }.sorted { $0.ord < $1.ord }
        func keys(_ kind: GrammarLink.Kind) -> [String] { ordered.filter { $0.kind == kind }.map(\.key) }
        self.summary = summary
        self.body = body
        words = keys(.word)
        self.related = related
        tenses = keys(.tense).compactMap(ConjugationTense.init(rawValue:))
        classes = Set(keys(.wordClass).compactMap(GrammarClass.init(rawValue:)))
    }
}

/// An example: a Greek sentence and its translation in the explanation
/// language.
struct GrammarExample: Equatable {
    let greek: AttributedString
    let translation: AttributedString

    /// VoiceOver reads the Greek sentence, in the Greek voice, then the
    /// translation.
    var accessibilityLabel: AttributedString {
        translation.characters.isEmpty ? greek : greek + AttributedString(", ") + translation
    }
}

/// A block of a topic's body, in the order of the text.
enum GrammarBlock: Equatable {
    /// A paragraph of the rule.
    case paragraph(AttributedString)
    /// A `- ` list of the rule.
    case bullets([AttributedString])
    /// A table's caption, a line in bold.
    case caption(AttributedString)
    /// A table as #144's model, drawn by #144's section view.
    case table(InflectionTable.Section)
    case examples([GrammarExample])
    case watchOut([AttributedString])

    /// The rule: the text before the first table.
    var isRule: Bool {
        switch self {
        case .paragraph, .bullets: return true
        case .caption, .table, .examples, .watchOut: return false
        }
    }
}

/// Parses a topic's body: exactly the shape the build writes (0133, "Topic
/// files"). `<!-- … -->` lines are skipped; anything else becomes a plain
/// paragraph, never a failure.
enum GrammarDocument {
    /// The fixed markers, in English in every explanation language.
    static let examplesHeading = "## Examples"
    static let watchOutHeading = "## Watch out"

    private enum Part { case text, examples, watchOut }

    static func parse(body: String) -> [GrammarBlock] {
        let lines = body.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
        var blocks: [GrammarBlock] = []
        var part = Part.text
        var tables = 0
        var paragraph: [String] = []

        func flushParagraph() {
            guard !paragraph.isEmpty else { return }
            blocks.append(.paragraph(inline(paragraph.joined(separator: " "))))
            paragraph = []
        }

        var index = 0
        while index < lines.count {
            let line = lines[index]
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty || isComment(trimmed) {
                flushParagraph()
                index += 1
                continue
            }
            if trimmed == examplesHeading || trimmed == watchOutHeading {
                flushParagraph()
                part = trimmed == examplesHeading ? .examples : .watchOut
                index += 1
                continue
            }
            if line.hasPrefix("- ") {
                flushParagraph()
                let (item, next) = listItem(lines, at: index)
                index = next
                switch part {
                case .text:
                    let text = inline(item.joined(separator: " "))
                    if case let .bullets(items)? = blocks.last {
                        blocks[blocks.count - 1] = .bullets(items + [text])
                    } else {
                        blocks.append(.bullets([text]))
                    }
                case .examples:
                    let example = GrammarExample(greek: inline(item[0]),
                                                 translation: inline(item.dropFirst().joined(separator: " ")))
                    if case let .examples(items)? = blocks.last {
                        blocks[blocks.count - 1] = .examples(items + [example])
                    } else {
                        blocks.append(.examples([example]))
                    }
                case .watchOut:
                    let text = inline(item.joined(separator: " "))
                    if case let .watchOut(items)? = blocks.last {
                        blocks[blocks.count - 1] = .watchOut(items + [text])
                    } else {
                        blocks.append(.watchOut([text]))
                    }
                }
                continue
            }
            if part == .text && trimmed.hasPrefix("|") {
                flushParagraph()
                var end = index
                while end < lines.count && lines[end].trimmingCharacters(in: .whitespaces).hasPrefix("|") {
                    end += 1
                }
                let tableLines = lines[index..<end].map { $0.trimmingCharacters(in: .whitespaces) }
                if let section = table(tableLines, number: tables + 1) {
                    tables += 1
                    blocks.append(.table(section))
                } else {
                    blocks += tableLines.map { .paragraph(inline($0)) }
                }
                index = end
                continue
            }
            if part == .text && isCaption(trimmed) {
                flushParagraph()
                blocks.append(.caption(inline(trimmed)))
                index += 1
                continue
            }
            paragraph.append(trimmed)
            index += 1
        }
        flushParagraph()
        return blocks
    }

    /// The rule's words, counted as the build counts them: whitespace-
    /// separated tokens with a letter, after removing the Markdown marks
    /// (`*`, `~`, `` ` ``), in the text lines before the first table,
    /// caption or heading.
    static func ruleWordCount(body: String) -> Int {
        var count = 0
        for line in body.components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("|") || trimmed.hasPrefix("#") || isCaption(trimmed) { break }
            if trimmed.isEmpty || isComment(trimmed) { continue }
            let plain = trimmed.filter { !"*~`".contains($0) }
            count += plain.split(whereSeparator: \.isWhitespace).filter { $0.contains(where: \.isLetter) }.count
        }
        return count
    }

    /// Inline Markdown (bold, italic, strikethrough), as Definition parses
    /// it, with every Greek run in the Greek voice.
    static func inline(_ text: String) -> AttributedString {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        let parsed = (try? AttributedString(markdown: text, options: options)) ?? AttributedString(text)
        return taggingGreek(parsed)
    }

    /// `text` with each run of Greek letters (U+0370–U+03FF, U+1F00–U+1FFF)
    /// marked `languageIdentifier = "el"`, as #144's labels, so VoiceOver
    /// speaks it in Greek inside English or Russian text. Runs only spaces
    /// apart are one run, so a Greek phrase is read in one voice.
    static func taggingGreek(_ text: AttributedString) -> AttributedString {
        var result = text
        var runs: [Range<AttributedString.Index>] = []
        var start: AttributedString.Index?
        var end: AttributedString.Index?
        var gapIsSpace = true
        let characters = result.characters
        var index = characters.startIndex
        while index < characters.endIndex {
            let next = characters.index(after: index)
            let character = characters[index]
            if isGreek(character) {
                if start == nil || !gapIsSpace {
                    if let start, let end { runs.append(start..<end) }
                    start = index
                }
                end = next
                gapIsSpace = true
            } else if start != nil && !character.isWhitespace {
                gapIsSpace = false
            }
            index = next
        }
        if let start, let end { runs.append(start..<end) }
        for run in runs {
            result[run].languageIdentifier = "el"
        }
        return result
    }

    static func isGreek(_ character: Character) -> Bool {
        guard let scalar = character.unicodeScalars.first else { return false }
        return (0x0370...0x03FF).contains(scalar.value) || (0x1F00...0x1FFF).contains(scalar.value)
    }

    /// A caption: one bold span, "**Most verbs**", not a rule line that
    /// starts and ends in bold, "**ο** and **η**" (the build's `CAPTION`).
    static func isCaption(_ line: String) -> Bool {
        guard line.count > 4, line.hasPrefix("**"), line.hasSuffix("**") else { return false }
        return !line.dropFirst(2).dropLast(2).contains("*")
    }

    private static func isComment(_ line: String) -> Bool {
        line.hasPrefix("<!--") && line.hasSuffix("-->")
    }

    /// The item starting at `index` (`- `) and its indented lines; returns
    /// the item's lines, trimmed, and the index after it.
    private static func listItem(_ lines: [String], at index: Int) -> ([String], Int) {
        var item = [String(lines[index].dropFirst(2)).trimmingCharacters(in: .whitespaces)]
        var next = index + 1
        while next < lines.count, let first = lines[next].first, first == " " || first == "\t" {
            let trimmed = lines[next].trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { break }
            item.append(trimmed)
            next += 1
        }
        return (item, next)
    }

    /// A pipe table as #144's section: the header row gives the columns; an
    /// empty top-left cell makes the first column the row headers. Each
    /// cell's forms are split at " / ". Ids: the section `grammar_table_<n>`,
    /// cells `grammar_cell_<n>_<row>_<column>` (rows and columns from 0).
    /// Each cell reads "column, row, text" (a table without row headers
    /// names its row by the first cell), its Greek in the Greek voice. Nil
    /// without a header and a separator line.
    private static func table(_ lines: [String], number: Int) -> InflectionTable.Section? {
        guard lines.count >= 2, isSeparator(lines[1]) else { return nil }
        let header = cells(lines[0])
        guard !header.isEmpty else { return nil }
        let hasRowHeaders = header[0].isEmpty
        let titles = hasRowHeaders ? Array(header.dropFirst()) : header
        guard !titles.isEmpty else { return nil }
        let columns = titles.enumerated().map {
            InflectionTable.Header(id: "grammar_column_\(number)_\($0.offset)", title: $0.element)
        }
        let rows = lines.dropFirst(2).enumerated().map { rowIndex, line -> InflectionTable.Row in
            var values = cells(line)
            let rowTitle = hasRowHeaders ? (values.isEmpty ? "" : values.removeFirst()) : nil
            values = Array((values + Array(repeating: "", count: titles.count)).prefix(titles.count))
            let rowCells = values.enumerated().map { column, text -> InflectionTable.Cell in
                let rowName = rowTitle ?? (column > 0 ? values[0] : "")
                let spoken = [titles[column], rowName, text.isEmpty ? InflectionTable.Cell.missing : text]
                    .filter { !$0.isEmpty }.joined(separator: ", ")
                return InflectionTable.Cell(id: "grammar_cell_\(number)_\(rowIndex)_\(column)",
                                            forms: text.isEmpty ? [] : text.components(separatedBy: " / "),
                                            accessibilityLabel: taggingGreek(AttributedString(spoken)))
            }
            return InflectionTable.Row(id: "grammar_row_\(number)_\(rowIndex)",
                                       header: rowTitle.map {
                                           InflectionTable.Header(id: "grammar_row_header_\(number)_\(rowIndex)", title: $0)
                                       },
                                       cells: rowCells)
        }
        return InflectionTable.Section(id: "grammar_table_\(number)", heading: nil, title: nil, isMain: true,
                                       columns: columns, rows: rows)
    }

    /// The cells of a pipe-table line, trimmed, Markdown marks removed.
    private static func cells(_ line: String) -> [String] {
        var inner = Substring(line.trimmingCharacters(in: .whitespaces))
        if inner.hasPrefix("|") { inner = inner.dropFirst() }
        if inner.hasSuffix("|") { inner = inner.dropLast() }
        return inner.components(separatedBy: "|").map {
            String(inline($0.trimmingCharacters(in: .whitespaces)).characters)
        }
    }

    /// `|---|:---:|`: the line under the header.
    private static func isSeparator(_ line: String) -> Bool {
        let parts = cells(line)
        return !parts.isEmpty && parts.allSatisfy { part in
            !part.isEmpty && part.contains("-") && part.allSatisfy { $0 == "-" || $0 == ":" }
        }
    }
}

// MARK: - Grammar: Practise for a topic's tenses (0133, #172)

extension DrillScope {
    /// Practise's verbs when no built-in Greek list is checked and the user
    /// answers "Greek A1" (0133, Open question 1).
    static let greekA1: WordListID = "ky-ell-a1"

    /// The level of a topic's drill: `level` ("Tenses up to"), raised to the
    /// lowest level that asks one of `tenses` in an active verb.
    static func tenseRunLevel(_ tenses: Set<ConjugationTense>, from level: DrillLevel) -> DrillLevel {
        guard let lowest = tenses.map({ DrillLevel.mainLevel(of: $0, voice: .active) }).min() else { return level }
        return max(level, lowest)
    }

    /// The tenses of `tenses` a drill at `level` asks: those Practise names.
    static func askedTenses(_ tenses: [ConjugationTense], level: DrillLevel) -> [ConjugationTense] {
        tenses.filter { DrillLevel.mainLevel(of: $0, voice: .active) <= level }
    }
}

// MARK: - Grammar: links from Definition and the drill (0133, #174)
//
// 0133-grammar.md, "Links from the Definition screen" and "Rule in the
// drill". A topic links the words it lists (by word) and the classes of
// words it names (by class, from the entry's table). Pure: the callers read
// the language's links and topics once and pass them in.

extension GrammarClass {
    /// The conjugation of a verb by its present εγώ form: `verbConj2` for
    /// -άω or an accented -ώ (αγαπάω, μπορώ), `verbConj1` for an unaccented
    /// -ω (γράφω, λέω, ζω), nil otherwise.
    static func conjugation(ofPresent form: String) -> GrammarClass? {
        let scalars = Array(form.lowercased().precomposedStringWithCanonicalMapping.unicodeScalars)
        switch scalars.last {
        // ώ
        case "\u{03CE}": return .verbConj2
        // ω: -άω is the second conjugation, any other -ω the first.
        case "\u{03C9}": return scalars.dropLast().last == "\u{03AC}" ? .verbConj2 : .verbConj1
        default: return nil
        }
    }

    /// The classes of an entry, from the table it shows (`paradigm`, nil
    /// without one): a verb is `verbPassive` when its main voice is the
    /// passive, else `verb` and its conjugation; a noun or a proper noun is
    /// `noun`, an adjective `adj`. Without a table, a noun or an adjective
    /// by the entry's part of speech (#144's label map); a verb has none.
    static func classes(paradigm: LemmaParadigm?, entryPOS: String) -> Set<GrammarClass> {
        guard let paradigm else {
            return Set(InflectionLookup.lemmaPOS(forEntryPOS: entryPOS).compactMap(nominal))
        }
        guard paradigm.pos == "verb" else { return nominal(paradigm.pos).map { Set([$0]) } ?? [] }
        return verbClasses(ParadigmLayout.voiceForms(paradigm.cells))
    }

    /// A verb's classes from its voices: `verbPassive` for a verb with
    /// passive forms only; otherwise `verb` and the conjugation of the
    /// active voice's first present εγώ form.
    static func verbClasses(_ voices: [ParadigmLayout.Voice: ParadigmLayout.VoiceForms]) -> Set<GrammarClass> {
        guard ParadigmLayout.mainVoice(voices) == .active else { return [.verbPassive] }
        var classes: Set<GrammarClass> = [.verb]
        if let present = voices[.active]?.forms(.present, .firstSingular).first,
           let conjugation = conjugation(ofPresent: present) {
            classes.insert(conjugation)
        }
        return classes
    }

    /// `noun` for a noun or a proper noun, `adj` for an adjective.
    private static func nominal(_ pos: String) -> GrammarClass? {
        switch pos {
        case "noun", "name": return .noun
        case "adj": return .adj
        default: return nil
        }
    }
}

/// What a topic can link to: an entry's words (its headword and the lemma
/// of the table it shows), its classes, and the tenses its verb has.
struct GrammarSubject: Equatable, Sendable {
    /// NFC.
    let words: Set<String>
    let classes: Set<GrammarClass>
    /// The tenses with a form in the verb's main voice; empty for others.
    let tenses: Set<ConjugationTense>
    /// The classes come from the entry's part of speech alone (no table).
    let classesFromPartOfSpeech: Bool

    init(words: Set<String>, classes: Set<GrammarClass>, tenses: Set<ConjugationTense>,
         classesFromPartOfSpeech: Bool = false) {
        self.words = Set(words.map(\.precomposedStringWithCanonicalMapping))
        self.classes = classes
        self.tenses = tenses
        self.classesFromPartOfSpeech = classesFromPartOfSpeech
    }

    /// A Definition entry: its headword, the lemma of the table it shows
    /// (πάω → πηγαίνω), the classes of that table or else of its part of
    /// speech, and the tenses of a verb's table. `paradigm` is nil when the
    /// entry shows no table (σε still links by its word).
    init(headword: String, paradigm: LemmaParadigm?, entryPOS: String) {
        var words: Set<String> = [headword]
        var tenses: Set<ConjugationTense> = []
        if let paradigm {
            words.insert(paradigm.word)
            if paradigm.pos == "verb" {
                let voices = ParadigmLayout.voiceForms(paradigm.cells)
                tenses = voices[ParadigmLayout.mainVoice(voices)].map { Self.tenses(of: $0) } ?? []
            }
        }
        self.init(words: words, classes: GrammarClass.classes(paradigm: paradigm, entryPOS: entryPOS),
                  tenses: tenses, classesFromPartOfSpeech: paradigm == nil)
    }

    /// The tenses with a form in `voice` for some person, with E5's θα / να
    /// fallback (`ConjugationTense.forms`): έχω has a future, no aorist.
    static func tenses(of voice: ParadigmLayout.VoiceForms) -> Set<ConjugationTense> {
        let lacksDependent = ConjugationTense.lacksDependent(voice)
        return Set(ConjugationTense.allCases.filter { tense in
            tense.persons.contains { !tense.forms(voice, $0, lacksDependent: lacksDependent).isEmpty }
        })
    }
}

/// Which topics apply to an entry or a drill question (0133, "Links from
/// the Definition screen", its rules and the part-of-speech rule after
/// rule 4).
enum GrammarLinks {
    /// One topic's links, gathered.
    private struct Links {
        var words: Set<String> = []
        var classes: Set<GrammarClass> = []
        var tenses: Set<ConjugationTense> = []
    }

    /// The topics of `topics` that apply to `subject`, in level order, then
    /// topic order:
    /// 1. a topic that lists one of the subject's words;
    /// 2. a topic of one of its classes,
    /// 3. which, when it is about tenses, needs one of them in the verb;
    /// 4. a class topic about a tense a listed topic has is dropped (the
    ///    listed word wins its tenses: πηγαίνω gets the irregular aorists,
    ///    not the regular one);
    /// 5. a word without a table that a topic lists gets no class from its
    ///    part of speech alone: εγώ and θα, which El–En · FD calls nouns,
    ///    keep only the topic that lists them; ώρα, a noun with a table,
    ///    keeps its noun topics.
    static func topics(for subject: GrammarSubject, topics: [GrammarTopicSummary],
                       links: [GrammarLink]) -> [GrammarTopicSummary] {
        let byTopic = gather(links)
        let listed = topics.filter { !(byTopic[$0.id]?.words ?? []).isDisjoint(with: subject.words) }
        let classes = subject.classesFromPartOfSpeech && !listed.isEmpty ? [] : subject.classes
        let won = listed.reduce(into: Set<ConjugationTense>()) { $0.formUnion(byTopic[$1.id]?.tenses ?? []) }
        let byClass = topics.filter { topic in
            let own = byTopic[topic.id] ?? Links()
            return own.words.isDisjoint(with: subject.words) && !own.classes.isDisjoint(with: classes)
                && (own.tenses.isEmpty || !own.tenses.isDisjoint(with: subject.tenses))
                && own.tenses.isDisjoint(with: won)
        }
        return (listed + byClass).sorted { ($0.level, $0.ord) < ($1.level, $1.ord) }
    }

    /// The topic of a drill question (0133, "Rule in the drill"): the first
    /// topic of the facet's tense that the rules give the drilled verb, with
    /// the classes and tenses of the asked voice. A passive facet has a
    /// topic only for a verb with passive forms only, from a topic that
    /// lists it. Nil for a tense without a topic.
    static func ruleTopic(verb: DrillVerb, facet: ConjugationFacet, topics: [GrammarTopicSummary],
                          links: [GrammarLink]) -> GrammarTopicSummary? {
        // A passive facet: only a verb with passive forms only, and only from
        // a topic that lists it (Kirill, 2026-11-08: έρχομαι's aorist →
        // Irregular aorists). Listed topics teach the active forms, so
        // γράφομαι gets no Rule from the first conjugation.
        guard facet.voice == .active || verb.mainVoice == .passive else { return nil }
        let subject = GrammarSubject(
            words: [verb.word, verb.citation],
            classes: facet.voice == .active ? GrammarClass.verbClasses(verb.voices) : [],
            tenses: Set(verb.cells.keys.filter { $0.voice == facet.voice }.map(\.tense)))
        let byTopic = gather(links)
        return Self.topics(for: subject, topics: topics, links: links)
            .first { byTopic[$0.id]?.tenses.contains(facet.tense) ?? false }
    }

    /// The topic whose `words` are the drill's "irregular" list (#363).
    static let irregularAorists = "ell-aorist-irregular"

    /// Whether the drill marks this question "irregular" (0132, "Irregular
    /// forms (#363)"): an aorist-stem tense in the verb's main voice, with a
    /// dependent form (not the θα / να + present fallback), of a verb that
    /// `irregularAorists` lists by its word or citation.
    static func marksIrregular(verb: DrillVerb, facet: ConjugationFacet, links: [GrammarLink]) -> Bool {
        guard ConjugationTense.aoristStem.contains(facet.tense), facet.voice == verb.mainVoice,
              let voice = verb.voices[facet.voice], !ConjugationTense.lacksDependent(voice) else { return false }
        let words = Set([verb.word, verb.citation].map(\.precomposedStringWithCanonicalMapping))
        return links.contains {
            $0.topicID == irregularAorists && $0.kind == .word
                && words.contains($0.key.precomposedStringWithCanonicalMapping)
        }
    }

    private static func gather(_ links: [GrammarLink]) -> [String: Links] {
        var result: [String: Links] = [:]
        for link in links {
            var own = result[link.topicID] ?? Links()
            switch link.kind {
            case .word: own.words.insert(link.key.precomposedStringWithCanonicalMapping)
            case .wordClass:
                if let found = GrammarClass(rawValue: link.key) { own.classes.insert(found) }
            case .tense:
                if let tense = ConjugationTense(rawValue: link.key) { own.tenses.insert(tense) }
            case .topic:
                break
            }
            result[link.topicID] = own
        }
        return result
    }
}

// MARK: - Kept lesson (0131, #296)

/// One item of a kept lesson: a word card and whether it is a wrong
/// answer's retry, which does not come back again.
struct LessonItem: Hashable, Sendable {
    let card: CardKey
    var isRetry = false
}

/// The daily session closed before its end (`learn_lesson`): the items
/// left, in order, and the answers given. Pure; the JSON of `items` is
/// `[{"word":"γράφω","kind":"production","retry":false}, …]`.
struct KeptLesson: Hashable, Sendable {
    let lang: String
    /// The learning day it started: on another day it is not offered.
    let day: LearnDay
    /// Its log rows' `run_id`.
    let runID: UUID
    /// Answers given so far: the bar's value.
    var answered: Int
    var items: [LessonItem]

    private struct StoredItem: Codable {
        let word: String
        let kind: String
        let retry: Bool
    }

    /// `items` as stored.
    var itemsJSON: String {
        let stored = items.map { StoredItem(word: $0.card.word.word, kind: $0.card.kind.rawValue, retry: $0.isRetry) }
        let data = (try? JSONEncoder().encode(stored)) ?? Data("[]".utf8)
        return String(decoding: data, as: UTF8.self)
    }

    /// The items of a stored `items` text of `lang`; nil when unreadable.
    static func items(json: String, lang: String) -> [LessonItem]? {
        guard let stored = try? JSONDecoder().decode([StoredItem].self, from: Data(json.utf8)) else { return nil }
        var items: [LessonItem] = []
        for item in stored {
            guard let kind = CardKind(rawValue: item.kind), CardKind.wordKinds.contains(kind) else { return nil }
            items.append(LessonItem(card: CardKey(word: WordKey(lang: lang, word: item.word), kind: kind), isRetry: item.retry))
        }
        return items
    }
}
