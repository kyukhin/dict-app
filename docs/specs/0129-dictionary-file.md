# Dictionaries as one read-only file

> Status: Approved by kyukhin on 2026-11-04 with #237 (before it on 2026-10-30, first on 2026-10-28). #396 (FreeDict's Δεκέμβριος) approved by kyukhin on 2026-12-07 · Epic: #129 · Tickets: #112, #138, #139, #140, #213, #216, #396; #237 changes it ([0237](0237-downloads.md)) · Updated: 2026-12-07

This spec is the #112 design. It replaces the Bundled data, Database, Launch and Imported dictionaries sections of [0000-overview.md](0000-overview.md) once implemented. Order: #138, then #139 and #140, then #213.

#237 ([0237-downloads.md](0237-downloads.md), Approved) changes it: the bundled file holds English only, and every other language is a pack the user downloads, attached read-only like `dict` under its own name. The paragraphs marked #237 say what changes; 0237 has the design.

## Why

- 1.4.0 stores every dictionary twice: `seed.sqlite` in the bundle (134.9 MB) and its unpacked copy in `Application Support/DictApp/dict.sqlite` (~138 MB, measured on a simulated 1.4.0 install). About 275 MB installed, and iCloud backup carries the copy.
- Install and every update unpack rows: 20+ s of CPU (#111 moved it to the background, #108 syncs in place).
- Row ids change when the data is rebuilt, so user data cannot point at them (1.x bookmarks do).
- Every other v2.0.0 epic ships static data (word forms, word lists, grammar, examples) and needs one place for it.

Goal: the app reads its dictionaries straight from one read-only file in the bundle. Everything the user creates lives in a small user database. Since #237: from read-only files, the English one in the bundle and one per downloaded language.

## Behaviour

| Situation | 1.4.0 | 2.0.0 |
|---|---|---|
| Fresh install | "Preparing dictionaries… N%" bar, results fill in over 20+ s | Search is ready at once, every dictionary searchable, no bar. Since #237: English at once; the other languages after their download, offered by the first-launch sheet (0237) |
| App update with new dictionary data | Background sync of changed rows | Nothing to do: the new file is the data |
| Upgrade from 1.3.0 or 1.4.0 | — | Search is ready at once. History, My words (former bookmarks) and imported dictionaries appear when the move commits, within about a second. The old database is deleted: Documents & Data drops by ~138 MB. Since #237: the first launch offers, in one tap, the packs of the dictionaries that were enabled |
| Bookmarks tab and star | `bookmarks.entry_id` | Until #158 replaces the tab, both read and write "My words". Former bookmarks are there |
| History row, Recent word on Search | Exact lookup of the word in any source | Opens the entry from the row's stored source (see below) |
| Dictionary Order counts | `COUNT(*)` over all rows | Same numbers, read from metadata |
| Import | Rows join the shared `entries` table | Same UI and formats. A file named like a bundled source adds only the words that source lacks, as in 1.4.0 |
| Search results | — | Identical to 1.4.0 for bundled rows and for exact and prefix matches when no language pack is installed; with packs installed, exact rows stay identical to 1.4.0 and other rows can rank differently (0237, Search ranking). An imported row found only through its definition text can rank differently (Decisions) |
| The system invalidates the open dictionary file (seen on the simulator after an install over the app; unknown on a device) | Not affected: Search reads its unpacked copy | The next read that fails reopens the file and runs once more. Search, imports and My words keep working without a restart (#213) |

### Decisions

- 2026-10-22 (kyukhin): bookmarks are removed in 2.0.0. Tabs become Search · Learn · History · Settings. The Definition star becomes "Learn", which adds the word to "My words" and enrols it. 1.x bookmarks migrate into "My words" (#139). #137 is closed (not planned).
- 2026-10-22 (kyukhin): learning data, word lists, history and imported dictionaries live in the user database, keyed by a stable text key, never by entry row ids.
- #129, #139: an upgrade from 1.3.0 or 1.4.0 keeps bookmarks (as My words), history, imported dictionaries and preferences.
- 2026-10-27 (kyukhin): History reopening a word by exact lookup in any source is a bug. It is fixed in E1 (#138): a History row opens the entry from its stored source, the one its stripe shows.
- 2026-10-28 (kyukhin): every dictionary records its headword and definition languages (#208). `dict_metadata` and `imported_sources` have the columns from the start, so #208 needs no migration.
- 2026-10-28 (kyukhin): search results are identical to 1.4.0 for bundled rows and for exact and prefix matches (open again under #237: one FTS index per pack changes the order across dictionaries, 0237 Open question 1). An imported row found only through its definition text is ranked by its own index, so its place can change. Example: `entry` with the JSON fixture puts the fixture rows at places 45–50 in 1.4.0 and below the 50-row cutoff in 2.0.
- 2026-10-28 (kyukhin): a History row whose entry is gone shows "not found". There is no lookup in other sources.
- 2026-10-28 (kyukhin): where built-in word lists live is decided in E3's spec (#130), not here.
- 2026-10-19 (#111 PM decision 7): the bundled file is never opened through a writable GRDB connection.
- 2026-10-29 (kyukhin, #213): when the system invalidates the dictionary file, the app reopens it after a disk I/O error and retries the failed call once. A second failure surfaces as today. The file is never copied.
- 2026-10-30 (kyukhin, #213): if a recycled reader or the re-attached writer still fails in the unit test, the developer may switch the reopen to a new pool with a History line and the PR flagged "spec changed", without another review.
- 2026-10-30 (kyukhin, #213): the 1.x move does not retry; a failed move runs again at the next launch. Revisit if the device check shows invalidation on a device.
- 2026-10-30 (kyukhin, #213): the retry stays even if the device check shows no invalidation.
- 2026-10-30 (kyukhin, #213, after CodeRabbit review): only reads and the import retry. History and My words writes and a failed `COMMIT` are not retried, so no write can run twice.
- 2026-11-03 (kyukhin, #237): the bundle holds English only (WordNet, its forms). Every other dictionary, the Greek forms and the word lists come in language packs downloaded from GitHub Releases during setup; the app goes online only for a download the user starts (0237).
- 2026-11-03 (kyukhin): the 1.x move and E4's migration enrol nothing. A language's My words are enrolled when the user chooses to learn that language (0131).

### History rows (#138)

A History row and a Recent word on Search resolve like this:
1. The stored `(source, word)`. This also applies when that source is disabled: History records what the user read, and the enabled set only filters Search.
2. If that entry is missing (rows from before 1.3.0 with `source = ''`, a headword dropped by a dictionary update, an imported dictionary that is gone): the existing "not found" view.

## Design

### Files

| File | Where | Written by | Contents |
|---|---|---|---|
| `dictionaries.sqlite` | App bundle, from `DictApp/DictApp/Resources/` (Git LFS) | `Scripts/build_dictionaries.py` only | Bundled dictionaries and every epic's static data |
| `user.sqlite` | `Application Support/DictApp/` | The app | History, My words, imported dictionaries, later learning data |
| `dict.sqlite` (1.x) | `Application Support/DictApp/` | Nobody | Read once by #139, then deleted |
| `empty-pack.sqlite` (#237) | App bundle | `Scripts/cut_packs.py` | The same schema, no rows: attached for a pack that is not installed |
| `Packs/<id>-<version>.sqlite` (#237) | `Application Support/DictApp/`, excluded from backup | The app, from a verified download | One language pack: its dictionaries and static data |

`seed.sqlite` becomes `dictionaries.sqlite` and `build_seed.py` becomes `build_dictionaries.py` (`git mv`), because nothing is seeded any more.

### Connection layout: one pool, dictionary file attached

- `DatabaseService` (still an `actor`) keeps one GRDB `DatabasePool` (WAL) on `user.sqlite`. `Configuration.prepareDatabase` runs on every connection, the writer and each reader, and executes `ATTACH DATABASE 'file:<bundle path>?mode=ro&immutable=1' AS dict` (the path percent-encoded).
- Why ATTACH and not two pools:
  - Search ranks bundled and imported rows in one SQL statement (exact > prefix > FTS rank, one `LIMIT`). `Search.ftsQuery`, `Search.foldGreek` (#87), `Search.assemble` and the `ORDER BY` stay exactly as in 1.4.0. Two pools would need a Swift merge of two ranked lists for every query and every preferred-mode bucket.
  - Later epics join user data with static data in SQL, e.g. the list words not yet enrolled, or the hardest words with their entries.
  - One writer queue, one reader model, one place that opens files.
- Read-only by construction:
  - `mode=ro` makes every write to `dict.*` fail with `SQLITE_READONLY` (measured).
  - `immutable=1` skips locking and change detection. The bundle never changes while the app runs.
  - URI filenames need SQLite's `USE_URI`. Apple builds SQLite with it (checked on the macOS 26 system library), and a unit test proves it on iOS. If iOS lacked it, the fallback is the plain path: the device bundle is read-only anyway.
- The file is in rollback-journal mode (checked in the header), so a read-only open never needs a `-wal` or `-shm` next to it.
- The file is not copied into the container. A one-time copy (an APFS clone, 0.33 s per #111) would add a launch step and a version check, and gain nothing.
- **#237**: every connection also attaches each catalog pack under a fixed name (`spa`, `rus`, `arb`, `ell`, `eng_lists`): the installed file, or the empty stub. `prepareDatabase` reads the name → file map from a lock-protected snapshot; an install or removal changes it and re-attaches with #213's reopen. Searches run one branch per file that holds an enabled source. Seven attachments at most (with `legacy`), under SQLite's 10. Details in 0237, "Connection layout".
- Rules: SQL always qualifies `dict.`. No user table shares a name with a dictionary table (`imported_entries`, not `entries`).

### The #111 cold-start crash

- Seen in #88 QA: `EXC_BREAKPOINT` in GRDB `Database.endReadOnly()` on a `DatabaseQueue.asyncRead` thread, once in ~35 cold iPad launches, while the pre-#111 code read the bundled seed through a writable `DatabaseQueue`.
- Most likely mechanism, from the GRDB 6.29.3 source in use and consistent with the stack: `await queue.read` runs `asyncRead`. It calls `beginReadOnly()` (`PRAGMA query_only = 1`) and, in a `defer`, always calls `endReadOnly()`. If `beginReadOnly()` throws under load, the `defer` still decrements `readOnlyDepth` below zero, and `assert(readOnlyDepth >= 0)` traps in Debug builds.
- 2.0 has no GRDB connection on the bundle at all: the file is attached. Pool readers are `readonly = true` (GRDB sets this), so `beginReadOnly()` and `endReadOnly()` return at once. The pool's writer is used only through `write`.
- Rule: no code opens a `DatabaseQueue` or `DatabasePool` without `readonly = true`, except the user database pool. `importSQLite` already reads its file read-only (#111). The 1.x database is attached to the writer, never opened on its own.

### Invalidated dictionary file (#213)

**Cause.**
- An install over an installed app (`xcodebuild` or `simctl install`) hard-links the old bundle's unchanged files, `dictionaries.sqlite` among them, into the new bundle. A fresh install after an uninstall shares no file.
- containermanagerd keeps the old bundle in its `Dead` folder until it next deletes a container: a `simctl uninstall` emptied it within a second, and no install did within 60 s. If the app has `dictionaries.sqlite` open when that link goes, iOS SQLite logs "BUG IN CLIENT … vnode unlinked while in use" and invalidates the descriptors open on the file.
- From then on every `dict.*` read that misses the connection's page cache fails with `disk I/O error` until the app restarts, so Search, imports and My words come back empty. A connection opened after the removal reads the file (#139 QA probe, iOS 17.5).
- Whether an App Store or TestFlight update does the same on a device is unknown (device check in the Test plan).
- GRDB closes idle readers whenever the app goes to the background or gets a memory warning. On a device that would end the failure for reads at the next trip to the background, but not for the writer.

**Detection.** A `DatabaseError` whose primary result code is `SQLITE_IOERR` (any extended code), thrown by a read or by the import's write that `DatabaseService` runs on its pool, unless `COMMIT` raised it (Retry). The error does not say which file failed: an I/O error on `user.sqlite` costs one useless reopen and then surfaces as today. No other code reopens: a missing or broken file already fails `setup()` (#140).

**Reopen: same pool, new connections to the file.** `reopenDictionary()` on the actor:
1. `invalidateReadOnlyConnections()` (GRDB): idle readers close at once, busy ones when their read ends. The next read gets a new reader, whose `prepareDatabase` attaches `dict` with a new descriptor.
2. On the writer, queued with `asyncWriteWithoutTransaction`: `DETACH DATABASE dict`, then the `ATTACH` of `prepareDatabase`. One function builds that statement for both, from the URI that `setup` stores. The writer queue runs it between two writes, never inside a transaction.
3. One `os.Logger` line (subsystem `com.kyukhin.DictApp`, category `database`), written on the writer when step 2 ends: the extended result code and how long the reopen took. Never the SQL or its arguments, which hold the user's query. It shows next to SQLite's own message in the simulator log and in Console.app on a device.

Nothing else changes: no copy of the file (Connection layout), no new pool, and `user.sqlite`, the migrator and the 1.x move are untouched. The #213 PR adds this to the overview's Database section.

Why not a new pool, which the probe showed recovers: a second pool on `user.sqlite` means two writer queues for a while. Writes from before and after the swap could commit out of order, and a running 1.x move would keep writing through the old pool. Recycling connections keeps one writer queue and one reader model (Connection layout) and uses GRDB's own API. If the unit tests show that a recycled connection still fails, the reopen opens a new pool instead, with a History line and no further review (kyukhin, 2026-10-30).

**Retry: once per call, for reads and the import.** Every read of the public `DatabaseService` methods goes through a private helper for `pool.read`, and the import's write through one for `pool.write`. The other writes (History, My words and the UI-test hook `clearEntries`) touch only `user.sqlite`: an I/O error there does not come from the dictionary file, so they are not retried and throw as today. A failed `COMMIT` is never retried, because its outcome is unknown. Each helper:
- reads the reopen generation, an `Int` on the actor, before it runs its body;
- on `SQLITE_IOERR`, reopens if the generation is unchanged, or skips the reopen if another call already did it, then runs its body once more. The reopen bumps the generation, runs step 1 and queues step 2 without suspending, so a concurrent failure finds new readers, and an import it retries runs after the re-attach. GRDB's `async` methods run off the actor, so the `async` `writeWithoutTransaction` could let another call queue its write first; the synchronous `asyncWriteWithoutTransaction` cannot;
- throws a second failure of any kind as today: Search shows its error, the My words tab its error, import its failure message.

So concurrent failures cause one reopen, and no call loops. If the file were invalidated again later, the next failing call would recover it the same way; the old bundle's link goes once. Not wrapped: `setup()` and its migrator, `LegacyMigration.run` (below) and the DEBUG `writeForTesting`.

**In-flight work during a reopen.**
- A read already running keeps its old reader until it ends. If it fails, its generation is stale, so it retries on a new reader without a second reopen.
- User-database writes keep their order on the one writer. A write in progress finishes first. Only an import reads `dict` on the writer (its key check). If that read fails, GRDB rolls the import's whole transaction back and the import runs again after the re-attach.
- `user.sqlite`, its WAL and the user's data are never touched by the invalidation or the reopen.
- The 1.x move uses the pool directly and is not retried. If its read of `dict.entries` fails, its transaction rolls back and the 1.x file stays for the next launch, like any failed move (Crash safety). It runs in the first second after launch; the old bundle's link goes when containermanagerd next deletes a container. kyukhin, 2026-10-30: the move gets no retry unless the device check shows invalidation on a device.
- `importSQLite`'s read-only queue on the user's file gets no retry: that file is not the dictionary file.
- If the re-attach itself fails (the file is gone, which an installed app never sees), the writer stays without `dict` until a restart. An import then fails with "no such table" and is not retried; History and My words writes still work.

**DEBUG seam.** The generation doubles as `DatabaseService.dictionaryReopenCount`. It only grows, and tests compare it before and after a call.

### Dictionary file: `dictionaries.sqlite`

| Table | Contents |
|---|---|
| `entries` | `id`, `word`, `word_normalized`, `definition`, `phonetic`, `pos`, `source`. Unique on `(word COLLATE NOCASE, source)`. No `created_at` (it stamped the build time on every row) |
| `entries_fts` | FTS5 with external content from `entries`, `unicode61 remove_diacritics 2`, as today. No triggers: the file never changes |
| `dict_metadata` | One row per dictionary source: `display_name`, `version`, `license`, `url`, `word_count` (equal to the row count, checked), `description`, `from_lang` and `to_lang` (ISO 639-3, such as `ell` and `eng`; #208). No `built_at`. Dictionaries only: every row is a Dictionary Order source |
| `data_source` | One row per non-dictionary data set (Wiktionary forms, Tatoeba, word lists): `id`, `kind`, `display_name`, `version`, `license`, `url`. Empty in E1. Credits has a line for every row, checked by `CreditsTests` (#180) |

- `PRAGMA user_version` is the format version (1 in #140, 2 since #141 added the word-form tables, 3 since #143 added the morphy tables, 4 since #240 added the catalog and the empty E3, E6 and E7 tables). The app constant `DictionaryFile.formatVersion` must match, and a unit test checks it. The app and the file always ship together, so there is no runtime negotiation.
- **#237**: the bundle, the stub and every pack share one schema (each file fills its own tables) and one format, 4 with the catalog tables `catalog_pack`, `catalog_source`, `catalog_list` and `catalog_pair` (the limited learning pairs) in the bundle. A pack is attached only when its header's `user_version` equals `DictionaryFile.formatVersion`; otherwise the stub, and the user is offered the update. Entry ids: `(ord << 32) + n` per file, so ids stay unique across files and below 2^40. The bundle measures 56.2 MB (WordNet and morphy), the four language packs 101.2 MB (0237).
- No `ANALYZE`: the query plans must stay those measured below.
- Measured on today's data: 126.0 MB, against 134.9 MB for the seed. Dropping `created_at`, `built_at` and the empty `history` and `bookmarks` tables saves 8.8 MB. It returns the same results as the seed on the probe set. Compressed (IPA) size is ~45 MB either way.

#### Adding static data (E2, E3, E6, E7)

1. Write `Scripts/build_<area>.py` with a `SCHEMA` (DDL) and `build(conn, cache_dir)`, and add it to `STEPS` in `build_dictionaries.py`. Steps run after the dictionaries and may read `entries`.
2. Use plain tables and indexes. The app reads them as `dict.<table>`, or as `<pack>.<table>` when `Scripts/packs.json` puts them in a language's pack (#237: Greek forms and Greek lists in `ell`, English lists in `eng_lists`). Tables may join by their own ids inside the file. Anything the user database stores is a text key: an `EntryKey`, a lemma, a list id string.
3. Credits: one `data_source` row per external data set. Never a `dict_metadata` row, which would show up as a dictionary in Dictionary Order.
4. Determinism: insert in a sorted order, write no timestamps, pin every input in `Scripts/inputs.json` (an immutable URL and its sha256, or a file committed in Git LFS when the source keeps no old versions), and verify inputs before use.
5. A changed table shape bumps `user_version` and `DictionaryFile.formatVersion` in the same PR.
6. Each epic states its size budget. The build prints the size of every table (`dbstat`) and the total.
7. One rebuilt file per data PR, after rebasing. LFS already holds ~470 MB of seed versions, and each rebuild adds ~130 MB. Since #237 a data PR adds the bundle only when English data changes, plus the xz assets of the packs that changed (2 to 11 MB each); a table added after 2.0 ships bumps the format of every file and makes users download their packs again (0237, "The catalog").

Owners of the DDL: E2 #136 (`lemma`, `form_lookup`, `form_link`, `paradigm`, `tagset`, `morphy_exception`, `morphy_lemma`), E3 #130 (`wordlist`, `wordlist_item`, `word_rank`, in the language packs since #237), E6 #133 (`grammar_topic`, `grammar_text`, `grammar_link`, #171), E7 #134 (examples).

`STEPS` since #240, in order: `build_forms`, `build_morphy`, `build_wordlists`, `build_examples`, `build_grammar`. The last three write empty tables until #152 and #153, #177 and #171 fill them, so their data never bumps the format.

#### Build (#140)

- `python Scripts/build_dictionaries.py --output DictApp/DictApp/Resources/dictionaries.sqlite` writes the schema, runs the dictionary builders (parsing and row building unchanged; their `dict_metadata` writes drop `built_at` and add `from_lang` and `to_lang`), runs the static steps, rebuilds `entries_fts`, runs the checks, then `VACUUM`.
- Checks that fail the build:
  - `integrity_check` and the FTS `integrity-check`;
  - `word_count` equals the row count of each source, and the `entries` sources equal the `dict_metadata` sources;
  - every `dict_metadata` row has `from_lang` and `to_lang`;
  - `max(entries.id) < 2^40`;
  - journal mode DELETE and `user_version` set.
- The builders keep `INSERT OR IGNORE`, so a repeated headword keeps its first row, as in 1.4.0. The build prints how many rows each builder dropped this way, so a change shows up in review.
- Reproducible: the same pinned inputs and the same SQLite version give a byte-identical file. Measured: building the 2.0 file twice from today's rows gave the same sha256. `--verify` rebuilds into a temp file and compares it with the committed file.
- Inputs to pin: FreeDict picks the newest release online, OpenRussian reads GitHub `master`, and NLTK downloads `wordnet` and `omw-1.4` unversioned. Each becomes an immutable URL: the versioned FreeDict release, and a commit SHA for OpenRussian and `nltk_data`. A URL that can change is not allowed, because a sha256 only detects the change.
- `generate_seed_db.py` and `download_wordnet.py` (legacy, unused) are deleted.
- **#237**: the full file goes to the build cache; `Scripts/cut_packs.py` cuts it by `Scripts/packs.json` into the English bundle, the stub and one file per pack, writes the xz assets (`Packs/`, Git LFS) and the catalog, and checks that every row lands in exactly one file. `--verify` compares every output. Assets are published on a GitHub release `packs-YYYYMMDD` (0237, "Build and release").

#### FreeDict Greek–English: a dropped translation (#396)

FreeDict Greek–English 2025.11.23 gives Δεκέμβριος as `December, ærra geola`. "ærra geola" is Old English. These places show it:
- the Definition screen and the snippet of its Search row
- the speaker on a Definition opened from a Search row that matched the headword, which reads `Gloss.short` of the entry (#325)
- learning, where a meaning comes from this entry: Δεκέμβριος from My words (0131, Meanings, rule 2), and an option from the dictionary sample

The list word Δεκέμβριος (Greek A1) has its own gloss, "December". So the list gloss does not change.

- **Where it enters**: the TEI entry has one `<cit type="trans" xml:lang="en">` with two `<quote>` elements, `December` and `ærra geola`. `parse_tei` in `build_freedict_eng_spa.py` joins all quotes of a sense with ", " (#108). The markup gives no language to a single quote.
- **Every Old English gloss of FreeDict is this one** (measured 2026-12-07 on the pinned release). 16 of its 60,080 quotes contain æ, þ or ð. The other 15 are English spellings and names (archæology, hæmato-, Læsø, Höðr). A rule by letters would therefore drop English text too. So the smallest rule is the rule for one entry.
- **The rule**: `build_greek.py` holds `FREEDICT_ELL_ENG_DROPPED = {"Δεκέμβριος": ("ærra geola",)}`, with #396 in a comment. `build_freedict_ell_eng` passes it through `download_and_parse` to `parse_tei`. `parse_tei` skips a `<quote>` whose text the table lists for its headword. The argument is optional and empty by default, so the eng-spa build does not change. Δεκέμβριος then reads `**proper noun**` and `1. December`.
- **The gate**: the build fails when:
  - a `freedict-ell-eng` definition contains a listed translation
  - a listed translation is not in its entry. Then the rule is dead, for example after a new FreeDict release.
- In the Greek pack, only this row and its FTS index change. So a search for "geola" no longer finds Δεκέμβριος. The bundle, the other packs and the probe set do not change. The PR cuts the Greek pack again once, together with #386 (0130, 0237).

### User database: `user.sqlite`

- A GRDB `DatabaseMigrator` creates the schema. It replaces `Schema.sql`, `inlineSchema`, `applySchema` and `migrate`.
- Migrations are append-only once merged to master. Each epic registers its own, named `<epic>-<n>-<what>`: `129-1-core` here, then e.g. `130-1-word-lists`, `131-1-learning`, `132-1-conjugation`, `166-1-stats`.
- **Stable entry key** (`EntryKey`): `(source, word)`, the source ID and the headword as stored.
  - No disambiguator is needed: both stores keep `(word COLLATE NOCASE, source)` unique through a unique index. A repeated headword keeps its first row, in the build (Build) and on import.
  - A user table that points at an entry has the columns `source` and `word COLLATE NOCASE`.
  - Resolution tries `dict.entries` first, then `imported_entries`.
  - A key that no longer resolves stays stored and shows as unavailable (#137 rule). It is never deleted silently.
  - Source IDs are permanent. Renaming one needs a user database migration.

Migration `129-1-core`:

| Table | Columns | Notes |
|---|---|---|
| `history` | `id`, `word` UNIQUE, `source`, `looked_at` (UTC text) | Same shape as 1.x, so `HistoryItem`, `HistoryTimestamp` and the 100-row list stay |
| `my_words` | `source`, `word COLLATE NOCASE`, `added_at`; PK `(source, word)`, `WITHOUT ROWID` | My words items. E3 keeps this table as the My words list (0130). E4 enrols a language's My words when the user chooses to learn that language; the 1.x move and E4's migration enrol nothing (kyukhin, 2026-11-03; 0131) |
| `imported_entries` | The `entries` columns plus `created_at`; unique on `(word COLLATE NOCASE, source)`; index on `source` | Ids start at 2^40 (a seeded `sqlite_sequence` row) |
| `imported_fts` | FTS5 with external content from `imported_entries`, same tokenizer | Triggers `imported_ai`, `imported_ad`, `imported_au` |
| `imported_sources` | `source` PK, `imported_at`, `from_lang` and `to_lang` (NULL until #208 fills them) | One row per imported dictionary: listing without a scan, room for a future delete |
| `user_meta` | `key` PK, `value` | `legacy_migration` = the completion time |

- **Room for later epics:** own tables in own migrations. They point at entries by `EntryKey`, at lemmas by lemma text and at built-in lists by a text id. Never at `dict.*` row ids, and there are no foreign keys into `dict` (SQLite has none across schemas).
- **Entry ids** stay the in-session identity in Swift: SwiftUI lists, `Search.assemble` and the preferred-mode `NOT IN`. Bundled ids are below 2^40 and imported ids are at or above it, so one `Int64` is unique across both stores. An id is never persisted.
- **Size:** 577 KB with 2,010 imported rows, 100 History rows and 50 My words (measured). 70 KB without imports.

### Queries (#138)

| Operation | 2.0 source |
|---|---|
| `search`, `searchPreferred` | `dict.entries_fts` joined with `dict.entries`. A `UNION ALL` branch over `imported_fts` and `imported_entries` is added only when at least one imported source is enabled (`nil` means all). One `ORDER BY` (exact, prefix, `rank`) and one `LIMIT` over the union |
| `entry(for: EntryKey)` | `dict.entries`, then `imported_entries` |
| `fetchSourceStats` | `dict.dict_metadata.word_count`, plus the `imported_entries` count per source (indexed). No scan of 417k rows |
| `fetchMetadata` | `dict.dict_metadata` |
| History, My words | User database |
| Import | `imported_entries` and `imported_sources`. Rows whose key exists in `dict.entries` are skipped, like `INSERT OR IGNORE` did in 1.4.0 for a file named like a bundled source |

- The ranking SQL is 1.4.0's. An imported row matched through `imported_fts` gets its bm25 score from that small index, not from a shared one, so its place inside the FTS tier can differ from 1.4.0. In 1.4.0 the reverse held: an import shifted the bundled rankings. Exact and prefix matches are unaffected.
- Measured (M3 Max, median of 7 runs):
  - the bundled-only query matches 1.4.0 (`house` 2.1 ms against 2.2 ms, `a` 282 ms against 282 ms);
  - the import branch costs 10 to 15% on the heaviest prefixes (`a` 316 ms, `the` 120 ms against 105 ms), hence it is added only when needed;
  - first open plus first query: 4 to 5 ms.
- Swift changes:
  - `DictionaryEntry` is unchanged (`createdAt` is `nil` for bundled rows), and `DictMetadata.builtAt` goes.
  - `EntryKey` is new. `lookup(word:)` becomes `entry(for:)`.
  - `HistoryDestination(word:)` takes the `HistoryItem`, and Search's Recent words pass the item too.
- Interim bookmarks until #158: `addBookmark`, `removeBookmark`, `isBookmarked` and `fetchBookmarkedEntries` become `addToMyWords`, `removeFromMyWords`, `isInMyWords` and `fetchMyWords` on `EntryKey`. The interim tab skips items that do not resolve.

### Launch

1. `-resetDatabase` (DEBUG) deletes `user.sqlite` and any 1.x `dict.sqlite`, each with its `-wal` and `-shm`, so no legacy data comes back through the migration.
2. `setup()` opens the pool, which attaches `dict`, and runs the migrator. This takes milliseconds.
3. Test hooks: `-resetData` clears history, `my_words` and the preferences. `-clearFixtureImports` deletes the fixture's imported rows and its `imported_sources` row.
4. `normalizeDictionaryPreferences(knownSources:)` runs on the `dict.dict_metadata` sources, as today. #237: on the bundle's and the catalog's sources, after a scan of `Packs/` picks each pack's file or the stub; the first-launch sheet follows `isReady` (0237, "Launch").
5. If the 1.x `dict.sqlite` exists, the move below starts as a detached utility task. It starts just before the UI shows, so every user-data call from the first frame finds it.
6. `isReady = true`.

There is no unpack, no plan and no progress state.

### 1.x migration (#139)

**Detection.** `Application Support/DictApp/dict.sqlite` exists:
- without the `user_meta.legacy_migration` marker: move, then delete;
- with the marker: the app died after the commit, so only delete.

**Move:** one write on the user database writer.
1. ATTACH the 1.x file as `legacy`, outside the transaction (as the seed ATTACH works today). It is not attached read-only, because SQLite may have to replay its WAL.
2. In one transaction:
   - **Imported dictionaries:** every `legacy.entries` row whose `(source, word COLLATE NOCASE)` is not in `dict.entries` goes into `imported_entries`, with `word_normalized = word` as on import. **#237**: a source of a pack (`dict.catalog_source`) is decided by its row count instead, since the pack may not be installed: a count equal to the catalog's `word_count` means the rows are the pack's, and they are dropped; any other count moves all its rows, and the pack's install later deletes the rows it has. Exact, because every 1.x seed holds exactly today's rows of each dictionary it shipped (measured for 1.1.0 to 1.4.1, 0237). The triggers fill `imported_fts`. This one rule carries custom imports and imports named like a bundled source, and drops the 1.x copy of the bundled data. Rows of the v1.1.0, v1.2.0, v1.3.0 and v1.4.0 seeds missing from today's data: 0 (measured), so no bundled row turns into an import. A later dictionary update that drops headwords must repeat this check, because 1.x files do not record which rows were imported.
   - **`imported_sources`:** one row per source with at least one moved row, `imported_at` = its earliest `created_at`.
   - **History:** every row. `source` is read only if the column exists; 1.1 and 1.2 lack it, so it becomes `''`. On a word conflict, the newer `looked_at` wins.
   - **My words:** each bookmark becomes its entry's `(source, word)`, with `added_at` = the bookmark's `created_at`, through `INSERT OR IGNORE`.
   - **Marker:** `user_meta.legacy_migration` is set to now.
3. DETACH, then delete `-wal`, `-shm` and `dict.sqlite`, in that order: a kill in between leaves `dict.sqlite`, and its marker makes the next launch finish the delete.

**Crash safety.**
- Killed before the commit: the WAL rolls back, there is no marker and `legacy` is intact. The next launch repeats the move from scratch.
- Killed after the commit: the marker is set, so the next launch only deletes.
- No duplicates: the marker is written in the same transaction, and `INSERT OR IGNORE` and the upserts are a backstop.
- An unreadable 1.x file is logged, kept and retried on every launch. It is never deleted without a committed copy. A failed move still completes: waiting calls go on with the user database alone, and the legacy data appears after a later successful move.
- The move reads only the columns present in every 1.x schema (1.1.0+).

**Timing and UI.**
- 0.23 to 0.36 s on the M3 Max for a full 1.4.0-size database (100 History rows, 50 bookmarks, 2,010 imported rows), measured. Most of it is the key check over 417k legacy rows (188 ms).
- During the move, Search answers from the dictionary file at once. `DatabaseService` methods that touch user data first await the move. So History, the Bookmarks tab and Dictionary Order show their usual loading state until it commits. Then the current query re-runs once (`LegacyMigration.didCommit`), so imported results appear.
- No new progress UI. QA measures the move on a device, with a target under 2 s.

**Preferences.** UserDefaults are not touched. `enabled_sources` and `dictionary_order` hold source IDs, and imported sources keep theirs, so both still apply.

### What is removed

#138 removes the 1.x schema code, the `Bookmark` record and the runtime code of the bundled import, the unpack and the sync, with their UI and tests: once reads come from `dict.*`, that code has nothing to write to. #140 removes the files: the resources (`seed.json`, `Schema.sql`) and the legacy scripts, and it renames the seed (PM, 2026-10-29).

| Area | Removed |
|---|---|
| `DatabaseService` | `prepareBundledSeed`, `registerBundledSources`, `startBundledUnpack`, `runUnpack`, `unpackSource`, `unpackDidFinish`, `waitForBundledUnpack`, `seedIfNeeded`, `syncBundledSources`, `importJSONFallbackIfNeeded`, `unpackFailureAfterInsert`, `applySchema`, `migrate`, `inlineSchema` |
| Types | `BundledUnpackPlan`, `DictionaryUnpackStatus`, `DictionaryDefaults.unpackPriority`, the `Bookmark` record |
| UI | `UnpackProgressBar`, `search.unpacking.title` (5 languages), the `dictionary_unpack_progress` id, `SearchViewModel.unpackFraction`, `displayFraction` and the per-source re-run |
| Resources, scripts | `seed.sqlite`, `Schema.sql`, the `seed.json` fallback, `generate_seed_db.py`, `download_wordnet.py` |
| Launch arguments | `-unpackSourceDelay` |
| Unit tests | `testBundledSync*`, `testSeedIfNeeded*`, `testUnpack*`, `testUpdatePathAddsGreekInBackgroundAndKeepsBookmarks`, `testSearchDuringUnpack`, `testSourceStatsMidUnpackListAllBundledSources`, `testSearchReRunsWhenADictionaryLands`, `testStartBundledUnpackIsSingleFlight`, `testUnpackingTitleIsLocalized`, `testUnreadableBundleLeavesExistingInstallIntact`, `testMigrationFromPreV10SchemaUpgradesAndPreservesData`, `testMigrationIsIdempotent`. `waitForHostAppLaunch` stops waiting for an idle unpack |
| UI tests | `BackgroundUnpackTests`. `TabBarPage.waitForDictionariesReady()` waits for the Search screen only, with a 30 s timeout instead of 120 s |
| Docs | The overview sections listed at the top and `README.md`. `DevelopmentGuide.md` goes in #203; `docs/REMOTE_CI_SETUP.md` stays until CI moves to the new machine (kyukhin, 2026-10-27) |

**Xcode project (kyukhin, in the Xcode GUI).** The developer never edits `project.pbxproj` by text. #140: add `dictionaries.sqlite` to the app target and remove `seed.sqlite`, `Schema.sql` and the `seed.json` fallback. #139 needs no step: the tests read the 1.x fixtures from the source tree (History, 2026-10-29).

**Test seeding.** Unit tests that insert rows into `entries` use a helper, `TestDictionary.make(rows:)`. It copies the schema of the bundled `dictionaries.sqlite` (from `sqlite_master`) into a temp file. `setup(userPath:dictionaryURL:)` is the seam. The 1.x fixtures sit next to `DictAppTests.swift` and are read through `#filePath`, so they are in no target and never in the app bundle.

### Targets

| Metric | 1.4.0 | 2.0.0 target |
|---|---|---|
| Fresh install, launch to a usable Search (iPhone 15 Pro simulator, iOS 17.5, median of 3; and a device) | Under 5 s (#111), then 20+ s of unpack | Under 2 s, every dictionary searchable. #237: English and the installed packs (0237) |
| Upgrade from 1.4.0, same measure | — | As fast as a fresh install. The background move takes under 2 s on a device |
| Documents & Data without imports | ~138 MB | Under 5 MB |
| App Size | Bundle with the 134.9 MB seed | Bundle with the 126 MB file, plus the E2, E3, E6 and E7 budgets. #237: the 56.2 MB English file; packs count as Documents & Data |
| Search, probe set, median | Baseline | Not slower |
| Cold launches without a crash (iPad) | — | 30 of 30 |

## Test plan

Unit tests run in `DictAppTests`; new classes are `DictionaryFileTests`, `UserDatabaseTests`, `LegacyMigrationTests`, `SearchProbeTests` and `DictionaryReopenTests` (#213). "QA" rows are measurements on the iPhone 15 Pro simulator (iOS 17.5, median of 3) and on a device, recorded in this spec's History.

The probe set is ~25 queries across en, ru, es, ar and el (`house`, `a`, `the`, `ice cream`, `дом`, `casa`, `comer`, `كتاب`, `ماء`, `γράφω`, `γραφω`, `νερο`, …), in relevance mode plus 3 in preferred mode. The golden file `search-probe-1.4.0.json` holds the top 50 `(source, word)` per query. `Scripts/make_search_probe.py` generates it with the 1.4.0 SQL on a 1.4.0 database built from the `v1.4.0` seed, the way an English-UI install unpacks it. Measured: 25 of 25 lists identical without imports; 24 of 25 with the JSON fixture imported (the exception is the imported-row ranking in Decisions). Any later PR that changes `entries` regenerates the golden file, and the change is reviewed.

**Invalidating the file in a unit test (#213).** `DictionaryReopenTests` does what the removal of the old bundle's link does, as the #139 QA probe did:
1. `TestDictionary.make(rows:)` writes `dictionary.sqlite` with 2,000 rows in two sources. `FileManager.linkItem` adds a hard link, `staging.sqlite`, as the installed bundle has after an install over the app (its other link is in the `Dead` folder).
2. `setup(userPath:dictionaryURL:)` attaches `dictionary.sqlite`, and one `fetchMetadata()` opens a reader. The writer and that reader now hold the file, with only its schema and `dict_metadata` pages cached.
3. The test opens a control connection: an in-memory `DatabaseQueue` that attaches the file with the app's URI.
4. Remove `staging.sqlite`. iOS SQLite logs "vnode unlinked while in use".
5. Every 100 ms, for up to 10 s, the control connection reads `dict.entries`, until the read fails with `SQLITE_IOERR`. It keeps no page cache for `dict` (`PRAGMA dict.cache_size = 0`), so every read goes to the file. If it never fails, this OS does not invalidate the file: the test skips with that message, and QA notes the OS in History.
6. The service's connections now hold invalid descriptors, and the calls under test read pages they have not cached.

| Acceptance criterion | Test |
|---|---|
| #129, #140: first launch to a usable Search in under 2 s, every bundled dictionary searchable at once, no unpack progress | UI `FreshInstallTests.testFreshInstallSearchesEveryPairAtOnce`: `-resetDatabase`, then one word per pair returns results within 2 s of launch. #237 (T2 rewrites the suite, 0237): with `-installPacks all` every pair answers; with `-resetPacks` only English must (`testEnglishWorksOffline`). QA: launch time |
| #129, #139, #140: installed size ≈ app bundle + user data, no duplicate copy | Unit `LegacyMigrationTests.testApplicationSupportHoldsOnlyTheUserDatabase` (only `user.sqlite` and its `-wal`/`-shm`, under 5 MB) and `DictionaryFileTests.testDictionaryFileIsNeverCopied` (the host app: no copy of the file in Application Support or Documents, under 5 MB). QA: simulator `du` of the app and data containers; device Settings → iPhone Storage, App Size and Documents & Data |
| #129, #139: upgrade from 1.3.0 and 1.4.0 keeps bookmarks (as My words), history, imported dictionaries and preferences | Unit `LegacyMigrationTests.testMigrates130Fixture`, `testMigrates140Fixture`: every bookmark is a My words key that resolves, history rows and sources are equal, both fixture imports are searchable, `enabled_sources` and `dictionary_order` still apply. Fixtures `legacy-1.3.0.sqlite` and `legacy-1.4.0.sqlite` (under 1 MB each) come from `Scripts/make_legacy_fixtures.py`, which uses each tag's `Schema.sql`, seed subset and migrations plus fixed user data. `testMigratesDatabaseWithoutHistorySource` covers 1.1/1.2 with `legacy-1.2.0.sqlite`. Edge cases: `testImportWithOnlyBundledWordsRegistersNothing`, `testBookmarkOfARowTodaysDataLacksKeepsItsEntry`, `testLegacyRowsWithNullsAndAnOrphanBookmarkMove`, `testHistoryConflictsKeepTheNewerRow`, `testLegacyDatabaseWithoutUserDataIsDeleted`, `testNoLegacyDatabaseStartsNoMove`. A real device database runs only locally: `testMigratesLocalLegacyDatabase` reads `LIBREDICT_LEGACY_DB` (passed as `TEST_RUNNER_LIBREDICT_LEGACY_DB` to `xcodebuild`) and is skipped when it is absent. QA: install a `v1.4.0` build, add data, install 2.0 over it, on the simulator and through TestFlight on a device |
| #129, #138: search identical to 1.4.0 on the probe set (en, ru, es, ar, el), including an imported dictionary | Unit `SearchProbeTests.testBundledProbeMatches140` (exact lists). `testProbeWithFixtureImports`: bundled rows keep the golden order, `qaflux` is first, `json` returns the 10 fixture rows. Existing Greek and Arabic search tests stay as they are |
| #138: importing works and stays searchable after an app update | Unit `testImportSurvivesDictionaryFileReplacement` (import into dictionary file A, swap to file B with reshuffled ids: the import is still found and My words keys resolve), `testImportNamedLikeBundledSourceAddsOnlyMissingWords`, `testPreferredModeRanksImportsInTheirBuckets`. UI `ImportDictionaryTests` unchanged |
| #138: history and learning data are written to the user database only | Unit `testDictionaryFileIsReadOnly` (a write to `dict.*` throws `SQLITE_READONLY`, which also proves URI support on iOS), `testUserWritesLandInUserDatabase` (history, My words, import), `testStarAndBookmarksTabUseMyWords` (the interim star and tab), `testUserSchemaSharesNoTableNameWithTheDictionaryFile` |
| #138: History opens the stored source (kyukhin, 2026-10-27) | Unit `testHistoryOpensStoredSource`, `testHistoryOpensDisabledSource`, `testHistoryShowsNotFoundWhenEntryMissing`, `testHistoryShowsNotFoundForEmptySource`. UI `HistoryFlowTests.testHistoryReopensTheDictionaryItWasReadIn`: open "dog" from En–Es · FD ("perro"), then reopen it from History; 1.4.0 showed WordNet. `testRecentWordReopensTheDictionaryItWasReadIn` (a Recent word on Search) |
| #138: unit and UI tests green on iPhone and iPad, iOS 17.5 and 26.4 | The four-simulator regression, per the overview recipe |
| #139: killing the app during the move: the next launch finishes it, nothing lost or duplicated | Unit `testKilledBeforeCommitRetriesWithoutDuplicates` (DEBUG seam `LegacyMigration.failBeforeCommit` throws inside the transaction: user database unchanged and no marker; the second run gives exact counts) and `testKilledAfterCommitOnlyDeletes` (seam `failBeforeDelete`) |
| #139: after the move the old database is gone | Unit `testLegacyFilesDeletedAfterCommit`, `testUnreadableLegacyDatabaseIsKeptAndRetried`, `testZeroByteLegacyFileIsKept` |
| #139: Search usable during and after the move, as fast as on a fresh install | Unit `testSearchDuringMigration` (DEBUG delay seam `LegacyMigration.beforeCopy`: bundled results come back while the move runs, and the move's results appear after the re-run), `testWritesDuringTheMoveLandAfterIt` (History, My words and an import made during the move land after it). QA: upgrade launch against fresh launch, and the move's duration on a device |
| #140: the dictionary file builds reproducibly from `Scripts/` | `build_dictionaries.py --verify` gives the committed sha256, run in the #140 PR and after every data PR. Unit `testDictionaryFileFormat` (`user_version`, journal mode, `word_count` per source, no `built_at` or `created_at`), `testDictionaryFileStructure` (no triggers or `ANALYZE`, the unique `(word COLLATE NOCASE, source)` index, the FTS definition, ids below 2^40), `testSetupFailsWithoutAReadableDictionaryFile` (a missing file or a Git LFS pointer fails setup; nothing is created at the path) |
| #140: no dead code left from import, unpack and sync; tests updated and green | Review: no symbol from "What is removed" remains (`grep` for `unpack`, `BundledUnpack`, `built_at`, `seed.sqlite`). Full regression |
| #112: launch, search speed and installed size measured on the simulator and a device | QA rows above, written into History when #138 and #140 merge. The Mac numbers in this spec model the same SQL |
| #112: no app code merged from the spike | This spec is the spike's output |
| #111 crash rule (no writable GRDB connection on the bundle) | QA: 30 consecutive cold launches on the iPad simulator with no crash report. Review: the rule in "The #111 cold-start crash" |
| #213: after the file is invalidated, the next search returns results without an app restart | Unit `DictionaryReopenTests.testReadsRecoverAfterTheFileIsInvalidated`: after step 6, `search`, `searchPreferred`, `entry(for:)`, `fetchMyWords` (one row added before step 4), `fetchSourceStats` and `fetchMetadata` return what they returned before step 4. `dictionaryReopenCount` grew by exactly 1, and the control connection still fails, so the reopen did the recovery, not the file. `testImportRecoversAfterTheFileIsInvalidated`: an import of one word the file has and one it lacks stores only the second (the writer reads `dict.entries` again). `testConcurrentFailuresReopenOnce`: step 2 runs 16 `fetchMetadata()` calls at once, so the pool holds several readers; then 8 searches at once all return results, with one reopen. `testASecondInvalidationRecoversAgain`: after a recovery, a second link removed under the new connections; the next failing call reopens once more (2 in all), and an import reads the file on the re-attached writer. `testAReopenLogsOneLineWithoutTheQuery`: one `database` line per reopen, an I/O result code and the duration, never the query |
| #213: one retry only; a second failure surfaces as today | Unit `testASecondFailureSurfaces`: step 4 removes `dictionary.sqlite` itself instead, so the re-attach finds no file. `search` throws, `dictionaryReopenCount` grew by 1, and `addToHistory` still writes. `testImportsFailWithoutRetryAfterAFailedReattach`: with the re-attach failed, two imports fail with "no such table: dict.entries" and cause no further reopen; My words and History still write |
| #213: History and My words writes and a failed `COMMIT` are not retried | Unit `testUserDataWritesAreNotRetried`: with the file invalidated, a History write and a My words change run once and cause no reopen; an import whose `COMMIT` fails with `SQLITE_IOERR` throws, inserts once, causes no reopen and stores nothing |
| #213: no more first-test failures on iPads in the UI suites | UI: the four-simulator regression per the overview recipe, each suite in its own `xcodebuild` run with the app uninstalled before it. On both iPads every suite passes its first test, and the 7 suites that failed it in #139 QA (BookmarkFlow, DictionaryInfo, DictionaryOrderRefresh, GreekDictionary, HistoryFlow, SearchFlow, SearchHighlight) pass 3 runs of 3. That recipe cannot invalidate the file: after an uninstall the install shares no file with an old bundle. An update install exercises the fix, on the iPhone and both iPads: `simctl install` the app, run a suite with `xcodebuild test-without-building`, which installs over it, and once the app holds the file on its writer and a reader, remove the old bundle's link from containermanagerd's `Dead` folder, as its clean-up does. The simulator log (process `DictApp`) shows "vnode unlinked while in use", then the reopen line, and the suite passes |
| #237: the bundle holds English only; packs attach without a restart; the 1.x move with packs missing | 0237's test plan: `PackFileTests`, `PackServiceTests`, `LegacyMigrationTests.testMoveWithPacksMissing`, `testImportUnderAPackSourceMovesUntilThePackArrives`, `DictionaryReopenTests` re-attaching every name |
| #213: the TestFlight check is recorded in History | Pending until that build, after this PR merges. QA device check, on the first 2.0 TestFlight build after #213 merges. The same build takes #140's device size measurement. The device is connected to the Mac, with Console.app streaming process `DictApp`. (a) Update: install the build over LibreDict 1.4.0 from the App Store, holding some History and bookmarks. Then, with LibreDict open in the foreground, delete another app (from the Mac, since the device stays in LibreDict), so the `Dead` folder gets cleared. (b) Fresh install: delete the app, then install the build. Each time open the app at once, stay in the foreground (the background recycles readers), and search a different probe-set word every 2 s or so for about 20 s, so reads miss the page cache. Record in History: whether SQLite's "vnode unlinked while in use" and the reopen line appeared, whether every search returned results, whether History and My words came through the update, and Settings → General → iPhone Storage → LibreDict, App Size and Documents & Data, after each install (#140) |
| #396: the type-the-word question and the Definition screen show Δεκέμβριος as "December" | The build gate (Build, #396). Unit `DictAppTests.testFreeDictDropsTheOldEnglishGloss`, next to `testSeedFreeDictKeepsEveryTranslation`, on the Greek pack: Δεκέμβριος in `freedict-ell-eng` reads `**proper noun**` and `1. December`. No `freedict-ell-eng` definition contains "ærra geola". Unit `LearningStoreTests.testDecemberMeaningIsDecember`: Δεκέμβριος learned from My words (El–En · FD), in Greek via English, has the meaning "December". This meaning is the prompt of its typed question. UI `GreekDictionaryTests.testDecemberReadsDecember` (the suite installs every pack): the El–En · FD row of Δεκέμβριος opens a definition with "December" and without "ærra geola" |

## History

- 2026-10-27: First version: the #112 design (connection layout, stable key, user database, 1.x migration, removals). Mac measurements: Python 3.14, SQLite 3.51.2, M3 Max, replaying the app's SQL on the shipped seed.
- 2026-10-28: `dict_metadata` and `imported_sources` get `from_lang` and `to_lang` for #208 (kyukhin).
- 2026-10-28: Approved by kyukhin. Open questions resolved: the imported-row ranking is accepted, a missing History entry shows "not found", and built-in word lists move to E3's spec.
- 2026-10-28: CodeRabbit review: the build prints rows dropped by `INSERT OR IGNORE` (the duplicate check was redundant with the unique index), the legacy-row check covers every 1.x seed, and a failed migration releases the calls waiting for it.
- 2026-10-29 (PM): split between #138 and #140. The dictionary file arrives with #140, so #138 attaches the bundled `seed.sqlite` as `dict` (checked: journal mode DELETE, has `entries_fts`, `word_count` equals the row counts; it lacks `from_lang`, `to_lang` and `user_version`, all #140). With every read on `dict.*`, #138 also removes the runtime unpack, sync and seed code, its UI (the progress bar, its strings and id) and its tests. #140 keeps `build_dictionaries.py`, the rename to `dictionaries.sqlite`, `DictionaryFile.formatVersion`, the removal of `seed.json`, `Schema.sql` and the legacy scripts. Nothing reads a 1.x `dict.sqlite` until #139; no release ships in between.
- 2026-10-29: #138 implementation details. An import adds its `imported_sources` row only when it stored at least one row, so a file named like a bundled source whose words the bundle already has registers nothing (the rule #139 uses). Search wraps its branches in one `SELECT * FROM (…) ORDER BY … LIMIT ?`; with no imported branch SQLite flattens it to the 1.4.0 plan (`EXPLAIN QUERY PLAN`), and 18 probe queries gave identical top-50 lists on the Mac. GRDB's unqualified `PRAGMA journal_mode = WAL` on the writer leaves the immutable `dict` in DELETE mode (checked). `TestDictionary.make(rows:metadata:)` also writes one `dict_metadata` row per source, and the unit-test helper `TestDictionaryFixture` writes a new file and reopens the service when a test adds rows, because an attached file is immutable.
- 2026-10-29 (QA): #138 tests. `search-probe-1.4.0.json` sits next to `DictAppTests.swift`, and `SearchProbeTests` reads it through `#filePath` (the simulator shares the Mac's file system), so the `DictAppTests` target needs no Xcode step; a unit-test run on a device would need it added to the target. `Scripts/make_search_probe.py` writes it: it builds a 1.4.0 database from the `v1.4.0` `Schema.sql` and LFS seed in 1.4.0's English copy order and runs 1.4.0's SQL. The probe is 23 relevance queries (en, ru, es, ar, el) and 3 in preferred mode, and reaches all nine sources. Two DEBUG test seams: `DatabaseService.writeForTesting` runs a closure on the writer, so a test proves every write to `dict.*` fails with `SQLITE_READONLY`; `HistoryDestination.entry(for:)` is the History lookup as a static function the unit tests call.
- 2026-10-29 (QA): results on the simulators. Probe: 26 of 26 lists identical to 1.4.0 on iOS 17.5 and 26.4; with both import fixtures, the bundled rows keep 1.4.0's order in all 26. Launch to a usable Search after `-resetDatabase` (iPhone 15 Pro, iOS 17.5, timed from process start): Search on screen at 0.24 s, median of 3 (0.29 s on the first launch after install), `isReady` at 0.21 s. Data container after that launch: 164 KB (`user.sqlite` with its WAL and SHM). Cold launches on the iPad Pro 11-inch (M4) simulator, iOS 17.5, half of them with `-resetDatabase`: 30 of 30 without a crash report. Device measurements are still to do.
- 2026-10-29: #139 implementation details. The move starts just before `isReady`, not after it (Launch 5 and 6 swapped): every user-data call from the first frame then finds the move, and the unit-test host starts it on its own pool before the tests swap in theirs. The UI shows at the same moment, and the move still runs detached. Every `DatabaseService` method that reads or writes user data awaits it (History, My words, imports, `entry(for:)`, the counts); Search and `fetchMetadata` do not. `imported_sources` gets a row for each `imported_entries` source not registered yet; since #138 those are exactly the moved ones. iOS SQLite leaves the 1.x `-wal` and `-shm` after the DETACH, so the delete takes them first and `dict.sqlite` last. DEBUG seams: `LegacyMigration.failBeforeCommit`, `failBeforeDelete` and the delay seam `beforeCopy`, which runs on the writer inside the transaction.
- 2026-10-29: #139 fixtures and timing. `Scripts/make_legacy_fixtures.py` writes `legacy-1.2.0.sqlite` (the 1.1/1.2 shape), `legacy-1.3.0.sqlite` and `legacy-1.4.0.sqlite` (86 to 209 KB, byte-reproducible) next to `DictAppTests.swift`. `LegacyMigrationTests` reads them through `#filePath`, like the search probe, so the `DictAppTests` target needs no Xcode step; a unit-test run on a device would need them added. `--full PATH` writes a full-size 1.4.0 database for local timing, never committed. iPhone 15 Pro simulator, iOS 17.5: the fixtures move in 1 to 3 ms; the full-size database (137.6 MB, 418,949 rows, 2,003 imported, 100 History rows, 50 bookmarks) in 0.55 s, median of 3, delete included (the same SQL in Python on the M3 Max: 0.22 s). A launch over it took `Application Support/DictApp` from 131 MB to 620 KB. Device measurements are still to do.
- 2026-10-29 (QA): #139 edge cases, eight more `LegacyMigrationTests`. An import named like a bundled source whose words the bundle has (in another case) moves nothing and registers no source; a bookmark or History row on such a word opens the bundled entry. A bundled row that today's data lacks moves as a row of its source, so its bookmark and History row still resolve. NULL phonetic, part of speech and dates move: a missing `created_at` becomes the move's time, a missing `looked_at` stays NULL and sorts last, and a bookmark whose entry is gone is skipped. On a History conflict the newer `looked_at` wins with its source, and a tie keeps the row already there. History, My words and import writes made during the move land after it. No 1.x file starts no move; a 1.x file without user data is deleted with the marker set; a zero-byte file is kept like an unreadable one. `testMigratesLocalLegacyDatabase` on the full-size database: 0.65, 0.67 and 0.94 s, with two UI streams running.
- 2026-10-29 (QA): real upgrades on the iPhone 15 Pro simulator, iOS 17.5. A `v1.4.0` build was filled through its UI and import code: `qa_glossary.json`, `freedict-eng-spa.json` (one of its 4 words is in the bundle), 7 History words from 6 dictionaries, 5 bookmarks on bundled and imported words, Arabic off, English moved last, preferred mode on. This build was then installed over it with `simctl install`. On the first launch Search was on screen 0.23 s after the launch screen (a fresh install: 0.22 s; medians of 3, from screen recordings), and the move took 0.82 s (0.72 to 0.79 s on three repeats). `Application Support/DictApp` went from 148 MB (the 136.6 MB `dict.sqlite` and its WAL) to 188 KB, and the data container from 148 MB to 364 KB. History, Recent words, My words, the imports, the order, the toggles, the pair counts (`eng-spa` 95,320 with the named import) and preferred mode matched 1.4.0; every History row reopened its stored dictionary; the preferences file was unchanged; a relaunch moved nothing. From `v1.3.0` (6 History words, 4 bookmarks): the move took 0.43 s and the data container went from 118 MB to 344 KB, with the same checks. After 1.3.0 the launch normalisation (#92) puts `wordnet-spa-eng` next to `freedict-eng-spa`, and a 1.3.0 explicit enabled set has no Greek sources, so Greek – English is off, as after an update to 1.4.0. Killed 0.35 to 1.0 s after launch, 5 times: each kill came before the commit, and the next launch moved everything once. A committed user database next to the 1.x file (a kill between commit and delete) was only deleted. Device measurements are still to do.
- 2026-10-29 (QA): #139 regression, one suite per run with the app uninstalled in between: 244 unit tests (1 local-only skip) and the 20 UI suites plus the 2 template suites on all four simulators. The iPhones passed at once. On the iPads 8 suites failed their first test (M4: DictionaryInfo, DictionaryOrderRefresh, GreekDictionary, SearchFlow; M5: BookmarkFlow, HistoryFlow, SearchFlow, SearchHighlight) and passed on rerun; 2 more M5 runs never started (the simulator refused to launch the test runner). Cause, from the simulator log: an xcodebuild install hard-links the bundle from a staging folder and removes that link seconds later, here after the app had attached `seed.sqlite`. iOS SQLite then logs "vnode unlinked while in use" and invalidates the file, and every `dict.*` read that misses the page cache fails with `disk I/O error` until the pool is reopened. A unit-test probe reproduced it on iOS 17.5 (a second link removed under an attached read-only file; a new pool reads the file). `simctl install` does not hard-link. Not caused by #139; whether a device install or update can do the same is an open question for kyukhin, since the app reads the bundled file in place (#138).
- 2026-10-29: #140 implementation details. `Scripts/inputs.json` maps each input's path in the cache to its immutable URL and sha256, and `Scripts/inputs.py` downloads and verifies it (stdlib only; `requests` is gone). The pins are the inputs of the 1.4.0 seed: `nltk_data` commit `e2e0798` (the last change to `wordnet.zip` and `omw-1.4.zip`; both byte-identical to the zips that built the seed), OpenRussian `Badestrand/russian-dictionary` commit `50e210c` (its `master` since 2021), and the FreeDict releases eng-spa and ell-eng 2025.11.23 and eng-ell 0.1.1. NLTK reads only the pinned zips, never `~/nltk_data` or `nltk.download()`. `Scripts/requirements.txt` pins NLTK 3.9.4 and defusedxml 0.7.1, because NLTK's reader shapes the WordNet rows. `entries` keeps `AUTOINCREMENT`, so a dropped repeated headword uses up an id as in the seed and the ids stay the seed's. `--cache-dir` replaces the `--skip-*` and `--limit` flags. The FTS `integrity-check` runs with `rank = 1`, so it also compares the index with `entries`. `DictMetadata` gets no language fields until #208 reads them. The `seed.json` fallback was already gone.
- 2026-10-29: #140 measured (Python 3.14.0, SQLite 3.51.2, on the Mac). The rebuilt file has the seed's 416,946 rows with equal ids, words, keys, definitions, phonetics and parts of speech in all nine sources, the same `dict_metadata` apart from `built_at` and the languages, and byte-identical FTS shadow tables. Rows dropped as repeated headwords: openrussian 321, freedict-eng-spa 5,312, wordnet-spa-eng 310, the others 0. Size 126,050,304 bytes (`dbstat`: `entries` with its index 85.3 MB, `entries_fts` 40.7 MB, the rest 57 KB). Three builds, one of them `--verify`, gave sha256 `14dcb331…61c6ff5`. A build takes about 23 s with the inputs cached.
- 2026-10-29 (QA): #140 tests. `DictionaryFileTests` gets `testDictionaryFileStructure` (no triggers or `ANALYZE`, the unique key index, the `entries_fts` definition, ids below 2^40), `testSetupFailsWithoutAReadableDictionaryFile` (a missing file fails setup with `SQLITE_CANTOPEN` and nothing is created at its path; a Git LFS pointer fails with `SQLITE_NOTADB`) and `testDictionaryFileIsNeverCopied` (checked to fail with a copy of the file planted in Application Support; a 1.x `dict.sqlite` is left to #139). The UI suite `FreshInstallTests` launches with `-resetDatabase` and `-resetData`, then `dog`, `дом`, `casa`, `كتاب` and `γραφω` find rows from all nine sources; the result sort mode survives `-resetData`, so the test scrolls to a row rather than relying on its place.
- 2026-10-29 (QA): #140 results. A fresh venv from `Scripts/requirements.txt` and an empty cache downloaded 65.2 MB (the 9 pinned files) and built the file in 30 s (`--verify` with the inputs cached: 20 s), byte-identical to the committed file (sha256 `14dcb331…61c6ff5`); Python 3.13.9 gives the same file. A tampered cache file is downloaded again, and a wrong pin or an unpinned input fails the build. Fresh install on the iPhone 15 Pro simulator, iOS 17.5 (uninstall, install, first launch, timed from process start): Search on screen at 0.27 s, median of 3 (0.51 s on the first install), `isReady` at 0.23 s, no progress bar; `FreshInstallTests` sees each query's results 1.3 to 1.7 s after typing (XCUITest polling included) on all four simulators. Installed: app bundle 136,240 KB (Debug build; `dictionaries.sqlite` 126,050,304 bytes, no `seed.sqlite` or `Schema.sql`) plus a 164 KB data container, against 1.4.0's bundle with the 134.9 MB seed plus the ~138 MB unpacked copy. Regression on the four simulators: 230 unit tests, 94 UI tests on iPhone and 96 on iPad, plus the template and launch tests, all green. Device measurements are still to do.
- 2026-10-29: The invalidated-file risk found in #139 QA becomes #213 (kyukhin): the app reopens the dictionary file once after a disk I/O error. The design comes into this spec before the code.
- 2026-10-30: #141 registers the first static step, `build_forms.py`, and bumps `user_version` and `DictionaryFile.formatVersion` to 2. An `inputs.json` entry may pin a committed file instead of a URL (keyed by its repository path, no `url`), for a source that keeps no old versions online; `inputs.committed()` checks its sha256 and never downloads. Details in [0136-word-forms.md](0136-word-forms.md).
- 2026-10-30: #213 design. On `SQLITE_IOERR` the app recycles the pool's connections to the dictionary file (readers through GRDB's `invalidateReadOnlyConnections`, `dict` re-attached on the writer) and runs the failed call once more; concurrent failures reopen once. Added a Behaviour row, a Decision, the Design section "Invalidated dictionary file", the unit-test reproduction, four test plan rows (including the TestFlight device check, which also takes #140's size measurement) and three open questions. Spec changed: connection handling is architecture, so the spec is back to Draft, and no #213 code starts before kyukhin approves it.
- 2026-10-30: kyukhin answered the three #213 questions (new pool allowed without review, no retry for the 1.x move, the retry stays); they moved to Decisions.
- 2026-10-30: kyukhin approved the #213 change; the spec is Approved again.
- 2026-10-30: CodeRabbit review: a write retried after an I/O error could run twice if the error came at `COMMIT`. kyukhin narrowed the retry to reads and the import; a failed `COMMIT` is never retried.
- 2026-10-30: #213 implementation details. Recycled connections recover, so the reopen keeps the pool. On the iPhone 15 Pro simulator, iOS 17.5, a new reader and the re-attached writer read the file while the connections opened before the removal still fail; the failure is Apple's `SQLITE_IOERR_VNODE` (6922) and starts at once. The writer's re-attach is queued with GRDB's synchronous `asyncWriteWithoutTransaction`, not the `async` `writeWithoutTransaction`: GRDB's `async` methods run off the actor (Swift 5 mode), so another call could queue its retried write before the re-attach. The reopen therefore never suspends, and its log line is written on the writer. `DatabaseService.dictionaryURI(_:)` builds the URI for `setup` and the tests.
- 2026-10-30: #213 tests. In step 5 the control connection keeps no `dict` page cache instead of calling `sqlite3_db_release_memory`, which on iOS 17.5 leaves the pages of an immutable file cached: the default 128-page cache holds the whole test file, so the control read never failed. The results before step 4 come from a pool of their own, opened before step 2, so the test's pool caches nothing else. `testConcurrentFailuresReopenOnce` opens several readers in step 2. Checked by breaking the code: without the generation check its 8 searches reopened 6 times, and without the re-attach the import fails.
- 2026-10-30 (QA): #213 tests. Four more `DictionaryReopenTests`: a second invalidation after a recovery reopens once more, and the writer, attached again, serves an import's key check; after a failed re-attach two imports fail with "no such table: dict.entries" and reopen nothing more, while My words and History still write; a reopen logs one line, "Reopened the dictionary file after SQLite error 6922 in 0 ms", without the query (read back through `OSLogStore`, 3 to 8 s on the simulator); and the `BundledDictionary` retry. Checked by breaking the code: a reopen allowed once per pool fails the second-invalidation test, and a write retried after any error fails the failed-re-attach test. Tests that read the bundled file directly (the seed, FreeDict, Greek and file-format tests, `TestDictionary.make`) now go through `BundledDictionary`, a new read-only connection per read, run once more after `SQLITE_IOERR`; the two file-format tests read first and assert after, because an `XCTAssert` inside the read would swallow the error. The invalidation reproduces on iOS 26.4 as on 17.5 (error 6922 on both), so no reopen test skips.
- 2026-10-30 (QA): #213 results, one `xcodebuild` run per suite with the app uninstalled before it. Unit: 256 tests (1 local-only skip) green on all four simulators. UI: the 21 suites and the 2 template suites, 159 tests per simulator (94 suite tests, the template test, 64 launch-test runs; `iPadSpecificTests` skips its 2 on iPhone), green on all four. On both iPads every suite passed its first test, and the 7 suites that failed it in #139 QA passed 3 more runs each (21 runs, 129 tests per iPad, no failure); the iPad M5 lost its testmanagerd socket once (12 runs started no test) and passed after a reboot. None of these runs invalidated the file (no "vnode unlinked" line for it). Measured with the file's link count: an install over an installed app (`xcodebuild` or `simctl`) hard-links the old bundle's unchanged files, and containermanagerd keeps the old bundle in its `Dead` folder until it next deletes a container (a `simctl uninstall` emptied it within a second; no install did within 60 s); a fresh install after an uninstall shares no file. So this recipe cannot reproduce the #139 failures, and the staging link "removed a few seconds later" (Cause) was not seen. In the app instead: an update install, then the `Dead` link removed once the app held the file on its writer and a reader, as that clean-up does. On the iPhone 15 Pro (17.5) and both iPads, SQLite logged "vnode unlinked while in use" for both descriptors, the next search failed with error 6922, the reopen line followed within 1 ms, results were on screen 1.3 to 1.6 s after it (XCUITest polling included), and the run passed: `testSearchWithMultipleTerms`, and on the iPad M4 the whole `SearchFlowTests`, invalidated during its first test.
- 2026-10-30: #213 retry narrowed, as decided. Reads go through `read`, the import's write through `dictionaryWrite`; History and My words writes, and `clearEntries` (the UI-test hook that removes an import), call `pool.write` directly. GRDB 6.29.3 reports a failed `COMMIT` as a `DatabaseError` whose `sql` is "COMMIT TRANSACTION" (`commit()` runs that statement, and `inTransaction` rethrows its error), so neither helper reopens or retries after an I/O error with that `sql`. `testUserDataWritesAreNotRetried` needs no app seam: a TEMP trigger on the writer calls a function that throws `SQLITE_IOERR_WRITE` inside SQLite, and a real failed `COMMIT` comes from invalidating the user database's WAL as the file is (a hard link removed), then emptying it with a checkpoint. Checked by breaking the code: History and My words writes through the retrying helper ran twice and reopened, and a retried `COMMIT` inserted twice.
- 2026-10-30: #213 Cause corrected from QA's measurements (spec changed). Only an install over an installed app (`xcodebuild` or `simctl install`) hard-links the old bundle's unchanged files; a fresh install after an uninstall shares nothing. containermanagerd keeps the old bundle in its `Dead` folder until it next deletes a container (a `simctl uninstall` emptied it within a second; no install did within 60 s). No staging link removed a few seconds after an install was seen, and `simctl install` does hard-link. The iPad UI row now exercises the fix with an update install, and the device check deletes another app after the update.
- 2026-10-30 (QA): #213 narrowed retry re-checked on two new simulators (iPhone 15 Pro, iOS 17.5; iPhone 17, iOS 26.4): 257 unit tests green on both (1 local-only skip), and `DictionaryReopenTests` 45 of 45 in 5 iterations on each. Two more measurements behind the Cause and the device check: a `simctl install` over the installed app hard-links the file (link count 2, same inode), and uninstalling another app (the UI test runner) empties the `Dead` folder within a second. On iOS 26.4, with the app running after such an update, that uninstall alone made SQLite log "vnode unlinked while in use" for the writer's and a reader's descriptors.
- 2026-10-31: #213 rebased onto #141. 264 unit tests (2 skips) on a newly created iPhone 15 Pro simulator, iOS 17.5. `testUserDataWritesAreNotRetried` skipped its user-WAL part in the first 6 runs after the simulator was created (the WAL stayed readable for 10 s), then passed 6 of 6; the head before the rebase passed 7 of 7 on the same simulator.
- 2026-10-31: #216 updates NLTK from 3.9.4 to 3.10.4, which fixes its Dependabot advisories. NLTK 3.10's `nltk.corpus.wordnet` reads `omw-2.0`, which is not pinned, so the builders take their reader from `inputs.wordnet()`: WordNet on the pinned `wordnet.zip` and `omw-1.4.zip`, defined as in NLTK 3.9, one instance per build. No input changed. 3.10 runs the reader's regexes through the `regex` package, so `requirements.txt` pins it too (2026.9.29). NLTK 3.10 also refuses data that another account can write to, so `use_nltk_data` drops the group and world write bits on the NLTK cache (a umask of 002 sets them on every download); with a group-writable cache the build failed before and is byte-identical after. `--verify` gives the committed sha256 `b3c7fefc…a4f99` and an unchanged `forms-qa.md` with the inputs cached, under `PYTHONHASHSEED=7` and from an empty cache (Python 3.14.0, SQLite 3.51.2). A build with the inputs cached takes 41 s (40 s with 3.9.4).
- 2026-10-31: #216 review: the WordNet reader and the Greek license read the corpora through `corpora/<name>.zip/...` paths, since a plain `corpora/<name>` path prefers an extracted copy that no pin covers, and `use_nltk_data` refuses a symlink in the NLTK cache. `--verify` from a group-writable cache holding tampered extracted copies, under umask 002, gives the committed sha256.
- 2026-11-02: #143 registers the second static step, `build_morphy.py` (WordNet's exception lists and single-word lemmas, read inside the pinned `wordnet.zip`), and adds `form_link` to the forms step; `user_version` and `DictionaryFile.formatVersion` go to 3. The file is 151,674,880 bytes, SHA-256 `24a1494d…14301d77`; `--verify` gives it byte for byte, also under `PYTHONHASHSEED=7` and after rebasing onto #144. Details in [0136-word-forms.md](0136-word-forms.md).
- 2026-11-03 (QA, kyukhin): device check of the first 2.0 TestFlight build, 2.0.0 (6) from `v2.0.0-alpha.1`, on an iPhone 16 Pro Max with Console.app streaming `DictApp`. (a) Update over App Store 1.4.1 (5): LibreDict opened 5 s after the install, and Binance was deleted from the Mac 6 s later while kyukhin searched every 2 s for about 40 s. (b) Fresh install, then the same search. Neither run logged "vnode unlinked while in use", the reopen line or any SQLite error; every search returned results and nothing crashed. Search was usable within 1.4 s of the fresh launch (keyboard up, tap included). History and My words came through the update. iPhone Storage after (b): App 158.3 MB (the dictionary file is 151.7 MB), Documents & Data 496 KB; right after (a) it showed 115.9 MB and 963 KB, the app figure likely not yet recounted.
- 2026-11-04: #237 (0237, Draft): the bundled file becomes English only; the other languages, the Greek forms and the word lists are packs, attached read-only under fixed names, with an empty stub for a missing pack and the catalog in the bundle (format 4); the 1.x move decides pack sources by row count. Marked in Behaviour, Decisions, Files, Connection layout, Dictionary file, Adding static data, Build, 1.x migration, Launch, Targets and the test plan. Spec changed: storage and module boundaries, so the spec is back to Draft until kyukhin reviews 0237.
- 2026-11-04: the `my_words` row follows kyukhin's decision of 2026-11-03: E4 enrols a language's My words when the user chooses to learn it; the 1.x move and E4's migration enrol nothing. E3 keeps the table as the My words list.
- 2026-11-04: The #237 change approved by kyukhin.
- 2026-11-05: Review fix: the format-4 catalog list names `catalog_pair`, as 0237 does.
- 2026-11-05: Review fix: the fresh-install target and its test cover English and the installed packs under #237.
- 2026-11-06: #240 registers `build_wordlists`, `build_examples` and `build_grammar` in `STEPS`, their tables empty, in format 4. The bundle is 56.2 MB, the four language packs 101.2 MB installed (0237).
- 2026-11-08: #180: Credits does not read `data_source`; its lines are in the app, and `CreditsTests` checks that every row of the bundle and the packs has one.
- 2026-12-07 (#396, approved by kyukhin on 2026-12-07): the FreeDict Greek–English build drops the Old English "ærra geola" from Δεκέμβριος. A rule for one entry in `build_greek.py` does it. A gate fails the build if the gloss comes back (Build). The PR cuts the Greek pack again once, together with #386 (0130, 0237). S, 0.5 day.
- 2026-12-07 (#396, as built): `parse_tei` takes the table as `dropped` and fails the build when a listed translation is not in its entry. `build_greek.py` fails it when a `freedict-ell-eng` definition still holds one. Δεκέμβριος reads `**proper noun**` and `1. December` in `ell-e1bbbc5e07b3` (0237), and "geola" finds nothing. The unit test is in `DictAppTests`, next to `testSeedFreeDictKeepsEveryTranslation`, and not in `DictionaryInfoDetailTests` (Test plan).
