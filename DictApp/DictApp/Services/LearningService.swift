// LearningService.swift
// Learning words with spaced repetition (0131-learning.md): the services
// around the store. The clock (#157), the languages (#158), the feedback
// and the runs' launch options (#159), the new words a run starts (#161),
// the daily reminder and the tab router (#162).

import AVFoundation
import Combine
import Foundation
import os
import SwiftUI
import UIKit
import UserNotifications

// MARK: - Clock (#157)

/// The learning day of `now`. A day starts at 4 AM local time, as in Anki:
/// an answer at 00:30 counts for the day before (Kirill, 2026-11-03).
/// Injected into the view models; the store takes `today` as an argument.
struct LearningClock: Sendable {
    /// The hour a learning day starts at.
    static let dayStartHour = 4

    var now: @Sendable () -> Date = { Date() }
    /// Gregorian, in the current time zone.
    var calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .autoupdatingCurrent
        return calendar
    }()

    var today: LearnDay { Self.day(at: now(), calendar: calendar) }

    /// The local date of `date`, or the day before when its local hour is
    /// under 4. Calendar arithmetic, never "minus 4 hours": on a
    /// daylight-saving change day the two differ for an hour.
    static func day(at date: Date, calendar: Calendar) -> LearnDay {
        guard calendar.component(.hour, from: date) < dayStartHour,
              let dayBefore = calendar.date(byAdding: .day, value: -1, to: date) else {
            return LearnDay(date: date, calendar: calendar)
        }
        return LearnDay(date: dayBefore, calendar: calendar)
    }
}

// MARK: - Languages and pairs (#158)

/// 0237's side of choosing a pair (0237, "For E3 and E4"): which languages
/// have built-in lists, what a pair still has to download, and its install.
/// A protocol so tests inject a fake. The offered pairs themselves are
/// `DatabaseService.learningPairs()`.
protocol PairPacksInstalling: Sendable {
    /// The languages with built-in lists (`PackCatalog.languages`, `hasBuiltInLists`).
    var languagesWithLists: Set<String> { get }
    /// The packs the pair needs, in install order (`CatalogPair.packs`);
    /// empty for a pair the catalog lacks (an import's, #208).
    func packs(of pair: LearningPair) async -> [PackID]
    /// The bytes of the pair's packs not installed yet
    /// (`CatalogPair.downloadSize(installed:)`); 0 when none is missing.
    func downloadSize(of pair: LearningPair) async -> Int64
    /// Installs the pair's missing packs (a limited pair's are its
    /// (lang, meanings) pair's); returns at once when none is missing.
    /// Throws the first pack's `PackError`; each pack's progress and
    /// failure show in `PackStatusModel`.
    func installPair(lang: String, via: String) async throws
    /// #418: installs or updates one pack to the catalog's version
    /// (`PackService.install`); at once when it is current.
    func install(_ id: PackID) async throws
}

/// 0237's catalog and `PackService`: the pairs' packs and sizes come from
/// the catalog the service read at launch, and their install is the
/// service's, the only network the app uses (a download the user started
/// by choosing a pair).
struct CatalogPairPacks: PairPacksInstalling {
    var service: PackService = .shared

    var languagesWithLists: Set<String> {
        Set(PackCatalog.languages.filter(\.hasBuiltInLists).map(\.lang))
    }

    func packs(of pair: LearningPair) async -> [PackID] {
        await catalogPair(pair)?.packs ?? []
    }

    func downloadSize(of pair: LearningPair) async -> Int64 {
        guard let catalogPair = await catalogPair(pair) else { return 0 }
        let installed = await service.installedPacks().filter(\.usable).map(\.id)
        return catalogPair.downloadSize(installed: Set(installed))
    }

    func installPair(lang: String, via: String) async throws {
        try await service.installPair(lang: lang, via: via)
    }

    func install(_ id: PackID) async throws {
        try await service.install(id)
    }

    private func catalogPair(_ pair: LearningPair) async -> CatalogPair? {
        await service.catalog.pairs.first { $0.lang == pair.lang && $0.via == pair.via }
    }
}

/// The learned languages (`learning_languages`) and their vias
/// (`learning_via`): choosing a pair, from the picker, from "Learn %@ via
/// %@?" on a word or from E3's import, changing a via and stopping a
/// language (#162). Learning a language is explicit (Kirill, 2026-11-03)
/// and goes through a pair (Kirill, 2026-11-04).
@MainActor
final class LearningLanguageService {
    static let shared = LearningLanguageService()

    let packs: any PairPacksInstalling
    /// The in-app language's code (`en`, `el`): the default via's first choice.
    let uiLanguage: @MainActor () -> String
    private let db: DatabaseService
    private let settings: SettingsService
    private let clock: LearningClock

    init(db: DatabaseService = .shared, settings: SettingsService = .shared,
         packs: any PairPacksInstalling = CatalogPairPacks(), clock: LearningClock = LearningClock(),
         uiLanguage: @escaping @MainActor () -> String = { LocalizationManager.shared.currentLanguage.code }) {
        self.db = db
        self.settings = settings
        self.packs = packs
        self.clock = clock
        self.uiLanguage = uiLanguage
    }

    /// In the order chosen.
    var learned: [String] { settings.learningLanguages }

    func isLearned(_ lang: String) -> Bool { learned.contains(lang) }

    /// The language the Learn home shows, nil when none is learned.
    var chosen: String? {
        get { LearningLanguages.chosen(stored: settings.learningLanguage, learned: learned) }
        set { settings.learningLanguage = newValue }
    }

    /// The pair `lang` is learned through: its stored via while offered,
    /// else its default; nil for a language without a pair (Other).
    func pair(for lang: String) async throws -> LearningPair? {
        LearningPairs.pair(for: lang, stored: settings.learningVia, offered: try await db.learningPairs().keys,
                           uiLanguage: uiLanguage())
    }

    /// Where `lang`'s words find their meanings (`LearningPairs.sourceOrder`):
    /// the dictionaries from `lang` into `meaningsLang`, the pair's, first,
    /// then the rest of Dictionary Order, enabled ones first in each part.
    /// Until an order is stored, Dictionary Order is the default the
    /// Settings screen derives (#74, #92). Without a pair (`meaningsLang`
    /// nil, Other), Dictionary Order, enabled first.
    func sourceOrder(lang: String, meaningsLang: String?) async throws -> [String] {
        let pairs = try await db.learningPairs()
        let order: [String]
        if let stored = settings.dictionaryOrder {
            order = stored
        } else {
            let sources = try await db.fetchSourceStats().map(\.source)
            order = DictionaryGrouping.groupedOrder(DictionaryDefaults.defaultOrder(forLanguageCode: uiLanguage(),
                                                                                    sources: sources))
        }
        let enabled = settings.enabledSources
        guard let meaningsLang else {
            func isOn(_ source: String) -> Bool { enabled?.contains(source) ?? true }
            return order.filter(isOn) + order.filter { !isOn($0) }
        }
        // A limited pair's dictionaries are those of (lang, meanings).
        return LearningPairs.sourceOrder(pair: LearningPair(lang: lang, via: meaningsLang), pairSources: pairs,
                                         dictionaryOrder: order, enabled: enabled)
    }

    /// Chooses `pair`: its language appended to the learned languages
    /// (once) and made the chosen one, its via stored, its My words not in
    /// learning yet enrolled, and the install of the pair's missing packs
    /// started. Returns that install; the pair stays chosen if it fails.
    @discardableResult
    func learn(_ pair: LearningPair) async throws -> Task<Void, any Error> {
        settings.learningVia[pair.lang] = pair.via
        try await add(pair.lang)
        return install(pair)
    }

    /// Learn on a word, E3's import, E5's and E6's Practise, after their
    /// alert: `lang` through its pair (`pair(for:)`), or alone when it has
    /// none (Other), with nothing to install.
    @discardableResult
    func learn(language lang: String) async throws -> Task<Void, any Error>? {
        if let pair = try await pair(for: lang) {
            return try await learn(pair)
        }
        try await add(lang)
        return nil
    }

    /// #162: a learned language's new via, from the next question. Changes
    /// no data; installs the new pair's missing packs.
    @discardableResult
    func setVia(_ via: String, for lang: String) -> Task<Void, any Error> {
        settings.learningVia[lang] = via
        return install(LearningPair(lang: lang, via: via))
    }

    /// Stop learning `lang`: it leaves the learned languages. Its cards, log,
    /// checked lists and via stay as they are, so choosing it again resumes.
    func stop(_ lang: String) {
        settings.learningLanguages = learned.filter { $0 != lang }
    }

    /// #293: a drag on the pair tabs writes the order, when `languages` are
    /// the learned ones (a drag begun before another window added or
    /// stopped one changes nothing).
    func reorder(_ languages: [String]) {
        guard languages.count == learned.count, Set(languages) == Set(learned) else { return }
        settings.learningLanguages = languages
    }

    private func add(_ lang: String) async throws {
        if !isLearned(lang) {
            settings.learningLanguages = learned + [lang]
        }
        chosen = lang
        try await db.enrolMyWords(lang: lang, today: clock.today)
    }

    /// Installs the missing packs of `pair` (0237), in the background: the
    /// Learn home shows their progress, or the failure with Try again,
    /// which calls this again.
    @discardableResult
    func install(_ pair: LearningPair) -> Task<Void, any Error> {
        install(pair, retrying: [])
    }

    /// Try again (#418): installs `failed`, packs of `pair` whose install or
    /// update failed, each by its id, then the pair's missing packs, in the
    /// background. An update that failed leaves its pack usable at the older
    /// version, which the pair's install skips.
    @discardableResult
    func install(_ pair: LearningPair, retrying failed: [PackID]) -> Task<Void, any Error> {
        let packs = packs
        return Task {
            for id in failed {
                try await packs.install(id)
            }
            try await packs.installPair(lang: pair.lang, via: pair.via)
        }
    }

    /// #418: the update of one pack (the lists update row on the Learn
    /// home), in the background, as the Languages screen's Update runs it.
    @discardableResult
    func update(_ id: PackID) -> Task<Void, any Error> {
        let packs = packs
        return Task { try await packs.install(id) }
    }
}

// MARK: - New words (#161)

/// The new words a run starts today in one language (0131, "New words"), up
/// to the daily limit (`learning_new_per_day`) minus the words of the
/// language started today:
/// 1. the words in learning never answered, not paused, oldest first: My
///    words, and list words an unfinished run picked (`newPool`);
/// 2. then the checked lists' next words (E3's `nextNewWords`, in the
///    `learning_new_order` order, every key in learning excluded, paused
///    ones too), which are not in learning yet.
///
/// A word without a meaning in the pair takes no slot (Meanings, rule 4):
/// the pick reads past it, in pages for the lists, and a skipped list word
/// is not picked, so it gets no row. The Learn home counts the pick; a run
/// introduces its list words (`DatabaseService.introduce`).
@MainActor
struct NewWordPicker {
    struct Pick: Equatable {
        /// In learning, never answered.
        var pool: [LearnWord] = []
        /// Not in learning yet, in E3's order.
        var lists: [WordListItem] = []
        /// The meaning in the pair of each word of `lists`: match the
        /// pairs shows the words it picks before they are in learning (#160).
        var listMeanings: [WordKey: String] = [:]

        var count: Int { pool.count + lists.count }
    }

    /// The lists' words are read in pages of at least this many.
    static let pageSize = 10

    let db: DatabaseService
    let settings: SettingsService

    /// New words left today in `lang`: the daily limit minus the words
    /// started today, never below 0. The limit is per language.
    func left(lang: String, today: LearnDay) async throws -> Int {
        max(0, settings.learningNewPerDay - (try await db.startedCount(on: today, lang: lang)))
    }

    /// At most `left(lang:today:)` new words, and at most `limit`, each with
    /// a meaning in `meaningsLang` (nil: Other, rule 3) looked up through
    /// `sourceOrder`, the pair's dictionaries first.
    func pick(lang: String, meaningsLang: String?, sourceOrder: [String], today: LearnDay,
              limit: Int = .max) async throws -> Pick {
        let wanted = min(try await left(lang: lang, today: today), max(limit, 0))
        guard wanted > 0 else { return Pick() }
        var pick = Pick()
        let pool = try await db.newPool(lang: lang, limit: .max)
        let poolMeanings = try await db.meanings(of: pool.map(MeaningQuery.init), lang: lang,
                                                 meaningsLang: meaningsLang, sourceOrder: sourceOrder)
        pick.pool = Array(pool.filter { poolMeanings[$0.key] != nil }.prefix(wanted))
        let lists = settings.learningListIDs
        guard pick.count < wanted, !lists.isEmpty else { return pick }
        let enrolled = try await db.enrolledKeys()
        let order = settings.learningNewOrder
        var read = 0
        while pick.count < wanted {
            let count = read + max(wanted - pick.count, Self.pageSize)
            let items = try await db.nextNewWords(in: lang, from: lists, count: count, excluding: enrolled, order: order)
            let page = Array(items.dropFirst(read))
            let meanings = try await meanings(of: page, lang: lang, meaningsLang: meaningsLang, sourceOrder: sourceOrder)
            let taken = page.filter { meanings[$0.key] != nil }.prefix(wanted - pick.count)
            pick.lists += taken
            for item in taken {
                pick.listMeanings[item.key] = meanings[item.key]
            }
            guard items.count == count else { break }
            read = items.count
        }
        return pick
    }

    /// The meanings in the pair of the `items` that have one, as
    /// `meanings(of:)` finds them once they are in learning: the list's
    /// translation, else the headword (or term) in the pair's dictionaries;
    /// for Other, the translation, else the entry the word will open.
    private func meanings(of items: [WordListItem], lang: String, meaningsLang: String?,
                          sourceOrder: [String]) async throws -> [WordKey: String] {
        var queries: [MeaningQuery] = []
        for item in items {
            var entry: EntryKey?
            if meaningsLang == nil, Gloss.listMeaning(translation: item.translation, translationLang: item.translationLang,
                                                      meaningsLang: nil) == nil {
                entry = try await db.entry(for: item, sourceOrder: sourceOrder).map(EntryKey.init)
            }
            queries.append(MeaningQuery(key: item.key, lookup: item.headword ?? item.term, translation: item.translation,
                                        translationLang: item.translationLang, entry: entry,
                                        partOfSpeech: item.partOfSpeech))
        }
        return try await db.meanings(of: queries, lang: lang, meaningsLang: meaningsLang, sourceOrder: sourceOrder)
    }
}

// MARK: - Feedback (#159)

/// The learning sounds (0131, Sounds; #300).
enum FeedbackSound: String, CaseIterable, Sendable {
    /// A right or accent answer.
    case right
    /// A wrong answer or "Don't know".
    case wrong
    /// A daily lesson's summary appears.
    case lessonComplete
    /// A run's summary appears, and today's exercises reached the goal.
    case goalReached
    /// A pair matched in match the pairs.
    case pairRight
    /// A wrong pair.
    case pairWrong
    /// A daily lesson's first question appears (#340): Mellstroy's only.
    case lessonStarted
}

/// The sound themes (0131, Sounds; #291): each has its own sounds.
/// Settings → Learning → Sound theme; Classic, #300's sounds, by default.
/// The first six are synthesized (`ToneSynth`); Mellstroy is recorded clips
/// (#340).
enum SoundTheme: String, CaseIterable, Sendable {
    case classic, cheerful, retro, grumpy, silly, meme, mellstroy

    /// Its name in the catalog, "Cheerful". A plain `String` key: an
    /// interpolated literal would look up the format key "….%@".
    var titleKey: LocalizedStringKey { LocalizedStringKey("settings.learning.soundTheme." + rawValue) }

    /// The clips the theme plays for `sound`, as the asset catalog's data
    /// sets name them ("Mellstroy/right-1"); empty for a synthesized theme.
    /// kyukhin's recordings of Mellstroy, used with his permission (#340).
    func clips(_ sound: FeedbackSound) -> [String] {
        guard self == .mellstroy else { return [] }
        let names: [String] = switch clipSet(sound) {
        case .right: ["right-1", "right-2", "right-3"]
        case .wrong: ["wrong-1", "wrong-2", "wrong-4", "wrong-5", "wrong-6-long", "wrong-7"]
        case .lessonStarted: ["lesson-started-1", "lesson-started-2"]
        case .lessonComplete: ["lesson-completed-1", "lesson-completed-2"]
        case .goalReached: ["goal-reached-1"]
        case .pairRight, .pairWrong: []
        }
        return names.map { "Mellstroy/" + $0 }
    }

    /// The sound whose clips `sound` plays (#361): Mellstroy's `pairRight`
    /// gives `right` and `pairWrong` gives `wrong`; every other sound, and
    /// every other theme, gives itself. `TonePlayer` keeps the clip played
    /// last per set of clips, so a shared clip never plays twice in a row.
    /// Pure.
    func clipSet(_ sound: FeedbackSound) -> FeedbackSound {
        guard self == .mellstroy else { return sound }
        switch sound {
        case .pairRight: return .right
        case .pairWrong: return .wrong
        default: return sound
        }
    }

    /// How many variants of `sound` the theme picks from: its clips, or the
    /// one `ToneSynth` makes; 0 when it plays nothing there (`lessonStarted`
    /// in the synthesized themes).
    func variants(_ sound: FeedbackSound) -> Int {
        if self == .mellstroy { return clips(sound).count }
        return sound == .lessonStarted ? 0 : 1
    }

    /// A variant's audio: its clip, AAC in an .m4a, or `ToneSynth`'s WAV;
    /// nil when there is none. Read on `TonePlayer`'s queue.
    func data(_ sound: FeedbackSound, variant: Int) -> Data? {
        guard variants(sound) > variant, variant >= 0 else { return nil }
        guard self == .mellstroy else { return ToneSynth.wav(sound, theme: self) }
        return NSDataAsset(name: clips(sound)[variant])?.data
    }

    /// A variant's player; nil when its data is missing or unreadable.
    func player(_ sound: FeedbackSound, variant: Int) -> AVAudioPlayer? {
        guard let data = data(sound, variant: variant) else { return nil }
        let type = self == .mellstroy ? AVFileType.m4a : AVFileType.wav
        return try? AVAudioPlayer(data: data, fileTypeHint: type.rawValue)
    }

    /// The variant to play: one at random, never `last` while there is
    /// another (#340). `random(n)` gives a number in `0..<n`. Pure.
    static func pick(of count: Int, after last: Int?, random: (Int) -> Int) -> Int {
        guard count > 1 else { return 0 }
        guard let last, (0..<count).contains(last) else { return random(count) }
        let other = random(count - 1)
        return other < last ? other : other + 1
    }
}

/// Where the feedback sounds go: `TonePlayer` in the app, a recorder in
/// tests, which records what would have played.
@MainActor
protocol FeedbackSink: AnyObject {
    func play(_ sound: FeedbackSound, theme: SoundTheme)
    /// Plays `sound` and calls `whenDone` on the main actor once it has
    /// played to its end, at once when nothing plays; never when a new
    /// sound or `stop()` cuts it (#340).
    func play(_ sound: FeedbackSound, theme: SoundTheme, whenDone: @escaping @MainActor @Sendable () -> Void)
    /// Stops the sound still playing (#340).
    func stop()
}

extension FeedbackSink {
    /// A sink that waits for nothing: done at once.
    func play(_ sound: FeedbackSound, theme: SoundTheme, whenDone: @escaping @MainActor @Sendable () -> Void) {
        play(sound, theme: theme)
        whenDone()
    }
}

/// A sink that plays nothing (see `FeedbackPlayer.isMuted`).
@MainActor
final class SilentFeedbackSink: FeedbackSink {
    func play(_ sound: FeedbackSound, theme: SoundTheme) {}
    func stop() {}
}

/// Plays the feedback sounds and decides on the haptics, from the Sounds
/// and Haptics settings (0131, "Feedback"). E5's drill uses it too.
@MainActor
final class FeedbackPlayer {
    static let shared = FeedbackPlayer()

    private let settings: SettingsService
    private let sink: any FeedbackSink

    /// Tests never make a sound: the app under XCTest, or launched with
    /// `-muteSounds`, plays through a silent sink (the simulator routes
    /// the app's audio to the Mac's speakers).
    static var isMuted: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
            || CommandLine.arguments.contains("-muteSounds")
    }

    init(settings: SettingsService = .shared, sink: (any FeedbackSink)? = nil) {
        self.settings = settings
        self.sink = sink ?? (Self.isMuted ? SilentFeedbackSink() : TonePlayer())
    }

    /// A sound of the chosen theme, unless Sounds is off or the theme has
    /// none (`lessonStarted` outside Mellstroy, #340).
    func play(_ sound: FeedbackSound) {
        guard settings.learningSounds else { return }
        let theme = settings.learningSoundTheme
        guard theme.variants(sound) > 0 else { return }
        sink.play(sound, theme: theme)
    }

    /// `play(_:)`, then `whenDone` once the sound has played to its end; at
    /// once when none plays (Sounds off, a theme without it). Never when a
    /// new sound or `stop()` cuts it (#340: a question's word waits for
    /// Mellstroy's Lesson started).
    func play(_ sound: FeedbackSound, whenDone: @escaping @MainActor @Sendable () -> Void) {
        let theme = settings.learningSoundTheme
        guard settings.learningSounds, theme.variants(sound) > 0 else { return whenDone() }
        sink.play(sound, theme: theme, whenDone: whenDone)
    }

    /// The run closed: the sound still playing stops (#340).
    func stop() {
        sink.stop()
    }

    /// The sound of an answer. `accent` counts as right.
    func play(_ outcome: Outcome) {
        play(outcome.isRight ? FeedbackSound.right : FeedbackSound.wrong)
    }

    /// The end of a run: `goalReached` when it filled today's goal, else
    /// `lessonComplete` for a daily lesson, else nothing (0131, Sounds).
    func playRunEnd(answeredBefore: Int, answeredAfter: Int, goal: Int, isDailyLesson: Bool) {
        let sound = RunEndSound.of(answeredBefore: answeredBefore, answeredAfter: answeredAfter, goal: goal)
        if sound == .goalReached || isDailyLesson { play(sound) }
    }

    /// The haptic of an answer for `.sensoryFeedback`; nil when Haptics is off.
    func haptic(for outcome: Outcome) -> SensoryFeedback? {
        guard settings.learningHaptics else { return nil }
        return outcome.isRight ? .success : .error
    }

    /// 0408, #442: the haptic of "Almost" (a slip); nil when Haptics is off.
    /// No sound plays.
    func slipHaptic() -> SensoryFeedback? {
        settings.learningHaptics ? .warning : nil
    }
}

/// Plays the learning sounds: generated in code as WAV data (`ToneSynth`),
/// or, for Mellstroy, its recorded clips (#340), one variant at random,
/// never the same twice in a row. A new sound stops the one still playing,
/// and `stop()` stops it when a run closes. The audio session is
/// `.ambient`, set once it succeeds: the silent switch mutes them and the
/// user's music keeps playing. After a failure a sound plays nothing, its
/// `whenDone` comes at once (none when `stop()` cancelled the request), and
/// the next sound tries again (#361, #440). The players work on `queue`, never the main thread:
/// acquiring the audio output blocks until it runs, 15 s at a time when a
/// simulator's audio stalls, and the run must not freeze meanwhile.
@MainActor
final class TonePlayer: FeedbackSink {
    private let queue: DispatchQueue
    /// A theme's sound's variant's player, made on `queue`. Tests pass
    /// their own, which sees the thread it runs on.
    private let makePlayer: @Sendable (FeedbackSound, SoundTheme, Int) -> AVAudioPlayer?
    /// Each theme's players, by sound and variant. Used on `queue` only.
    nonisolated(unsafe) private var players: [SoundTheme: [FeedbackSound: [Int: AVAudioPlayer]]] = [:]
    /// The variant each theme's set of clips played last (`SoundTheme.clipSet`).
    /// Used on `queue` only.
    nonisolated(unsafe) private var lastVariant: [SoundTheme: [FeedbackSound: Int]] = [:]
    /// The player of the last sound, which may still play. Used on `queue` only.
    nonisolated(unsafe) private var current: AVAudioPlayer?
    /// `current`'s delegate while a caller waits for its end. Used on `queue` only.
    nonisolated(unsafe) private var ending: ClipEnd?
    /// Counts `stop()` calls: a play starts only while the count is the one
    /// of its call, so a stop also drops the plays queued before it (as
    /// `SpeechService` drops its words, #331). Read and written from any thread.
    private let stops = OSAllocatedUnfairLock(initialState: 0)
    /// Set once `setAmbient` succeeded. Used on `queue` only.
    nonisolated(unsafe) private var isSessionSet = false
    private let setAmbient: @Sendable () throws -> Void

    init(queue: DispatchQueue = DispatchQueue(label: "com.kyukhin.DictApp.TonePlayer", qos: .userInitiated),
         setAmbient: @escaping @Sendable () throws -> Void = { try AVAudioSession.sharedInstance().setCategory(.ambient) },
         makePlayer: @escaping @Sendable (FeedbackSound, SoundTheme, Int) -> AVAudioPlayer? = {
             $1.player($0, variant: $2)
         }) {
        self.queue = queue
        self.setAmbient = setAmbient
        self.makePlayer = makePlayer
    }

    func play(_ sound: FeedbackSound, theme: SoundTheme) {
        start(sound, theme: theme, whenDone: nil)
    }

    func play(_ sound: FeedbackSound, theme: SoundTheme, whenDone: @escaping @MainActor @Sendable () -> Void) {
        start(sound, theme: theme, whenDone: whenDone)
    }

    private func start(_ sound: FeedbackSound, theme: SoundTheme, whenDone: (@MainActor @Sendable () -> Void)?) {
        let asked = stops.withLock { $0 }
        queue.async { [self] in
            let count = theme.variants(sound)
            guard count > 0 else { return ClipEnd.call(whenDone) }
            if !isSessionSet {
                do {
                    try setAmbient()
                    isSessionSet = true
                } catch {
                    // A stop since the call: the request is cancelled and gets no completion.
                    guard stops.withLock({ $0 }) == asked else { return }
                    return ClipEnd.call(whenDone)
                }
            }
            let set = theme.clipSet(sound)
            let variant = SoundTheme.pick(of: count, after: lastVariant[theme]?[set]) { Int.random(in: 0..<$0) }
            if players[theme]?[sound]?[variant] == nil {
                players[theme, default: [:]][sound, default: [:]][variant] = makePlayer(sound, theme, variant)
                players[theme]?[sound]?[variant]?.prepareToPlay()
            }
            guard let player = players[theme]?[sound]?[variant] else { return ClipEnd.call(whenDone) }
            // A stop since the call: the run is closed, nothing starts.
            guard stops.withLock({ $0 }) == asked else { return }
            current?.delegate = nil
            current?.stop()
            ending = whenDone.map(ClipEnd.init)
            player.delegate = ending
            player.currentTime = 0
            current = player
            guard player.play() else {
                // Nothing plays: the caller goes on at once, and only once.
                player.delegate = nil
                ending = nil
                current = nil
                return ClipEnd.call(whenDone)
            }
            // The no-repeat history changes only once the clip plays.
            lastVariant[theme, default: [:]][set] = variant
        }
    }

    func stop() {
        stops.withLock { $0 += 1 }
        queue.async { [self] in
            current?.delegate = nil
            current?.stop()
            current = nil
            ending = nil
        }
    }

    /// A theme's sounds with a player, once `queue` has handled the plays
    /// asked so far (tests).
    nonisolated func loadedSounds(_ theme: SoundTheme = .classic) -> Set<FeedbackSound> {
        queue.sync { Set((players[theme] ?? [:]).filter { !$0.value.isEmpty }.keys) }
    }
}

/// A player's delegate that calls back on the main actor when its sound
/// has played to its end (#340). `AVAudioPlayer` does not call it after
/// `stop()`, and `TonePlayer` clears it before cutting a sound.
final class ClipEnd: NSObject, AVAudioPlayerDelegate {
    private let whenDone: @MainActor @Sendable () -> Void

    init(_ whenDone: @escaping @MainActor @Sendable () -> Void) {
        self.whenDone = whenDone
    }

    /// Calls `whenDone`, if any, on the main actor.
    static func call(_ whenDone: (@MainActor @Sendable () -> Void)?) {
        guard let whenDone else { return }
        Task { @MainActor in whenDone() }
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Self.call(whenDone)
    }

    func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        Self.call(whenDone)
    }
}

// MARK: - The sounds (#300)

/// Synthesizes the learning sounds (0131, Sounds): a port of the voices of
/// kyukhin's candidates scripts, with one recipe per sound and theme.
/// 44.1 kHz 16-bit mono, scaled to a 0.7 peak with a 10 ms fade-out; the
/// themes after Classic also keep their RMS at most 0.24, so a square wave
/// is no louder than a bell (#291). Pure.
enum ToneSynth {
    static let sampleRate = 44_100
    /// The voices of a note.
    enum Voice { case bell, marimba, soft, fm }
    /// The waves of `osc`: a zero-mean pulse with its duty cycle, or a saw.
    enum Wave { case pulse(duty: Double), saw }
    /// How a `sweep` moves from its first frequency to its last.
    enum Curve { case exponential, linear }

    /// The RMS cap of the themes after Classic.
    static let rmsCap = 0.24

    /// The WAV file of a theme's sound.
    nonisolated static func wav(_ sound: FeedbackSound, theme: SoundTheme = .classic) -> Data {
        theme == .classic ? wav(samples(sound)) : wav(samples(sound, theme: theme), rmsCap: rmsCap)
    }

    /// The recipes of a theme (kyukhin picked the six themes, 2026-11-15).
    /// `lessonStarted` is Mellstroy's only, so a synthesized theme's is
    /// empty, never played (`SoundTheme.variants`).
    nonisolated static func samples(_ sound: FeedbackSound, theme: SoundTheme) -> [Double] {
        switch theme {
        case .classic: samples(sound)
        case .cheerful: cheerful(sound)
        case .retro: retro(sound)
        case .grumpy: grumpy(sound)
        case .silly: silly(sound)
        case .meme: meme(sound)
        // Recorded clips (#340): nothing to synthesize.
        case .mellstroy: []
        }
    }

    /// Classic, the recipes of #300: variant 1 of each case (kyukhin, 2026-11-10).
    nonisolated static func samples(_ sound: FeedbackSound) -> [Double] {
        switch sound {
        case .right:
            return sequence(tone("E6", 0.09, .fm, 9), tone("A6", 0.25, .fm, 7))
        case .wrong:
            return sequence(tone("G4", 0.13, .soft, 6, bend: -0.03), tone("D4", 0.28, .soft, 5, bend: -0.08), gap: 0.03)
        case .lessonComplete:
            return mix(["C5", "E5", "G5", "C6"].map { tone($0, 0.5, .bell, 5) }, offsets: [0, 0.08, 0.16, 0.24])
        case .goalReached:
            return mix([tone("E6", 0.7, .bell, 3), tone("G#6", 0.7, .bell, 3), tone("B6", 0.8, .bell, 2.5)],
                       offsets: [0, 0.07, 0.14])
        case .pairRight:
            return tone("A6", 0.15, .fm, 14)
        case .pairWrong:
            return tone("D4", 0.15, .soft, 14, bend: -0.1)
        case .lessonStarted:
            return []
        }
    }

    /// Marimba and bells.
    nonisolated static func cheerful(_ sound: FeedbackSound) -> [Double] {
        switch sound {
        case .right:
            mix(["C6", "E6", "G6"].map { tone($0, 0.22, .marimba, 9) }, offsets: [0, 0.06, 0.12])
        case .wrong:
            sequence(tone("E5", 0.12, .marimba, 8), tone("C5", 0.25, .marimba, 6), gap: 0.02)
        case .pairRight:
            tone("G6", 0.12, .marimba, 16)
        case .pairWrong:
            tone("C5", 0.14, .marimba, 14)
        case .lessonComplete:
            mix(["C5", "E5", "G5", "C6", "E6"].map { tone($0, 0.3, .marimba, 8) } + [tone("G6", 0.7, .bell, 4)],
                offsets: [0, 0.07, 0.14, 0.21, 0.28, 0.35])
        case .goalReached:
            mix(["G5", "C6", "E6", "G6"].map { tone($0, 0.9, .bell, 3) } + [tone("C7", 1, .bell, 2.5)],
                offsets: [0, 0.08, 0.16, 0.24, 0.4])
        case .lessonStarted:
            []
        }
    }

    /// Pulse waves, as an 8-bit game console played them.
    nonisolated static func retro(_ sound: FeedbackSound) -> [Double] {
        switch sound {
        case .right:
            sequence(osc("C6", 0.07, .pulse(duty: 0.25), 2), osc("G6", 0.22, .pulse(duty: 0.25), 6))
        case .wrong:
            osc("A3", 0.38, .pulse(duty: 0.5), 3, bend: -0.5)
        case .pairRight:
            osc("E6", 0.07, .pulse(duty: 0.25), 10)
        case .pairWrong:
            osc("C4", 0.09, .pulse(duty: 0.5), 10, bend: -0.2)
        case .lessonComplete:
            sequence(["C5", "E5", "G5", "C6", "E6", "G6"].map { osc($0, 0.05, .pulse(duty: 0.25), 2) }
                     + [osc("C7", 0.35, .pulse(duty: 0.25), 4)])
        case .goalReached:
            sequence(["G5", "G5", "G5"].map { osc($0, 0.09, .pulse(duty: 0.5), 3) }
                     + [osc("C6", 0.5, .pulse(duty: 0.5), 2.5, vibrato: 0.01)], gap: 0.03)
        case .lessonStarted:
            []
        }
    }

    /// Low, muffled saws.
    nonisolated static func grumpy(_ sound: FeedbackSound) -> [Double] {
        switch sound {
        case .right:
            sequence(osc("C3", 0.09, .saw, 6, lowpass: 0.1), osc("F3", 0.18, .saw, 6, lowpass: 0.1), gap: 0.04)
        case .wrong:
            mix([osc("A2", 0.45, .saw, 1.5, lowpass: 0.35), osc("A#2", 0.45, .saw, 1.5, lowpass: 0.35)])
        case .pairRight:
            osc("G2", 0.1, .saw, 12, lowpass: 0.12)
        case .pairWrong:
            mix([osc("A2", 0.14, .saw, 6, lowpass: 0.35), osc("A#2", 0.14, .saw, 6, lowpass: 0.35)])
        case .lessonComplete:
            sequence(["E3", "D3", "E3"].map { osc($0, 0.13, .saw, 5, lowpass: 0.12) }
                     + [osc("A3", 0.35, .saw, 4, lowpass: 0.12)], gap: 0.03)
        case .goalReached:
            mix(["C3", "G3", "C4"].map { osc($0, 1, .saw, 1.5, attack: 0.15, lowpass: 0.1) })
        case .lessonStarted:
            []
        }
    }

    /// Slides and bloops (kyukhin: no fart, for the age rating).
    nonisolated static func silly(_ sound: FeedbackSound) -> [Double] {
        switch sound {
        case .right:
            sweep(260, 620, 0.35, decay: 5, vibrato: 0.12, vibratoHz: 14)
        case .wrong:
            sequence(sweep(300, 820, 0.1, decay: 18), sweep(210, 600, 0.15, decay: 14), gap: 0.04)
        case .pairRight:
            sweep(1_200, 1_900, 0.08, decay: 10)
        case .pairWrong:
            sweep(250, 680, 0.1, decay: 20)
        case .lessonComplete:
            sequence(sweep(450, 1_600, 0.6, decay: 0.5, vibrato: 0.02, vibratoHz: 6, curve: .linear), pop(0.04))
        case .goalReached:
            sequence(["C5", "E5", "G5"].map { osc($0, 0.16, .saw, 2, vibrato: 0.02, lowpass: 0.25) }
                     + [osc("C6", 0.5, .saw, 1.5, vibrato: 0.03, lowpass: 0.25)], gap: 0.02)
        case .lessonStarted:
            []
        }
    }

    /// A sad trombone, a drum roll, a horn.
    nonisolated static func meme(_ sound: FeedbackSound) -> [Double] {
        switch sound {
        case .right:
            sequence(osc("C5", 0.12, .saw, 3, attack: 0.01, lowpass: 0.15),
                     osc("G5", 0.4, .saw, 2, attack: 0.01, lowpass: 0.15), gap: 0.04)
        case .wrong:
            sequence(trombone("G4", 0.22), trombone("F#4", 0.22), trombone("F4", 0.22), trombone("E4", 0.65, last: true),
                     gap: 0.04)
        case .pairRight:
            sweep(1_800, 300, 0.15, decay: 6)
        case .pairWrong:
            drum(400, 150, 0.15, seed: 5)
        case .lessonComplete:
            mix([sequence(drum(), drum(200, 70, 0.2, seed: 9)), cymbal()], offsets: [0, 0.42])
        case .goalReached:
            sequence(horn(0.18), horn(0.18), horn(0.6), gap: 0.07)
        case .lessonStarted:
            []
        }
    }

    /// The frequency of a note name like "G#6" or "Bb3".
    nonisolated static func frequency(_ name: String) -> Double {
        let letters: [Character: Int] = ["C": -9, "D": -7, "E": -5, "F": -4, "G": -2, "A": 0, "B": 2]
        let chars = Array(name)
        var semitones = letters[chars[0]] ?? 0
        if chars.contains("#") { semitones += 1 } else if chars.count > 1, chars[1] == "b" { semitones -= 1 }
        let octave = Int(String(chars[chars.count - 1])) ?? 4
        return 440 * pow(2, Double(semitones + 12 * (octave - 4)) / 12)
    }

    /// One voice: `decay` is the envelope's rate, `bend` the relative pitch
    /// change over the note.
    nonisolated static func tone(_ name: String, _ seconds: Double, _ voice: Voice, _ decay: Double,
                                 bend: Double = 0, vibrato: Double = 0) -> [Double] {
        let freq = frequency(name)
        let rate = Double(sampleRate)
        var phase = 0.0
        return (0..<Int(rate * seconds)).map { i in
            let t = Double(i) / rate
            let f = freq * (1 + bend * t / seconds) * (1 + vibrato * sin(2 * .pi * 7 * t))
            phase += 2 * .pi * f / rate
            let attack = min(1, t / 0.004)
            let s: Double
            switch voice {
            case .bell:
                s = sin(phase) * exp(-decay * t) + 0.5 * sin(2.76 * phase) * exp(-decay * 1.6 * t)
                    + 0.25 * sin(5.4 * phase) * exp(-decay * 2.5 * t)
            case .marimba:
                s = sin(phase) * exp(-decay * t) + 0.35 * sin(4 * phase) * exp(-decay * 3 * t)
            case .fm:
                s = sin(phase + sin(1.5 * phase) * 2.2 * exp(-8 * t)) * exp(-decay * t)
            case .soft:
                s = (sin(phase) + 0.3 * sin(2 * phase)) * exp(-decay * t)
            }
            return attack * s
        }
    }

    /// A short falling click.
    nonisolated static func pop(_ seconds: Double = 0.03) -> [Double] {
        let n = Int(Double(sampleRate) * seconds)
        return (0..<n).map { i in
            sin(2 * .pi * (900 - 600 * Double(i) / Double(n)) * Double(i) / Double(sampleRate)) * (1 - Double(i) / Double(n))
        }
    }

    // MARK: Voices of the themes (#291)

    /// The envelope of `osc` and `sweep` at sample `i` of `n`: a linear
    /// attack, an exponential decay, and a linear release over the last 20 ms.
    nonisolated static func envelope(_ i: Int, _ n: Int, attack: Double, decay: Double) -> Double {
        let rate = Double(sampleRate)
        let t = Double(i) / rate
        let left = Double(n - i) / rate
        return min(1, t / attack) * exp(-decay * t) * min(1, left / 0.02)
    }

    /// A note of a pulse or saw wave: `decay` is the envelope's rate,
    /// `bend` the relative pitch change over the note, `lowpass` the
    /// coefficient of a one-pole low-pass filter over the result.
    nonisolated static func osc(_ freq: Double, _ seconds: Double, _ wave: Wave, _ decay: Double = 4,
                                bend: Double = 0, vibrato: Double = 0, vibratoHz: Double = 6,
                                attack: Double = 0.004, lowpass a: Double? = nil) -> [Double] {
        let rate = Double(sampleRate)
        let n = Int(rate * seconds)
        var phase = 0.0
        let out = (0..<n).map { i in
            let t = Double(i) / rate
            let f = freq * (1 + bend * t / seconds) * (1 + vibrato * sin(2 * .pi * vibratoHz * t))
            phase = (phase + f / rate).truncatingRemainder(dividingBy: 1)
            let s: Double
            switch wave {
            case .pulse(let duty): s = 2 * (phase < duty ? 1 - duty : -duty)
            case .saw: s = 2 * phase - 1
            }
            return s * envelope(i, n, attack: attack, decay: decay)
        }
        return a.map { lowpass(out, $0) } ?? out
    }

    /// `osc` of a note name like "A#2".
    nonisolated static func osc(_ name: String, _ seconds: Double, _ wave: Wave, _ decay: Double = 4,
                                bend: Double = 0, vibrato: Double = 0, vibratoHz: Double = 6,
                                attack: Double = 0.004, lowpass a: Double? = nil) -> [Double] {
        osc(frequency(name), seconds, wave, decay, bend: bend, vibrato: vibrato, vibratoHz: vibratoHz,
            attack: attack, lowpass: a)
    }

    /// A sine sliding from `f0` to `f1` Hz.
    nonisolated static func sweep(_ f0: Double, _ f1: Double, _ seconds: Double, decay: Double = 4,
                                  vibrato: Double = 0, vibratoHz: Double = 12,
                                  curve: Curve = .exponential) -> [Double] {
        let rate = Double(sampleRate)
        let n = Int(rate * seconds)
        var phase = 0.0
        return (0..<n).map { i in
            let x = Double(i) / Double(n)
            var f = curve == .exponential ? f0 * pow(f1 / f0, x) : f0 + (f1 - f0) * x
            f *= 1 + vibrato * sin(2 * .pi * vibratoHz * Double(i) / rate)
            phase = (phase + f / rate).truncatingRemainder(dividingBy: 1)
            return sin(2 * .pi * phase) * envelope(i, n, attack: 0.004, decay: decay)
        }
    }

    /// A one-pole low-pass filter with coefficient `a`.
    nonisolated static func lowpass(_ xs: [Double], _ a: Double) -> [Double] {
        var y = 0.0
        return xs.map { x in
            y += a * (x - y)
            return y
        }
    }

    /// Seeded white noise in -1...1, xorshift32, so every call gives the
    /// same samples.
    struct Noise {
        private var state: UInt32

        init(seed: UInt32 = 0x2545_F491) {
            state = seed
        }

        mutating func next() -> Double {
            state ^= state << 13
            state ^= state >> 17
            state ^= state << 5
            return Double(state) / Double(0x7FFF_FFFF) - 1
        }
    }

    /// A drum: a falling sine with a click of noise.
    nonisolated static func drum(_ f0: Double = 180, _ f1: Double = 55, _ seconds: Double = 0.25,
                                 seed: UInt32 = 3) -> [Double] {
        var noise = Noise(seed: seed)
        let rate = Double(sampleRate)
        return sweep(f0, f1, seconds, decay: 14).enumerated().map { i, body in
            body + noise.next() * exp(-120 * Double(i) / rate) * 0.6
        }
    }

    /// A cymbal: noise without its low frequencies.
    nonisolated static func cymbal(_ seconds: Double = 0.6, decay: Double = 5, seed: UInt32 = 11) -> [Double] {
        var noise = Noise(seed: seed)
        let raw = (0..<Int(Double(sampleRate) * seconds)).map { _ in noise.next() }
        let low = lowpass(raw, 0.25)
        return raw.indices.map { i in (raw[i] - low[i]) * envelope(i, raw.count, attack: 0.002, decay: decay) }
    }

    /// A horn: three muffled saws, a little out of tune.
    nonisolated static func horn(_ seconds: Double) -> [Double] {
        mix([349, 370, 698].map { osc(Double($0), seconds, .saw, 0.5, attack: 0.01, lowpass: 0.3) })
    }

    /// A trombone's note; the last one wobbles and sags.
    nonisolated static func trombone(_ name: String, _ seconds: Double, last: Bool = false) -> [Double] {
        osc(name, seconds, .saw, last ? 1.5 : 1, bend: last ? -0.03 : 0, vibrato: last ? 0.03 : 0, vibratoHz: 5,
            attack: 0.04, lowpass: 0.08)
    }

    // MARK: Assembly

    /// The parts one after another, each followed by `gap` seconds of silence.
    nonisolated static func sequence(_ parts: [Double]..., gap: Double = 0) -> [Double] {
        sequence(parts, gap: gap)
    }

    nonisolated static func sequence(_ parts: [[Double]], gap: Double = 0) -> [Double] {
        parts.flatMap { $0 + [Double](repeating: 0, count: Int(Double(sampleRate) * gap)) }
    }

    /// The voices added together, each starting at its offset in seconds
    /// (all at 0 without offsets).
    nonisolated static func mix(_ voices: [[Double]], offsets: [Double]? = nil) -> [Double] {
        let starts = (offsets ?? voices.map { _ in 0 }).map { Int($0 * Double(sampleRate)) }
        var out = [Double](repeating: 0, count: zip(voices, starts).map { $0.count + $1 }.max() ?? 0)
        for (voice, start) in zip(voices, starts) {
            for (i, s) in voice.enumerated() { out[start + i] += s }
        }
        return out
    }

    /// The sum of `xs`, compensated (Neumaier), as the candidates script's
    /// Python sums them.
    nonisolated static func sum(_ xs: [Double]) -> Double {
        var total = 0.0, compensation = 0.0
        for x in xs {
            let t = total + x
            compensation += abs(total) >= abs(x) ? (total - t) + x : (x - t) + total
            total = t
        }
        return total + compensation
    }

    /// 16-bit mono PCM: scaled to a 0.7 peak, or less to keep the RMS at
    /// most `rmsCap`, the last 10 ms faded out.
    nonisolated static func wav(_ samples: [Double], rmsCap: Double? = nil) -> Data {
        let rate = sampleRate
        let peak = samples.map(abs).max() ?? 1
        var gain = 0.7 / (peak == 0 ? 1 : peak)
        if let rmsCap, !samples.isEmpty {
            let rms = pow(sum(samples.map { $0 * $0 }) / Double(samples.count), 0.5)
            gain = min(gain, rmsCap / (rms == 0 ? 1 : rms))
        }
        let fade = rate / 100
        var pcm: [Int16] = []
        pcm.reserveCapacity(samples.count)
        for (i, sample) in samples.enumerated() {
            var s = sample
            if i > samples.count - fade { s *= Double(samples.count - i) / Double(fade) }
            pcm.append(Int16(max(-1, min(1, s * gain)) * 32767))
        }
        var data = Data()
        func append<T: FixedWidthInteger>(_ value: T) {
            withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) }
        }
        let bytes = pcm.count * 2
        data.append(contentsOf: Array("RIFF".utf8)); append(UInt32(36 + bytes))
        data.append(contentsOf: Array("WAVEfmt ".utf8)); append(UInt32(16))
        append(UInt16(1)); append(UInt16(1)); append(UInt32(rate)); append(UInt32(rate * 2))
        append(UInt16(2)); append(UInt16(16))
        data.append(contentsOf: Array("data".utf8)); append(UInt32(bytes))
        pcm.forEach { append($0) }
        return data
    }
}

// MARK: - Launch options (#159)

/// The runs' DEBUG launch arguments (0131, Test seams); release builds
/// ignore them.
enum LearningLaunchOptions {
    /// `-learningSeed <n>`: fixes the option order and the distractors.
    static var seed: UInt64? {
        #if DEBUG
        let arguments = CommandLine.arguments
        guard let index = arguments.firstIndex(of: "-learningSeed"), arguments.indices.contains(index + 1) else { return nil }
        return UInt64(arguments[index + 1])
        #else
        return nil
        #endif
    }

    /// `-learningAnswerHints`: the right option gets the accessibility value
    /// `answer`, so a UI test can answer right or wrong on purpose.
    static var answerHints: Bool {
        #if DEBUG
        return CommandLine.arguments.contains("-learningAnswerHints")
        #else
        return false
        #endif
    }

    /// `-drillLength <n>` (0132, #168): the conjugation drill's length, so
    /// most UI tests answer a few questions; nil: `ConjugationPlanner.length`.
    static var drillLength: Int? {
        #if DEBUG
        let arguments = CommandLine.arguments
        guard let index = arguments.firstIndex(of: "-drillLength"), arguments.indices.contains(index + 1),
              let length = Int(arguments[index + 1]), length > 0 else { return nil }
        return length
        #else
        return nil
        #endif
    }
}

extension LearningLaunchOptions {
    /// `-drillGaps` (0408, #413): the drill asks a gap question for every
    /// item whose cell gives one, on any rung.
    static var drillGaps: Bool {
        #if DEBUG
        return CommandLine.arguments.contains("-drillGaps")
        #else
        return false
        #endif
    }

    /// `-drillPlan "<cell key>;<cell key>…"` (0132, #364): the drill asks
    /// exactly these cells, in this order, instead of the planner's plan.
    static var drillPlan: [String]? {
        #if DEBUG
        let arguments = CommandLine.arguments
        guard let index = arguments.firstIndex(of: "-drillPlan"), arguments.indices.contains(index + 1) else { return nil }
        return arguments[index + 1].split(separator: ";").map(String.init)
        #else
        return nil
        #endif
    }
}

// MARK: - Reminder (#162)

/// What the reminder needs of `UNUserNotificationCenter`, which implements
/// it in the app; tests use a fake.
protocol NotificationScheduling: AnyObject {
    func requestAuthorization(options: UNAuthorizationOptions) async throws -> Bool
    func authorizationStatus() async -> UNAuthorizationStatus
    func pendingNotificationRequests() async -> [UNNotificationRequest]
    func removePendingNotificationRequests(withIdentifiers identifiers: [String])
    func add(_ request: UNNotificationRequest) async throws
}

extension UNUserNotificationCenter: NotificationScheduling {
    func authorizationStatus() async -> UNAuthorizationStatus {
        await notificationSettings().authorizationStatus
    }
}

/// The opt-in daily reminder (0131, "Reminder"): "Time for today's words.
/// Your goal: 20 exercises.", at the set time, only on a day whose goal is
/// not met yet. One request per learning day, for today and the next 6
/// days, so reminders stop after a week without opening the app. Turning
/// it on is the only place the app asks for the notification permission.
@MainActor
final class LearningReminder {
    /// The app's reminder, in the in-app language, rescheduled when it
    /// changes.
    static let shared: LearningReminder = {
        let reminder = LearningReminder()
        reminder.observeLanguage(of: .shared)
        return reminder
    }()

    /// A request's identifier is this prefix and its learning day.
    nonisolated static let identifierPrefix = "learning.reminder."
    /// Today and the next 6 days.
    static let days = 7
    /// The time a reminder is turned on at: 19:00.
    static let defaultTime = 19 * 60

    private let center: any NotificationScheduling
    private let settings: SettingsService
    private let db: DatabaseService
    private let clock: LearningClock
    /// The in-app language, which the reminder's text is in.
    private let locale: @MainActor () -> Locale
    private var languageChanges: AnyCancellable?

    init(center: (any NotificationScheduling)? = nil, settings: SettingsService = .shared,
         db: DatabaseService = .shared, clock: LearningClock = LearningClock(),
         locale: @escaping @MainActor () -> Locale = { LocalizationManager.shared.currentLocale }) {
        self.center = center ?? UNUserNotificationCenter.current()
        self.settings = settings
        self.db = db
        self.clock = clock
        self.locale = locale
    }

    /// A change of `localization`'s language reschedules the reminders,
    /// whose text is in it (#267), once the change is complete.
    func observeLanguage(of localization: LocalizationManager) {
        languageChanges = localization.$currentLanguage.map(\.code).removeDuplicates().dropFirst()
            .sink { [weak self] _ in
                Task { @MainActor in await self?.reschedule() }
            }
    }

    /// Turns the reminder on at `minutes` after midnight, asking iOS for
    /// permission first. Denied: the reminder stays off and this returns
    /// false.
    @discardableResult
    func turnOn(at minutes: Int) async -> Bool {
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        settings.learningReminder = granted ? minutes : nil
        await reschedule()
        return granted
    }

    func turnOff() async {
        settings.learningReminder = nil
        await reschedule()
    }

    /// A new time, while the reminder is on.
    func setTime(_ minutes: Int) async {
        settings.learningReminder = minutes
        await reschedule()
    }

    /// iOS refuses LibreDict's notifications: Settings offers "Open Settings".
    var isDenied: Bool {
        get async { await center.authorizationStatus() == .denied }
    }

    /// Reschedules for the learning day of now, with today's goal met or
    /// not. Runs on every return to the foreground and on a reminder or
    /// goal change.
    func reschedule() async {
        let today = clock.today
        var goalMet = false
        if settings.learningReminder != nil {
            goalMet = ((try? await db.answeredCount(on: today)) ?? 0) >= settings.learningDailyGoal
        }
        await reschedule(today: today, goalMetToday: goalMet)
    }

    /// Removes every pending reminder; then, when the reminder is on and
    /// authorised, adds one per day for `today` and the next 6 days, at the
    /// set time. Today is skipped when its goal is met or its time passed.
    func reschedule(today: LearnDay, goalMetToday: Bool) async {
        await removeAll()
        guard let minutes = settings.learningReminder,
              Self.isAuthorized(await center.authorizationStatus()) else { return }
        let now = clock.now()
        let body = Self.body(goal: settings.learningDailyGoal, locale: locale())
        for offset in 0..<Self.days {
            let day = today.adding(days: offset)
            if offset == 0 && goalMetToday { continue }
            let components = Self.fireComponents(of: day, minutes: minutes)
            guard let date = clock.calendar.date(from: components), date > now else { continue }
            let content = UNMutableNotificationContent()
            content.body = body
            content.sound = .default
            let request = UNNotificationRequest(identifier: Self.identifierPrefix + day.rawValue, content: content,
                                                trigger: UNCalendarNotificationTrigger(dateMatching: components,
                                                                                       repeats: false))
            try? await center.add(request)
        }
    }

    /// After an answer is written: the answer that reaches today's goal
    /// cancels today's reminder.
    func answerRecorded(today: LearnDay) async {
        guard settings.learningReminder != nil,
              let count = try? await db.answeredCount(on: today), count == settings.learningDailyGoal else { return }
        await reschedule(today: today, goalMetToday: true)
    }

    /// Every pending reminder removed (`-resetData`, and before rescheduling).
    func removeAll() async {
        let pending = await center.pendingNotificationRequests().map(\.identifier)
            .filter { $0.hasPrefix(Self.identifierPrefix) }
        if !pending.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: pending)
        }
    }

    /// When learning `day`'s reminder fires: `minutes` after its midnight,
    /// or after the next midnight for a time before 4 AM, which belongs to
    /// the learning day before. Floating: no time zone, so it follows the
    /// device's.
    nonisolated static func fireComponents(of day: LearnDay, minutes: Int) -> DateComponents {
        let date = minutes < LearningClock.dayStartHour * 60 ? day.adding(days: 1) : day
        let parts = date.rawValue.split(separator: "-").compactMap { Int($0) }
        return DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: minutes / 60, minute: minutes % 60)
    }

    /// "Time for today's words. Your goal: 20 exercises." in `locale`'s language.
    nonisolated static func body(goal: Int, locale: Locale) -> String {
        String(localized: "reminder.body \(goal)", bundle: SettingsViewModel.localizedBundle(for: locale), locale: locale)
    }

    private static func isAuthorized(_ status: UNAuthorizationStatus) -> Bool {
        switch status {
        case .authorized, .provisional, .ephemeral: return true
        case .denied, .notDetermined: return false
        @unknown default: return false
        }
    }
}

// MARK: - Tabs (#162)

/// A reminder's tap asks for the Learn tab. Each window keeps its own
/// selection (`ContentView`), so iPad windows do not switch tabs together;
/// the request waits until a window takes it, so a tap that launches the
/// app opens Learn once the tabs show.
@MainActor
final class AppRouter: ObservableObject {
    static let shared = AppRouter()

    enum Tab: Hashable {
        case search, learn, history, settings
    }

    /// The tab a tapped notification opens, until the windows have taken it.
    @Published private(set) var request: Tab?

    /// A tapped notification: a reminder opens the Learn tab, on its
    /// remembered language.
    func open(notification identifier: String) {
        if identifier.hasPrefix(LearningReminder.identifierPrefix) {
            request = .learn
        }
    }

    /// A window took `request`. It goes after this turn of the main actor,
    /// so every window open now takes it too.
    func taken() {
        Task { @MainActor in self.request = nil }
    }
}

/// `UNUserNotificationCenter`'s delegate, set at launch so a tap that
/// launches the app is not lost.
final class NotificationTapHandler: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationTapHandler()

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let identifier = response.notification.request.identifier
        Task { @MainActor in
            AppRouter.shared.open(notification: identifier)
            completionHandler()
        }
    }
}
