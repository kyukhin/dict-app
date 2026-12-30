# LibreDict overview

> Status: Approved by kyukhin on 2026-10-27 · Epic: — · Tickets: — · Updated: 2026-12-28

This spec describes the app as shipped in 1.4.0 (tag `v1.4.0`, master `f0f806e`), plus the v2.0.0 changes merged since (see History). Read it before any design, development, testing or review task, then read the spec of your epic. It describes the code as it is now. The last sections list what v2.0.0 will change. Paths are relative to the repo root. Links work from this folder.

## Why

North Star (kyukhin, 2026-12-22): "Ad-free, open-source foreign-language learning app with extensive offline capabilities."

LibreDict is a free offline dictionary for iPhone and iPad. It has no account, no ads and no analytics. The app makes no network calls of its own: only the user-initiated mail, App Store and license links leave the device. #237 ([0237](0237-downloads.md), Approved) adds one kind: a language download the user starts, from GitHub Releases. The code is MIT ([LICENSE](../../LICENSE)), and each dictionary keeps its own license.

The goal (kyukhin, 2026-12-01) is a general platform: one dictionary and one learning engine to which more languages to learn are added over time. Greek is the first, since 2.0.0. Design features and data formats so that the next language fits without rework. Keep public texts (website, App Store page, posts) language-neutral; a page or post for one language is an addition for that audience, not a replacement.

| | |
|---|---|
| Platforms | iPhone and iPad (`TARGETED_DEVICE_FAMILY = 1,2`), iOS/iPadOS 17.0+ on every target. iPadOS 26 has its own layout rules (see below) |
| Stack | SwiftUI, Swift 5 language mode, [GRDB](https://github.com/groue/GRDB.swift) 6.24+ (the only dependency, an SPM package in the Xcode project), SQLite FTS5, XCTest and XCUITest |
| Interface languages | en (source), ru, es, ar (right to left), el |
| Dictionaries | 9 bundled sources in 5 language pairs, 416,946 entries in total. Users can import more. #237 keeps only WordNet in the bundle; the other 8 become downloadable language packs |
| Identity | The display name "LibreDict" comes from the build setting `INFOPLIST_KEY_CFBundleDisplayName`. The partial [Info.plist](../../DictApp/DictApp/Info.plist) holds only `GIT_DESCRIBE`. Bundle id `com.kyukhin.DictApp`, version 1.4.0 (build 4). The project, target and scheme are still named `DictApp` |
| Store | App Store id 6763217128. Listings are in [metadata/](../../metadata), screenshots in [Screenshots/](../../Screenshots), the release log in [CHANGELOG.md](../../CHANGELOG.md) |

## Behaviour

### Screens

[ContentView](../../DictApp/DictApp/Views/ContentView.swift) is a `TabView` with four tabs: Search, History, Bookmarks and Settings. Each tab has its own `NavigationStack`.

| Screen | What the user sees | View · logic |
|---|---|---|
| Search | A search-as-you-type field (150 ms debounce) and up to 50 results. Each result shows the headword, a source badge (`Es–En · WN`), the phonetic, the part of speech, a 2-line snippet and a colour stripe per source. With an empty field it shows the 10 most recent History words. The field always shows under the title, also after a visit to another tab (#437). There is a "no results" view. At the top of the list, under the field, a row of dictionary chips ("All", then one per Dictionary Order pair) switches pairs on and off: the same setting as Dictionary Order. The row scrolls away with the search field and comes back at the top, in every state (#307). With a query and every pair off, "Choose a dictionary" replaces the results (#145, [0146](0146-quick-switch.md)). A Greek query that is an inflected form also lists its dictionary words right after the exact matches, each captioned "aorist 1sg of γράφω" (#142, [0136](0136-word-forms.md)); an English one does the same through WordNet morphy, "form of go" (#143) | [SearchView](../../DictApp/DictApp/Views/SearchView.swift) · `SearchViewModel` |
| Reading Mode | A light bulb toggle on Search, Definition and the grammar topic that keeps the screen awake through `UIApplication.shared.isIdleTimerDisabled`. Off: an outline bulb in the toolbar's colour. On: a filled bulb with rays, amber in light and system yellow in dark, with a short bounce. Each turn-on shows "The screen stays on" at the top of the screen for about 2 s, a new turn-on restarts it and turning off hides it; it takes no taps, and VoiceOver announces it (#315). It lasts for the session only and is not persisted. It turns off when the app goes to `.background`, but not on `.inactive` (#5, #127) | `ReadingModeToolbarButton` and `readingModeHint()` in DefinitionView.swift · `ReadingModeService` (`showsHint`) in ReviewRequestService.swift |
| Definition | The headword, phonetic, part of speech and the definition as Markdown (inline syntax only, selectable). A speaker button next to the headword reads the search target aloud (TTS): the headword, or, for an entry opened from a Search row that matched its headword, the first sense line of its translation (#325). It is hidden when the device has no voice for the language it reads (#202). A Greek headword shows its conjugation or declension table below, verbs with an "All forms" button (#144, [0136](0136-word-forms.md)). Toolbar: Reading Mode, bookmark (adds the entry to My words or removes it, #138). Opening the screen records History and counts towards the review prompt | [DefinitionView](../../DictApp/DictApp/Views/DefinitionView.swift) · `DefinitionViewModel` |
| History | Up to 100 words, newest first, each with its source stripe and a local-time caption ("Today, 8:41 PM", #114). A Clear button removes all of them | [HistoryView](../../DictApp/DictApp/Views/HistoryView.swift) · `HistoryViewModel`, `HistoryTimestamp` |
| Bookmarks | My words (the former bookmarks, until #158 replaces the tab), newest first, with a one-line snippet. Swipe to delete. No stripe | [LearnView](../../DictApp/DictApp/Views/LearnView.swift) (renamed from `BookmarksView`, #158) · `LearnViewModel` |
| Settings | Sections in this order: Language, Result sorting, Dictionaries, Learning Mode ("Coming Soon" stub), Support, About (name, tagline, description), Version with the Credits row right under it (#180) and a license note | [SettingsView](../../DictApp/DictApp/Views/SettingsView.swift) · `SettingsViewModel` |
| Language | A pushed list of the 5 languages with the localised name, the native name and a checkmark. Picking a language rebuilds the whole UI at once | `UILanguagePickerView` in SettingsView.swift · `LocalizationManager` |
| Result sorting | A picker with two modes: Relevance (the default) and Preferred dictionary first (#6) | SettingsView · `SettingsService` |
| Dictionary Order | One row per language pair, e.g. "Spanish – English". Each row has a drag grip, the summed entry count, an (i) button and one toggle. Disabled pairs stay in the list, greyed out and still draggable. The list reloads every time the screen appears (#92, #105). It is the list the Search chips show (`DictionarySelection`, #145) | [DictionaryOrderView](../../DictApp/DictApp/Views/DictionaryOrderView.swift) · `SettingsViewModel` |
| Dictionary info (i) | One section per source of the pair: provider, direction, source ID, version, entry count and the full license (#91) | [DictionaryDetailView](../../DictApp/DictApp/Views/DictionaryDetailView.swift), a pure renderer |
| Manage Dictionaries | Imports a `.json`, `.sqlite` or `.db` file through the system file picker, then shows a message with the entry count. Also shows a reference of the supported formats | [ManageDictionariesView](../../DictApp/DictApp/Views/ManageDictionariesView.swift) · `ManageDictionariesViewModel` |
| Support | Report a bug: the mail sheet, then a `mailto:` link, then a "copy address" alert as the last fallback. Write a review: an App Store deep link (#81) | `SupportViewModel`, `SupportService`, `MailComposeView` |
| Credits | Opened from the row under the version (#180). App; Data Sources: one line per data source the app ships, in the bundle or a pack, installed or not, each with its license and attribution (WordNet, OpenRussian, FreeDict, the Spanish, Arabic and Greek WordNets, Wiktionary via kaikki.org, kyukhin's Greek lists, CEFR-J, Octanove, FrequencyWords, Tatoeba, the drill's generated examples, the drill's sentences from Greek texts via BabyLM-ell (#385: openbook.gr, CLARIN:EL, Global Storybooks, Vikidia, each document's licence), the Greek grammar notes), and, last, "Mellstroy sound theme: the voice of Mellstroy, used with permission" (#340: the clips, under no license); Software: GRDB.swift, whose row opens its LICENSE verbatim (MIT asks to ship the notice); Licenses: each license the lines and GRDB name, untranslated, with a link to its text | [CreditsView](../../DictApp/DictApp/Views/CreditsView.swift) · `Credits` in Models.swift |
| Version | `AppVersion.current.displayString`, i.e. the `git describe` of the build (see Release) | SettingsView · [AppVersion](../../DictApp/DictApp/Models/AppVersion.swift) |

`AboutView.swift` is an empty leftover: About is a section of Settings.

### Rules worth knowing

- Search matches both headwords and definition text, because FTS indexes both columns. An English query therefore also finds reverse translations.
- `nil` enabled sources means all dictionaries are on (a fresh install). An explicitly empty set returns no results.
- History stores the word text and the source of the entry viewed last. A History row (or a Recent word on Search) reopens the entry of that stored source, also when the source is disabled. A missing entry (a row from before 1.3.0 with no source, a dropped headword, a removed import) shows "not found"; there is no lookup in other sources (#138).
- The bookmark star and the Bookmarks tab read and write My words, keyed by `EntryKey` `(source, word)`, never by a row id (#138). A key that no longer resolves stays stored and the tab skips it.
- TTS (`AVSpeechSynthesizer`) reads each headword in its source's headword language (#202). `SpeechService.language(forSource:)` takes the first language of `DictionaryGrouping.parse` and maps it to a voice: `eng` en-US, `rus` ru-RU, `spa` es-ES, `arb` ar-SA, `ell` el-GR. So `freedict-eng-spa`, `freedict-eng-ell` and `wordnet-eng-ell` speak English. Imports declare no language and get `en-US`, unless the file is named like a bundled source ID.
- The speaker reads the search target (#325, kyukhin 2026-11-13), decided by the pure `SpeechService.target(for:side:)`. When the query matched the headword (an exact or prefix row, a row whose headword holds it at a later word, cream → ice cream, or a lemma row: `SearchResult.side`, which Search passes to Definition) and the source's translation language (`translationLanguage(forSource:)`, the second language of `DictionaryGrouping.parse`) has a voice code and differs from the headword's, it reads the first sense line in that language: `Gloss.short`, as Learn shows a meaning (no part-of-speech headers or examples, a WordNet sense's words before " — ", at most 80 characters). hello in En–El reads "εμπρός, γεία σας, γεία σου", γεια and έγραψα (γράφω) in El–En read "hello" and "write". Otherwise it reads the headword: a match only in the definition (exquisite → φίνα), WordNet, an import or an unknown (`und`) translation language, and an entry opened from History, My words, a list or Learn. The button's accessibility value is the text it reads.
- Learning speaks the word a Recognition or drill question shows as it appears, in its voice, unless Speak words is off or VoiceOver runs (#331, [0131](0131-learning.md)). `SpeechService` speaks on a serial queue of its own, never the main thread; the automatic words use the `.ambient` session, as the learning sounds do.
- Dictation (0408, #443) speaks each sentence at 0.85 times `AVSpeechUtteranceDefaultSpeechRate`, and at 0.6 times on Slower. Other speech keeps the default rate.
- The review prompt (#12) needs at least 5 Definition views and 30 s, then 10 min, then 60 min of cumulative active time. It fires at most once per session and three times per install, and Apple decides whether it shows. `-disableReviewPrompt` turns it off.
- On a fresh install or after an update, Search appears at once with every dictionary searchable: the app reads the bundled file in place, nothing is unpacked (#138).
- The first launch after an upgrade from 1.x moves History, bookmarks (as My words) and imported dictionaries out of the old database, then deletes it (#139). Search works during the move; History, the Bookmarks tab and Dictionary Order wait for it.
- Arabic: a bare (unvocalised) query finds vocalised headwords. A vocalised query does not (known limitation since 1.3.0). Greek: search ignores accents, case and final sigma, in headwords and in English → Greek translations (#87). A one-word Greek query of 2+ letters also finds the words it is a form of (έγραψα → γράφω, #142), and so does a one-word query of 2+ letters a–z, through WordNet morphy, in the dictionaries with English headwords (went → go, mice → mouse, #143); opening such a row opens, and records in History, that word. Imported dictionaries are searched with their diacritics as stored.

### iPad and iPadOS 26

- iPhone supports portrait and both landscapes (no upside down). iPad supports all four orientations.
- On iPadOS 26 the tabs are a floating strip in the navigation bar, with no `UITabBar`. Search uses `.navigationBarDrawer(displayMode: .always)` plus `.searchPresentationToolbarBehavior(.avoidHidingContent)`, so the strip stays visible while the field holds a query (#120). Dictionary Order pins an inline title (#123). Both checks use the device idiom, not the width, so Split View resizes never change them.
- The language selector is a custom list because `Picker(.navigationLink)` renders empty rows on iPad iOS 17.5.

### Decisions on record

- 2026-10-16 (kyukhin): Greek ships as one "Greek – English" pair of four sources. The Freelang origin of `freedict-eng-ell` is accepted.
- 2026-10-21 (kyukhin): no custom review prompt (#83 went to the wishlist under App Review guideline 5.6.1). #12 and #81 cover reviews.
- 2026-10-22 (kyukhin): bookmarks are removed in 2.0.0 (see Upcoming changes).
- 2026-10-26: archives must be built from a tagged commit. 1.4.0 was archived before tagging and shows `1.3.0-20-gbd22843` in Settings.
- 2026-10-27 (kyukhin): bug reports keep the marketing version and build number. Since #196 every App Store build sits on its release tag, so they identify the commit. The unused `AppVersion.verboseString` is removed (#203).
- 2026-10-27 (kyukhin): `-resetData`, `-clearFixtureImports` and `-importFixtureViaCallback:` work in DEBUG builds only (#203). No user can pass launch arguments to an App Store build, so this is hygiene, not security. The 14 KB import fixtures stay in the bundle.
- 2026-10-27 (kyukhin): the old Cline rulebook and development guide are deleted in favour of the agent prompts in `.claude/agents/`, the README and the specs (#203). `docs/REMOTE_CI_SETUP.md` stays as it is until CI moves to a new machine.
- 2026-10-27 (PM): with no voice for the headword's language, Definition hides the speaker button rather than read the word with another language's voice (#202).

## Design

### Code map

The app code is in `DictApp/DictApp/`. These are Xcode groups, not a synchronized folder, so a new file needs a `project.pbxproj` edit.

| Path | Contents |
|---|---|
| [DictApp.swift](../../DictApp/DictApp/DictApp.swift) | `@main`. Runs the launch sequence (below) and sets the root environment (`\.locale`, `\.layoutDirection`, `.id(language)`) and the scene-phase hooks (review timer, Reading Mode) |
| `Models/` | [Models.swift](../../DictApp/DictApp/Models/Models.swift): the GRDB records `DictionaryEntry`, `HistoryItem` and `DictMetadata`, the stable entry key `EntryKey`, `DictionaryFile` (bundle name, format version), the Search row `SearchResult` with its `FormMatch` (#142), the WordNet morphy port `Morphy` (#143), plus `SourceStat`, `DictionaryPair`, `DictionaryItem` and `ResultSortMode`; the pure inflection-table code (`InflectionLookup`, `FormLabel`, `ParadigmLayout`, `InflectionTable`, #144). Also `AppVersion`, `AppConstants` and `UILanguage` |
| `Services/` | [DatabaseService](../../DictApp/DictApp/Services/DatabaseService.swift) (an `actor`; the same file holds `Search`, the user database migrator and `LegacyMigration`, the 1.x move), [SettingsService](../../DictApp/DictApp/Services/SettingsService.swift) (also `KeyValueStore`, `DictionaryDefaults` and `DictionaryGrouping`), `LocalizationManager`, `ReviewRequestService` (also `ReadingModeService`), `SupportService`, `SpeechService` |
| `ViewModels/` | One `@MainActor ObservableObject` per screen. `SettingsViewModel.swift` also holds `DictionarySelection`, the pair list Search and Settings share (#145); `SearchViewModel.swift` also holds `FormCaption`, the caption of a word-form row (#142) |
| `Views/` | SwiftUI views. `SourceStripeRow` is shared by Search and History |
| `Resources/` | `dictionaries.sqlite` (the dictionary file), `Localizable.xcstrings`, `SupportedLocales.json` and the import test fixtures |
| `DictApp/Assets.xcassets` | Stripe colours `Sources/<source id>`, with the fallback `Sources/default` |

Layering: views hold no SQL and no business rules. Pure logic lives in caseless enums and static functions that unit tests call without a database: `Search` (folding, the FTS query, `assemble`, the form step and `mergeLemmaBucket`, #142), `Morphy` (#143), `FormCaption`, `DictionaryGrouping`, `DictionaryDefaults`, `HistoryTimestamp`, `AppVersion`, and the `nonisolated static` naming helpers of `SettingsViewModel`. `DatabaseService` is the only code that touches SQLite. `SettingsService` and `ReviewRequestService` are the only code that touches `KeyValueStore`. Services are `.shared` singletons with injectable initialisers for tests.

### Bundled data: `dictionaries.sqlite`

- #237 ([0237](0237-downloads.md), Approved) will cut this file into an English bundle (WordNet and morphy, 56.2 MB) and four language packs (Spanish, Russian, Arabic, Greek with its forms and lists), downloaded at setup, plus an English lists pack, downloaded when the user chooses to learn English; all attached like `dict`. Until it is implemented, this section describes the bundle as shipped.
- The dictionary file is [`DictApp/DictApp/Resources/dictionaries.sqlite`](../../DictApp/DictApp/Resources), 151,674,880 bytes (~145 MiB), stored in Git LFS (`*.sqlite` in `.gitattributes`). Without `git lfs pull` it is a pointer file and the app fails at launch. Its format and build rules are in [0129-dictionary-file.md](0129-dictionary-file.md) (#140).
- Tables: `entries` (no `created_at`), `entries_fts` (FTS5 with external content, no triggers), `dict_metadata` (one row per dictionary, with `from_lang` and `to_lang` in ISO 639-3, no `built_at`) `data_source` (credits for non-dictionary data: one row, the Wiktionary word forms), the Greek word-form tables `lemma`, `tagset`, `paradigm`, `form_lookup` and `form_link` (24 MB, #141, #143, see [0136-word-forms.md](0136-word-forms.md)), and WordNet's morphy tables `morphy_exception` and `morphy_lemma` (1.3 MB, #143). `PRAGMA user_version` is the format version, 3, and must equal `DictionaryFile.formatVersion`. Rollback-journal mode, no `ANALYZE`.
- [`Scripts/build_dictionaries.py`](../../Scripts/build_dictionaries.py) builds it and needs `pip install -r Scripts/requirements.txt` (NLTK 3.10.4, regex, defusedxml). Every input is pinned in [`Scripts/inputs.json`](../../Scripts/inputs.json) (an immutable URL or a file committed in Git LFS, and its sha256) and verified before use by `Scripts/inputs.py`; downloads are cached in `Scripts/.cache/` (`--cache-dir`). The script writes the schema, runs each builder, runs the static data steps (`STEPS`: `build_forms.py`, the Greek word forms from a Wiktionary subset pinned in `Scripts/data/`, with its QA gates and the report `Scripts/reports/forms-qa.md`, then `build_morphy.py`, WordNet's morphy exceptions and lemmas from the pinned `wordnet.zip`), rebuilds FTS, runs the checks that fail the build, then `VACUUM`. It prints the rows each builder dropped as repeated headwords and the size of every table (`dbstat`). `--verify` rebuilds into a temp file and compares its sha256 with the committed file: the same inputs and SQLite version give a byte-identical file.
- WordNet and OpenRussian are built inside the script. The other builders are `build_freedict_eng_spa.py` (FreeDict TEI for any pair), `build_spanish_wordnet.py`, `build_arabic_wordnet.py` (with `arabic_normalize.py`) and [`build_greek.py`](../../Scripts/build_greek.py) (the four Greek sources, `normalize_greek`, `decompose_greek`; run alone it performs a folding self-check).
- Source IDs follow two patterns. Monolingual and legacy sources use the bare provider name (`wordnet`, `openrussian`). All others use `provider-src-tgt` with ISO 639-3 codes.
- Every row has a `word_normalized` search key. It equals `word` for the en, ru and es sources and is harakat-stripped for Arabic. For the four Greek sources it is Greek-folded, and their definitions store Greek in NFD, so FTS indexes it accent-free.
- The app attaches the file read-only as `dict` (see Database) and reads its `dict_metadata.word_count` for the Settings counts.

| Source ID | Pair row | Badge | Entries | Version | License |
|---|---|---|---|---|---|
| `wordnet` | English | WordNet | 147,306 | 3.0 | WordNet 3.0 (BSD-style) |
| `openrussian` | Russian – English | OpenRussian | 45,647 | 2024 | CC BY-SA 4.0 |
| `freedict-eng-spa` | Spanish – English | En–Es · FD | 58,946 | 2025.11.23 | CC BY-SA 3.0 |
| `wordnet-spa-eng` | Spanish – English | Es–En · WN | 36,371 | OMW 1.4 / WordNet 3.0 | CC BY 3.0 |
| `wordnet-arb-eng` | Arabic – English | Ar–En · WN | 17,785 | OMW 1.4 / WordNet 3.0 | CC BY-SA 3.0 |
| `freedict-ell-eng` | Greek – English | El–En · FD | 41,589 | 2025.11.23 | CC BY-SA 3.0 |
| `wordnet-ell-eng` | Greek – English | El–En · WN | 17,882 | OMW 1.4 / WordNet 3.0 | Apache 2.0 |
| `freedict-eng-ell` | Greek – English | En–El · FD | 20,745 | 0.1.1 | CC BY-SA 3.0 (Freelang origin) |
| `wordnet-eng-ell` | Greek – English | En–El · WN | 30,675 | OMW 1.4 / WordNet 3.0 | Apache 2.0 |

Pair keys are runtime-only and also serve as accessibility ids: `eng`, `eng-rus`, `eng-spa`, `arb-eng` and `ell-eng`, plus `custom:<id>` for imports. They come from `DictionaryGrouping.pairKey(forSource:)`. A new bundled bilingual source needs an entry in `DictionaryGrouping.bundledSourceIDs`, a badge in `DictionaryEntry.sourceLabel`, a colour set and a Credits line (`Credits.dataSources`, which `CreditsTests` checks against every file). If it is a UI language's dictionary, it also needs an entry in `DictionaryDefaults.preferredSources`.

### Database (#138)

The full design is [0129-dictionary-file.md](0129-dictionary-file.md).

- `DatabaseService` keeps one GRDB `DatabasePool` (WAL) on `Application Support/DictApp/user.sqlite`. `Configuration.prepareDatabase` attaches the bundled `dictionaries.sqlite` to every connection as `dict`, with `file:<path>?mode=ro&immutable=1`. SQL always qualifies `dict.`; a write to it fails with `SQLITE_READONLY`. No GRDB connection is opened on the bundle (the #111 crash rule).
- If the system invalidates the open dictionary file (after an install over the app, the old bundle's hard link goes while the app runs), `dict.*` reads fail with `SQLITE_IOERR`. Every `DatabaseService` read, and the import's write, then reopens the file, with new readers and `dict` attached again on the writer, and runs once more; concurrent failures reopen once, and a second failure throws as before. History and My words writes and a failed `COMMIT` are never retried (#213, see [0129-dictionary-file.md](0129-dictionary-file.md), "Invalidated dictionary file").
- A GRDB `DatabaseMigrator` creates the user schema. Migrations are append-only, named `<epic>-<n>-<what>`. `129-1-core`:

| Table | Columns and rules |
|---|---|
| `history` | `word` (UNIQUE), `source` (the entry viewed last, #6) and `looked_at` (UTC text from `datetime('now')`) |
| `my_words` | `source`, `word COLLATE NOCASE`, `added_at`; primary key `(source, word)`, `WITHOUT ROWID` |
| `imported_entries` | The dictionary `entries` columns plus `created_at`. Unique on `(word COLLATE NOCASE, source)`, indexed on `source`. Ids start at 2^40, so one `Int64` identifies a row in either store |
| `imported_fts` | FTS5 with external content from `imported_entries`, same tokenizer as `entries_fts`. Triggers `imported_ai`, `imported_ad`, `imported_au` |
| `imported_sources` | One row per imported dictionary: `source`, `imported_at`, `from_lang` and `to_lang` (NULL until #208) |
| `user_meta` | `key`, `value` (#139's migration marker) |

- The dictionary file holds `entries` (unique on `(word COLLATE NOCASE, source)`), `entries_fts`, `dict_metadata`, `data_source` and the word-form tables, as `build_dictionaries.py` writes them (Bundled data). Search reads `lemma`, `tagset` and `form_lookup` (#142) and `morphy_exception` and `morphy_lemma` (#143); the Definition screen reads `lemma`, `tagset`, `paradigm`, `form_lookup` and `form_link` for its inflection tables (`inflection(for:)`, #144, #143).
- User data points at entries by `EntryKey` `(source, word)`. `entry(for:)` tries `dict.entries`, then `imported_entries`.
- A 1.x `Application Support/DictApp/dict.sqlite` is moved into the user database at launch, then deleted (#139, see Launch). `user_meta.legacy_migration` records the commit.

### Launch (#138)

`DictApp.initializeDatabase()` runs once per app, not once per iPad window:

1. `-resetDatabase` (DEBUG) deletes `user.sqlite` and any 1.x `dict.sqlite`, each with its `-wal` and `-shm`.
2. `setup()` opens the pool, which attaches `dict`, and runs the migrator. This takes milliseconds.
3. In DEBUG builds the launch test hooks run (`-resetData`, `-clearFixtureImports`).
4. `normalizeDictionaryPreferences` runs on the `dict.dict_metadata` sources (pair invariants).
5. If a 1.x `dict.sqlite` exists, `startLegacyMigration()` moves its user data in a detached utility task and then deletes it (#139). Every `DatabaseService` method that touches user data awaits the move; Search does not, and re-runs its query once when the move commits. An unreadable file is kept and retried on the next launch. Details: [0129-dictionary-file.md](0129-dictionary-file.md), "1.x migration".
6. `isReady = true` shows the UI.

There is no unpack, sync or progress state, and the dictionary data is stored once, in the bundle.

### Imported dictionaries

`ManageDictionariesViewModel.performImport` takes the file name without its extension as the source ID.
- A JSON file `[{word, definition, phonetic?, pos?}]` goes through `importJSON`.
- A SQLite or DB file with an `entries` table goes through `importSQLite`, which opens it read-only.

Both write `imported_entries` in one transaction with `INSERT OR IGNORE` and `word_normalized = word`, so imports get no Arabic or Greek normalisation. A row whose key the dictionary file already has is skipped, and the source gets an `imported_sources` row once it has rows (#138). After a successful import the source is enabled and appended to a stored order (#105), and the pair list reloads, so the import gets its chip and its Dictionary Order row at once (#145). A file named like a bundled bilingual ID joins that pair. Imports have no metadata row, and there is no UI to delete them.

### Search

`SearchViewModel.onQueryChanged` debounces for 150 ms. It then calls `DatabaseService.search` (relevance), or `searchPreferred` when the mode is "preferred" and an order is stored.
- **Sanitising** (`sanitizeFTS`): keep Unicode letters, marks, digits and spaces, then trim. An empty result returns nothing.
- **FTS query** (`Search.ftsQuery`): the query is folded with `Search.foldGreek`, which must match `normalize_greek` scalar for scalar. If folding changes nothing, the MATCH is `q*`. Otherwise it is `(raw*) OR (folded*)`. Several tokens are ANDed.
- **Arabic**: there is no query-side normalisation. A bare query matches the harakat-free `word_normalized`.
- **Ranking**:
  1. an exact `word_normalized` match on the folded or raw key (NOCASE);
  2. a prefix `LIKE` match;
  3. FTS `rank`.

  Results are capped at 50. Each query reads `dict.entries_fts` joined with `dict.entries`, plus a `UNION ALL` branch over `imported_fts` and `imported_entries` when an enabled source is imported; one ORDER BY and one LIMIT rank the union (#138).
- **Word forms** (#142, [0136-word-forms.md](0136-word-forms.md)): a sanitized query of one Greek word with 2+ letters is also looked up, folded, in `dict.form_lookup` (its primary-key prefix). The lemmas it is a form of, other than the query's own, add their headword rows in the enabled dictionaries (one FTS query, at most 10 rows of 5 lemmas) right after the exact matches, each with a `FormMatch` that `FormCaption` turns into "aorist 1sg of γράφω". The pure `Search.mergeLemmaBucket` merges them; base forms and every other query keep their results. `DatabaseService.searchResults` and `searchPreferredResults` return `[SearchResult]`; `search` and `searchPreferred` return the entries. A one-word query of 2+ letters a–z goes through `Morphy`, the WordNet 3.0 morphy port, after one primary-key lookup each in `dict.morphy_exception` and `dict.morphy_lemma`; its lemma rows, from the dictionaries whose headwords are English only, join the same way, captioned "form of go", "plural of mouse", "comparative of good" or "-ing form of run" (#143).
- **Enabled sources**: `SettingsService.enabledSources` becomes `source IN (...)`. `nil` means no filter.
- **Preferred dictionary first** (#6, #92): one query per pair group in Dictionary Order (`DictionaryGrouping.sourceGroups`), taking the top 4 of each (`Search.preferredDictionaryTopN`). A relevance tail over all enabled sources follows, minus the rows already taken. The pure `Search.assemble` combines them. Lemma rows join their pair's bucket after its exact rows, before the top 4 is taken (#142).
- **Re-runs**: Search `onAppear` re-runs the query to pick up Settings changes. A change of the pair list (a chip, a Settings switch, a reorder) re-runs it at once (#145).

### Preferences

`SettingsService` stores everything through `KeyValueStore`. Today that is `UserDefaults`; the seam exists for iCloud sync (#73, v2.1.0).

| Key | Meaning |
|---|---|
| `ui_language` | The in-app language code. Absent means the device language |
| `enabled_sources` | A JSON array of source IDs. Absent means all are enabled. "All" on Search removes it (#145) |
| `dictionary_order` | A JSON array of source IDs. It stays absent until the pair list first loads (Search, at launch, since #145), then defaults to entry count descending with the UI language's dictionaries first (#74) |
| `result_sort_mode` | `relevance` (default) or `preferredDictionary` |
| `review_*` | The review-prompt counters, owned by `ReviewRequestService` |
| `learning_retype` | `1` or `0`. Absent means off. "Type the right answer after a mistake" in Settings → Learning (0408, #442) |

Pair invariants (#92):
- all sources of a pair share one enabled state (enabled if any member is);
- the sources of a pair stay next to each other in the order.

They are enforced at launch and on every Dictionary Order load, with writes only on change. Every write from the Search chips and the Dictionary Order screen goes through `DictionarySelection`, which writes the store, then publishes the list both screens render (#145). Reading Mode is not persisted.

### Localization

- [Localizable.xcstrings](../../DictApp/DictApp/Resources/Localizable.xcstrings) has 145 keys, all translated into en, ru, es, ar and el. `knownRegions` is en, Base, ru, es, ar, el. [SupportedLocales.json](../../DictApp/DictApp/Resources/SupportedLocales.json) lists the picker languages: code, catalog key and native name.
- `LocalizationManager` picks the language in this order: the stored `ui_language`, the device's preferred languages, then en. A switch sets `\.locale`, `\.layoutDirection` (RTL for ar) and `.id(code)` at the app root, which rebuilds the view tree.
- A string built outside `Text` must resolve against the in-app language's `.lproj` (`LocalizationManager.localizedBundle`, `SettingsViewModel.localizedString`). `String(localized:locale:)` alone reads the device-language table.
- Composed Arabic strings start with U+200F so they read right to left (#119). Brand names, "LibreDict", `display_name` and the badge text are not translated. The implementing agent writes the translations for all five languages.

### Version, release, support

- **Version** (#39): the scheme's Build pre-action [`generate_build_info.sh`](../../Scripts/generate_build_info.sh) writes the git-ignored `DictApp/DictApp/BuildInfo.xcconfig` with `git describe`. A HEAD on a tag gives the bare tag; otherwise the value looks like `v1.4.0-N-g<sha>`. The value then flows through `Version.xcconfig`, `GIT_DESCRIBE`, Info.plist and `AppVersion.displayString`, which strips the leading `v`. A Run Script phase fails the build when the value is stale or `.git` is missing.
- **Release order**: merge the version bump and the CHANGELOG cut to master, push the annotated tag `vX.Y.Z` ("X.Y.Z version of the Dict app."), archive from the tagged commit, then submit. #196 (v1.4.1) adds an archive guard that fails untagged archives. A TestFlight build before the release archives from a pre-release tag `vX.Y.Z-alpha.N` (or `-beta.N`, `-rc.N`), which Settings shows as is.
- **CHANGELOG.md** follows Keep a Changelog, one `[#N]` line per change.
- **Support mail** goes to `support@libredict.app` with the subject `[LibreDict <marketing version> b<build>] …` and an English telemetry block: version, iOS, device model, UI language and locale.

## Test plan

These tests prove today's behaviour. A feature spec maps its acceptance criteria to tests in the same way.

| Area | Unit tests (classes) | UI suites |
|---|---|---|
| Search, ranking, filters | `DictAppTests`, `SearchAssembleTests`, `SearchProbeTests` (1.4.0 probe, #138), `DictionaryFileTests` (the file's format, #140), `WordFormsLookupTests` (the Greek forms tables, #141), `QuickSwitchSearchTests` (chips, #145), `WordFormsSearchTests` and `FormCaptionTests` (search by any form, #142, #143), `MorphyTests` (#143) | `SearchFlowTests`, `DictionaryFilterTests` (also the chips, #145, #307), `SearchHighlightTests`, `FreshInstallTests` (every source on the first launch, #140), `WordFormsSearchFlowTests` (#142) |
| Inflection tables (Definition) | `ParadigmLayoutTests`, `InflectionLookupTests`, `FormLabelTests` (#144) | `InflectionTableTests`; `ArabicLocalizationTests`, `GreekLocalizationTests` (#144) |
| Greek and Arabic search | `GreekFoldAndBadgeTests`, `DictAppTests` (#10, #87) | `GreekDictionaryTests`, `ArabicLocalizationTests` |
| History, My words (bookmarks), user database, 1.x upgrade | `DictAppTests`, `HistoryTimestampTests`, `UserDatabaseTests` (#138), `LegacyMigrationTests` (#139), `DictionaryReopenTests` (#213) | `HistoryFlowTests`, `BookmarkFlowTests` |
| Preferences, pairs, order | `SettingsServiceTests`, `DictionaryGroupingTests`, `DictionaryDefaultsTests`, `SettingsViewModelPairTests`, `DictionarySelectionTests` (#145) | `DictionaryPairGroupingTests`, `DictionaryOrderDefaultTests`, `DictionaryOrderReorderTests`, `DictionaryOrderRefreshTests` |
| Dictionary info, import | `DictionaryInfoDetailTests`, `SettingsViewModelPairTests` (#105), `DictAppTests` | `DictionaryInfoTests`, `ImportDictionaryTests` |
| Localization | `DictAppTests` (#88), `ArabicBidiOrderTests` | `SpanishLocalizationTests`, `ArabicLocalizationTests`, `GreekLocalizationTests` |
| Reading Mode, review, version | `ReadingModeServiceTests`, `ReviewRequestServiceTests`, `DictAppTests` | `ReadingModeTests`, `VersionDisplayTests`, `ReportBugFlowTests` |
| Speaker (TTS) language | `SpeechLanguageTests` (#202), `SpeechTargetTests` (the search target, #325), `QuestionWordTests` and `QuestionSpeakerTests` (learning's words, #331), `SpeechQueueTests` (the speech queue) | `ArabicLocalizationTests`, `GreekLocalizationTests` (the button is present), `SpeakerTargetTests` (hello: En–El reads the Greek translation, WordNet hello, the En–El entry reopened from History hello, #325) |
| Navigation, iPad | — | `NavigationTests`, `iPadSpecificTests` |

### Unit tests

There are 359 tests in 27 classes, all in [DictAppTests.swift](../../DictApp/DictAppTests/DictAppTests.swift), target `DictAppTests`. The real app hosts the tests. A class that swaps the shared database first calls `DictAppTests.waitForHostAppLaunch()`, then `setup(userPath:dictionaryURL:)` on a temp user database. Test seams:
- `TestDictionary.make(rows:)`: a dictionary file with the bundled file's schema and only the given rows; `TestDictionaryFixture` writes a new one and reopens the service as a test adds rows (#138);
- `BundledDictionary`: how a test reads the bundled file directly, outside `DatabaseService`. Each read opens a new read-only connection and runs once more after an I/O error, as the app does (#213);
- the 1.x fixtures `legacy-1.2.0.sqlite`, `legacy-1.3.0.sqlite` and `legacy-1.4.0.sqlite` from `Scripts/make_legacy_fixtures.py`, read from the source tree through `#filePath` like `search-probe-1.4.0.json`, and the DEBUG seams `LegacyMigration.failBeforeCommit`, `failBeforeDelete` and `beforeCopy` (#139);
- `DatabaseService.dictionaryReopenCount` (DEBUG), which counts reopens of the dictionary file, and `DatabaseService.dictionaryURI(_:)`, the app's `ATTACH` URI (#213);
- `DatabaseService.lemmaStepEnabled` (DEBUG), which turns the form step off, and the local-only search timing against 1.4.0, `WordFormsSearchTests.testProbeTimingAgainst140`, which reads `LIBREDICT_SEARCH_140_DB` like `LIBREDICT_LEGACY_DB` (#142);
- `InMemoryKeyValueStore`;
- `FakeIdleTimer`.

The unit tests do not run in parallel, and test timeouts are on (see [DictApp.xctestplan](../../DictApp/DictApp.xctestplan)): a test that runs past its allowance (10 minutes, 1 minute in `LegacyMigrationTests`) fails, and the run goes on with the next test (#229).

### UI tests

- There are 23 suites with 122 tests in `DictAppUITests/TestCases/`, plus the 2 Xcode template launch tests. They use the page objects in `PageObjects/`, the ids in [AccessibilityIdentifiers.swift](../../DictApp/DictAppUITests/TestHelpers/AccessibilityIdentifiers.swift), the data in `TestData.swift` and the helpers in [UITestHelpers.swift](../../DictApp/DictAppUITests/TestHelpers/UITestHelpers.swift).
- Launch arguments:

  | Argument | Effect |
  |---|---|
  | `-resetData` | Clears My words (bookmarks), history, enabled sources, the order, the review counters and the in-app language. Imported entries stay (DEBUG only) |
  | `-disableReviewPrompt` | Turns off the review prompt |
  | `-keepReadingModeHint` | Keeps the Reading Mode hint up for 60 s instead of 2 s (#315) |
  | `-resetDatabase` | Deletes the user database and any 1.x database (DEBUG only) |
  | `-clearFixtureImports` | Removes the rows imported from the test fixture and its `imported_sources` row (DEBUG only) |
  | `-importFixtureViaCallback:json` or `:sqlite` | Skips the file picker and imports the bundled fixture (DEBUG only) |
  | `-AppleLanguages` / `-AppleLocale` | Set the language in the language suites |

  Seven log-heavy suites set `OS_ACTIVITY_MODE=disable` so XCTest logging cannot crash the app on iOS 17.5 (#125): DictionaryInfo, DictionaryPairGrouping, DictionaryOrderRefresh, the two Greek suites, DictionaryFilter (its chip tests, #145) and InflectionTable (#144).
- Every suite creates `TabBarPage` right after launch. Its initialiser calls `waitForDictionariesReady()`. The call waits for the Search screen for 120 s at most (#446). The 120 s is a ceiling, not a target: every dictionary is searchable from the first frame (#138). A launch over 30 s (the time in `launch()` and the first wait after it) passes and shows as a "Slow launch" activity. A timeout attaches the accessibility tree and a screenshot. The first wait after every launch is that call, also after a relaunch in the middle of a test. A test that does not create `TabBarPage` calls `waitForDictionariesReady()` itself first (#469). `FreshInstallTests` times the launch itself instead: 2 s with English alone, 5 s with every pack installed (#140).
- Switch tabs only through `TabBarPage.tap(_:)` / `XCUIApplication.tabButton(_:)`. With a `UITabBar` (iPhone, iPad 17.x) the button is found by index. On the iPadOS 26 strip it is found by the SF Symbol identifier: `magnifyingglass`, `clock`, `bookmark` or `gearshape`. The helper dismisses the keyboard first, checks that the tab got selected and pops a pushed Definition (#76, #102, #104).
- `scrollToElement` decides reachability by geometry and never reads `isHittable`, which can throw on slow simulators.

### Matrix and recipe

- The matrix is four simulators: iPhone and iPad, each on iOS 17.5 and on iOS 27.2. The full regression runs before a release. A ticket runs the suites of the areas it touches on all four. The 1.4.0 regression (2026-10-22) was green: 236 unit tests, and 93 UI tests on iPhone and 95 on iPad, because `iPadSpecificTests` skips on iPhone.
- Run one suite per `xcodebuild` run (`-only-testing:DictAppUITests/<Suite>`) and uninstall the app between runs (`xcrun simctl uninstall <device> com.kyukhin.DictApp`). Never run the whole bundle in one go on a warm simulator. Keep one booted simulator per stream, and don't rebuild the dictionary file while streams run.
- Since #74, `-resetData` also clears the in-app language, so language suites do not need an erased simulator for that.
- CI on the self-hosted runner: [0017-ci.md](0017-ci.md). #453 deleted the Intel CI recipe.

### Known gotchas

- A dictionary file that was never pulled from LFS makes every UI test time out.
- In a unit test that is not on the main actor, an `XCTAssert` that fails between awaits on an actor (`DatabaseService`) can be dropped: XCTest counts only some of them, and a failing test can pass. So every async unit test, and every async helper that asserts, is `@MainActor`: the test, or its class when most of its tests are async (#144, #229). A main-actor test never blocks in `wait(for:)` on work that needs the main actor; that work runs in `Task.detached`, as in `testSearchPerformanceRepeated`.
- An install can invalidate the bundled file while the app runs (#213). The app recovers. A unit test that reads the bundled file itself goes through `BundledDictionary`, which retries the same way; an assertion inside its read closure would catch the error first, so read, then assert.
- With the simulator setting "Connect Hardware Keyboard" on, typed text never reaches the field. Turn it off with `defaults write com.apple.iphonesimulator ConnectHardwareKeyboard -bool false`.
- `HistoryFlowTests` can fail when it runs after other suites on a warm simulator. It passes when run alone.
- A SwiftUI `List` materialises only the visible rows, so `cells.count` under-reports. Scroll first, then assert.
- A `firstMatch` under `cells.element(boundBy: n)` can resolve in another cell (#143: the first row "found" the second row's caption). To check one cell, count or take `.element` of a query within it.
- The back button carries the previous screen's title, not "Back". Tap the leading navigation-bar button by index.
- On iOS 26 a horizontal `ScrollView` right under the navigation bar reports a frame that starts at the top of the screen (it extends into the top safe area), and an accessibility container around it takes that frame. Put the container inside the scroll view, as the Search chips do (#145).
- A SwiftUI `List` section header is a `Cell` for XCUITest. The Search chips are the list's first cell while they are on screen, so index and count results through `SearchPage.resultCells` (the cells with a source badge), never `cells.element(boundBy:)` (#307).
- In a SwiftUI `List`, a `.contextMenu` on a view inside a row opens for the whole row, with the row as its preview, and one inside a section header never opens. For a long-press menu on one control, use a `Menu` with `primaryAction` (the Search chips, #307).

## Upcoming changes (v2.0.0, due 2026-12-04)

The specs of these epics will replace parts of this overview:

- #129 Dictionaries as one read-only file ([0129-dictionary-file.md](0129-dictionary-file.md)): #138 attaches the bundled file and moves user data to the user database, #139 moves a 1.x database into it (Database, Launch, Imported dictionaries above), #140 builds `dictionaries.sqlite` from pinned inputs (Bundled data), and #213 reopens the dictionary file when the system invalidates it (Database).
- #131 Learning with spaced repetition: a Learn tab replaces Bookmarks, giving the tabs Search · Learn · History · Settings. Bookmarks migrate into a "My words" list, and the Definition bookmark becomes "Learn".
- #136 Word forms: search by any inflected form (Greek from Wiktionary since #142, English through WordNet morphy since #143) and inflection tables on Definition. Affects Search, Definition and the dictionary build.
- #237 Download dictionaries and word lists at setup ([0237-downloads.md](0237-downloads.md)): the bundle holds English only; the other languages, their word forms and the word lists are packs on GitHub Releases, offered at first launch, in Settings → Dictionaries → Languages and when the user chooses a language to learn, and attached like `dict`. Affects Why, Screens, Bundled data, Database, Launch, Preferences and the UI test launch arguments.
- #130 Word lists by level and list import · #166 Learning statistics · #132 Greek conjugation drill · #133 Grammar reference · #134 Example sentences.
- Elsewhere: #196 archive guard (v1.4.1); #73 iCloud preference sync (v2.1.0).

## Open questions

1. Resolved by #202: TTS speaks each headword in its source's language (see Rules worth knowing).
2. Resolved (kyukhin, 2026-10-27): History ignoring the stored `source` is a bug, fixed in E1 (#138, see [0129-dictionary-file.md](0129-dictionary-file.md)).

## History

- 2026-10-26: First version, describing master `f0f806e` (1.4.0).
- 2026-10-27: Approved by kyukhin.
- 2026-10-27: Open questions 3–5 resolved and moved to Decisions on record (#203): the launch test hooks are DEBUG only, `AppVersion.verboseString` is gone, two stale root documents are deleted, and the agent prompts name the right unit-test target.
- 2026-10-27: #202 speaks each headword in its source's language and hides the speaker button when the device has no voice for it (PM decision). Resolves open question 1.
- 2026-10-29: #138: the app attaches the bundled seed read-only as `dict` and keeps user data in `user.sqlite`. The unpack, its progress bar and the 1.x schema code are gone. History and Recent words reopen the stored source; the bookmark star and tab use My words. Updated Screens, Rules, Code map, Bundled data, Database, Launch, Imported dictionaries, Search, Localization and the test sections.
- 2026-10-29: #139: the first launch after a 1.x upgrade moves History, bookmarks (as My words) and imports into the user database, then deletes the old database. Updated Rules, Code map, Database, Launch, Upcoming changes and the unit-test section.
- 2026-10-29: #140: the seed is now `dictionaries.sqlite`, built by `build_dictionaries.py` from pinned inputs with build checks and `--verify`; `Schema.sql` and the legacy scripts are gone. Same rows as the 1.4.0 seed. Updated Code map, Bundled data, Database, the test sections and Upcoming changes.
- 2026-10-30: #141: the dictionary file gains the Greek word-form tables and their `data_source` row (`user_version` 2, 150.1 MB), built by the first static step, `build_forms.py`. Updated Bundled data, Database and the unit-test section.
- 2026-10-30: #213: when the system invalidates the open dictionary file, the app reopens it and runs the failed read or import once more. Updated Database, the test sections and Upcoming changes.
- 2026-10-30: #145: a row of dictionary chips on Search, in the Dictionary Order sequence, drives the same setting as Dictionary Order through `DictionarySelection`; a chip change re-runs the query at once, and with every pair off a query shows "Choose a dictionary". Updated Screens, Code map, Imported dictionaries, Search, Preferences, Localization, the test sections and Upcoming changes.
- 2026-10-31: #142: a one-word Greek query that is an inflected form also lists its lemma's dictionary rows right after the exact matches, captioned in the five UI languages. Updated Screens, Rules, Code map, Database, Search, Localization, the test sections and Upcoming changes.
- 2026-10-31: #216: the dictionary build uses NLTK 3.10.4; the file is unchanged. Updated Bundled data.
- 2026-10-31: #144: the Definition screen of a Greek headword shows its conjugation or declension table, verbs with "All forms"; Credits names Wiktionary. Updated Screens, Code map, Database, Localization and the test sections.
- 2026-11-02: #143: a one-word query of 2+ letters a–z also lists the dictionary words it is a form of, through a port of WordNet morphy and two new tables (`user_version` 3), captioned "form of go". The forms step keeps each link page's own spelling (`form_link`), which the table links now check, and reads no synonym gloss as a link. Updated Screens, Rules, Code map, Bundled data, Database, Search, Localization, the test sections and Upcoming changes.
- 2026-11-02: #229: every async unit test runs on the main actor, so XCTest records each failing assertion, and test timeouts are on, so a hung test fails instead of stalling the run. Updated the unit-test section and Known gotchas.
- 2026-11-03 (kyukhin): the first 2.0 TestFlight build is an alpha, tagged `v2.0.0-alpha.1`; the archive guard accepts `-alpha.N`, `-beta.N` and `-rc.N` tags of the version. Updated Release order.
- 2026-11-04: #237 drafted ([0237](0237-downloads.md)): pointers in Why, the Dictionaries row, Bundled data and Upcoming changes. The rest describes the app as shipped until #237 is implemented.
- 2026-11-04 (kyukhin): v2.0.0 moves to 2026-12-04 for #237; code complete 11-27.
- 2026-11-06: #240: the English bundle measures 56.2 MB.
- 2026-11-11: #307 (kyukhin): the Search chips scroll away with the search field and come back at the top, in every state, instead of staying pinned (#145). They are the header of the list's first, empty section, without the `.bar` background and the divider: a plain first row sat under the empty header gap of the inset grouped list, about 35 pt below the active field. The row is now as wide as the list's rows. A pair chip is a `Menu` with a primary action (a tap toggles it, a long press offers "Only this") that VoiceOver and XCUITest see as its `Toggle` through `accessibilityRepresentation`: in a `List` a `.contextMenu` opens for the whole row, and in a section header not at all. Results tests go through `SearchPage.resultCells`. Updated Screens, the test sections and Known gotchas.
- 2026-11-12: #315: Reading Mode is a light bulb instead of a book, and turning it on shows "The screen stays on" for about 2 s (Screens). UI tests launch with `-keepReadingModeHint` to keep the hint up, as a tap's wait for the app to idle takes most of the 2 s (launch arguments).
- 2026-11-13: #325 (kyukhin): the speaker reads the search target: from a Search row that matched the headword, the first sense line of the translation in its language; otherwise the headword, as before (Screens, Rules worth knowing, test plan). A Search row carries the side it matched (0136, "Search path" step 5).
- 2026-11-08: #180: Credits moves under the version, names WordNet's license, credits GRDB.swift with its MIT text and lists the licenses with links (Screens, Why).
- 2026-11-15: #331 (kyukhin): learning speaks the word a Recognition or drill question shows as it appears (0131); speech runs on its own queue, the automatic words in the `.ambient` session (Rules worth knowing, test plan).
- 2026-11-16 (kyukhin, follow-up 4): a Search row whose headword the query matched at a later word (cream → ice cream) reads its translation, as a prefix row does (Rules worth knowing, 0136).
- 2026-11-16 (kyukhin, #340): Credits names the Mellstroy sound theme's voice clips, used with permission and not under the MIT license (Screens; 0131).
- 2026-11-28 (#385): Credits names the drill's sentences from Greek texts via BabyLM-ell; its Licenses gain the CC BY, BY-NC and BY-NC-SA versions of those documents (Screens; 0134).
- 2026-12-01 (kyukhin): Why states the product goal: a general platform to which more languages to learn are added, Greek the first.
- 2026-12-11 (#382): the matrix runs on iOS 27.2 in place of iOS 26.4. The app builds with Xcode 27.2 and the iOS 27.2 SDK. The deployment target stays iOS 17.0.
- 2026-12-11 (#437): the Search field stays under the title after a tab round trip. On iOS 27 it slid out of view until a pull-down. The placement is now `.navigationBarDrawer(displayMode: .always)` on iPhone too (Screens).
- 2026-12-19 (#446): the UI-test launch wait is 120 s, in place of 30 s. The first launch on a fresh simulator took up to 19 s on a busy host (Test plan).
- 2026-12-20 (#456): the Bookmarks row links `LearnView` and `LearnViewModel`, the renamed files (found by `check_repo.py`).
- 2026-12-20 (#453): deleted `docs/REMOTE_CI_SETUP.md`, the Intel CI recipe. The test plan links the CI spec (0017).
- 2026-12-22 (kyukhin): the North Star, under Why.
- 2026-12-27 (#443): Dictation's rate, under Rules worth knowing.
- 2026-12-28 (#469): the first wait after every launch is `waitForDictionariesReady()`. Five tests waited only 5 s or 10 s. They are the two iPad launch tests, Report a Bug, and one relaunch each in the Grammar and Conjugation drill suites (Test plan).
