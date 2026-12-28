# Trainer by sentences

> Status: Approved by kyukhin on 2026-12-19, with Open questions 1 to 3 resolved. Epic: none (milestone v2.2.0). The file takes the number of its first ticket. Tickets: #408, #413, #432, #442, #443, #472. Updated: 2026-12-28

Read [0000](0000-overview.md), [0131](0131-learning.md), [0132](0132-conjugation-drill.md), [0130](0130-word-lists.md) and the example sections of [0134](0134-example-sentences.md) first. "Measured" numbers come from the packs `ell-9c720f2666bb` and `eng-lists-3a7a91d8cc9d` of master `803efcf` (2026-12-19).

## Why

The v2.2.0 goal (kyukhin, 2026-12-19): "a trainer that teaches with real sentences. The learner fills a gap with a word or a form, writes a sentence from dictation, and gets gentle help with a typed answer." The packs already hold the sentences (0134): up to 5 examples per Greek word and per English list word, and one per drill cell. The rules are language-neutral: a language with examples and a system voice gets every trainer.

## Behaviour

### The gap (shared by #413 and #432)

- A gap replaces the highlighted form of an example (0134: `form_start`, `form_length`). The gap mark is four low lines, `____`, in the secondary colour. Its width is the same for every answer, so it gives no hint.
- The characters next to the form stay: an apostrophe, a hyphen, punctuation.
- A word example gives a gap only when all these conditions are true. Measured, the rows that each condition removes:

  | Condition | Greek | English |
  |---|---|---|
  | The span is not empty and is inside the text | 0 | 0 |
  | No apostrophe follows the span (an elided form: the Θ of "Θ' αγοράσω μία.") | 60 | 14 |
  | No hyphen touches the span (a part of a word: "eight-acre") | 14 | 205 |
  | The form does not occur again in the sentence, case and accents ignored | 55 | 98 |

- A drill cell gives a gap only when:
  - its span holds exactly the words of the form that the sentence shows (#389), case ignored
  - the form occurs once in the sentence.

  A clitic or μη(ν) between the words (θα σ' αγαπούμε) blocks the gap. Then the drill asks the cell as today. Measured: 1,811 of the 27,470 cell rows.
- The answer is the form as the sentence spells it. An option shows it with a lowercase first letter, unless the word in learning starts with a capital.
- VoiceOver reads the sentence as one element, with the word "blank" at the gap. The Greek or English words keep their own voice.

### Typed answers (#442, for every typed question)

The checker grades a typed answer in the steps below. Case, punctuation and apostrophes do not count, in the expected answer and in the typed one (`normalize`, 0131). This is the rule of Dictation, so it holds in Production, the drill and Sentences (kyukhin, 2026-12-28, #472). Accepted forms: the term and its other forms in Production (0131), every form of the asked cell in the drill, the sentence's form in Sentences. Dictation grades each word.

| Step | When | Result |
|---|---|---|
| 1 | The answer is empty | Wrong |
| 2 | Equal to an accepted form after `normalize` (0131) | Right |
| 3 | Equal only after `fold` (accents removed) | Strict: wrong, "Mind the accent". Lenient: `accent`, which counts as right |
| 4 | First try only. After `fold`, the answer has one letter changed, missing or extra, or two neighbour letters swapped (a digit, sign or space is no letter). The accepted form has 5 or more letters. No differing word of the answer is a real word | Slip: "Almost", one more try |
| 5 | Anything else | Wrong |

- **A real word** is a key of `form_lookup` (Greek), a dictionary headword, a list term, or an English word with a WordNet lemma (morphy, #143). Headwords match by the fold of the answer's word: camion finds camión, легкий finds лёгкий, and a tatweel is no letter. So "goes" for go and γράφε for γράφω are wrong: another form is never a slip. A failed read counts the word as real: the answer is wrong.
- **Almost.** No sound plays. A warning haptic plays with Haptics on. A bar reads "Almost. Check the marked letters and try once more." It shows the typed answer with the differing places marked, not the right letters. The field keeps the text. Check and "Don't know" stay, and Continue does not show. At accessibility sizes, "Almost" shows inline under the field, and the typed line scrolls into view.
- **The second try** follows steps 1, 2, 3 and 5. A right or accent answer leaves the card on its rung: it does not move (kyukhin, 2026-12-11). A wrong answer or "Don't know" is wrong, as today. The log gets one row for the question: the final outcome, and the time to the final answer. Check and "Don't know" run one at a time. The typed line shows the submitted text.
- **The typed line.** After a wrong or accent answer, and in the Almost bar, the bar shows "You typed: beautifull". The diff compares the answer with the nearest accepted form after `normalize`, so an accent counts as a letter. A mark is never colour alone:

  | Difference | Mark, also in red |
  |---|---|
  | A changed letter | Underlined |
  | An extra letter | Struck through |
  | A missing letter | A low line `_` at its place |

  VoiceOver reads "You typed: beautifull. 1 letter differs."
- **Type the right answer** is a setting, off by default (kyukhin, 2026-12-11). With it on, a wrong typed answer or "Don't know" shows a field under the right answer: "Type the right answer once to go on." Continue shows when the text is right by the answer mode. This step writes no log row and plays no sound. The close button always works. Dictation has no such step.

### #408: typed answers in the drill

- The drill reads the answer mode (0131). With Strict accents or Lenient, every drill question shows a field instead of the four options: the classic question and the gap question. New cards get a field too. With Multiple choice, the options show as today.
- The field reads "Type the form". Every form of the asked cell is right (γράφτηκα and γράφηκα). The bar's right answer is the form that the example shows (#389), else the first form. A right answer in another form of the cell shows "Right!" and "Right answer: …" under it, as another gender does (#337).
- "Don't know" is wrong. A typed answer has no "You chose" line.
- The tense table, the example, Rule and the spoken verb stay as today. Cards do not change. The log rows get the exercise `conjugation_typed`.
- Practise on Definition and Practise on a grammar topic follow the same mode.

### #413: the form in a sentence

- **When.** The drill asks a gap question when all these conditions are true:
  - the card has an answer and is on rung 1 or higher
  - the cell's sentence gives a gap (above)
  - the sentence has a translation by learning's rule (0134, "Translation in learning").

  Otherwise the drill asks the cell as today. So a new card starts with the tense line, and the gap comes after the learner met the form.
- **The question**, as #413 writes it: "Χθες ___ (γράφω) ένα γράμμα." It shows the sentence with the gap, the verb's citation in brackets after the gap, and the translation under it.
- **Hidden until the answer**: the tense line, ⓘ, the person, and the "passive" and "irregular" notes. The learner finds the tense and the person in the context.
- **The asked form** is the form that the sentence shows (#389): βαριόμουνα when the sentence shows βαριόμουνα.
- **Options**: as today (0132). With the tense hidden, two kinds of forms can also fit the translation. The options leave them out (kyukhin, 2026-12-19, Open question 1):
  - the form of the twin cell: the same verb, voice and person in the other aspect of the tense (0134, #390). The twins are the imperfect and the aorist, and the two forms of the future, the subjunctive and the imperative.
  - with an English translation, the other "you": εσύ for εσείς, and the reverse.

  With fewer than three other forms, the drill asks the cell as today.
- The field replaces the options per #408.
- **After the answer**: the sentence stays with its gap, and the tense line with ⓘ, the person and the notes show under it. The bar shows the tense table and the full sentence with the form highlighted, its translation and its byline (#364). Rule stays.
- The run speaks the verb as today. VoiceOver reads the sentence with "blank", then the citation.
- Cards and the log stay as today, with the exercise `conjugation_gap` or `conjugation_gap_typed`.

### #432: the Sentences trainer

- **The row.** "Sentences" is a row in Trainers, after Match the pairs. It shows for a language with examples: Greek and English today. While nothing is in learning, it does not open, like the other trainers.
- **The words.** A run asks 10 words of the tab's language, each word once. It asks only words with an answer, never a new word: a gap needs a word that the learner met. Due production cards come first (the earliest due day), then practice (the lowest rung, then the oldest answer). The run skips a word without a usable example and reads further. With no word, the run shows "Nothing to practise right now".
- **The sentence** is one of the word's examples (up to 5) that gives a gap and has a hint line. The order:
  1. the sentences whose other words are all more frequent than the asked word (`word_rank`), in the build's order
  2. the other sentences, in the build's order.

  Measured: this order puts another sentence first for 678 Greek and 1,724 English words. The run does not take the sentence of the word's last Sentences answer while another one is usable.
- **The hint line** under the sentence is its translation by learning's rule (0134). In a pair whose via is the sentence's language (English via English), it is the word's meaning, as Production shows it. The trainer never uses a sentence without a hint line (kyukhin, 2026-12-10).
- **The answer** follows Production's rule (0131). A card on rung 0 gets options. A card on rung 1 or higher gets a field, unless the mode is Multiple choice.
  - The options are the right form and three forms from the first examples of other words in learning. Forms of words with the same part of speech come first.
  - No two options fold alike. No other option is a form from the asked word's examples.
  - With fewer than three forms, the question shows what there is. With none, it shows a field.
- **After the answer**, the bar shows the result and the full sentence with the form highlighted, its translation and its byline.
- **The card**: each answer goes into the log on the word's production card and counts toward the daily goal. The card does not move, right or wrong (kyukhin, 2026-12-19, Open question 2). The run does not ask a wrong word again.
- The run speaks nothing as a question appears. The summary is E4's.
- **Measured**, list words with a usable example: Greek via English 2,819 of 4,742. English via Spanish 6,895, via Greek 2,866, via English 7,473, of 8,632.

### #443: the Dictation trainer

- **The row.** "Dictation" is a row in Trainers, after Sentences. It shows for a language with examples when the device has its voice (`SpeechService.hasVoice`). While nothing is in learning, it does not open.
- **The sentences.** A run has 10 sentences, each of another word. The words have answers: due recognition cards come first, then practice. For each word, the run takes the first usable sentence in the Sentences order. It skips the sentence of the word's last Dictation answer while another one is usable, and a sentence already in the run. A usable sentence:
  - has 3 to 8 words (a word holds a letter)
  - has no digit
  - in Greek, has no apostrophe after a letter (an elision: απ'τον).

  Measured, list words with a usable sentence: Greek 2,584 of 4,742. English 7,187 of 8,632: 6,381 with a Spanish translation, 2,494 with a Greek one.
- **The screen** has Replay, Slower, a field "Type what you hear", Check and "Don't know". The text stays hidden until the answer.
- **The voice.** The sentence plays as the question appears, at 0.85 times the voice's default rate. Replay plays it again at that rate, and Slower at 0.6 times. With VoiceOver running, the sentence plays only on Replay, so it never talks over VoiceOver. Speak words does not apply. The system voices are on the device, so the trainer works offline.
- **Grading, word by word.** Words split at spaces and hyphens. Case, punctuation and apostrophes do not count (`normalize`, 0131, the same rule as the other typed answers), and a final σ counts as in 0131. The grader aligns the typed words with the sentence words by the fewest changes. Each sentence word takes steps 2 to 4 of the typed answers. It is right, accent, slip, wrong or missing. A typed word with no partner is extra.
  - Right: every word is right. Accent: every other word is accent (Lenient). Wrong: anything else. Multiple choice grades as Lenient, as the checker does today.
  - On the first try, the bar can read "Almost", with the slip words marked. That happens when every word that is not right is a slip or (Lenient) an accent word, and no word is missing or extra. At least one is a slip. The learner then gets one more try for the whole sentence.
- **After the answer** the sentence shows. Each wrong, missing or slip word is bold, underlined and red. An accent word has a dotted underline. "You typed: …" shows under it, with extra words struck through. Then come the translation by learning's rule, when there is one, and the byline. Replay stays, Slower goes. VoiceOver reads the sentence, then "Words to check: …". "Don't know" shows the sentence with no marks, no "You typed" line and no "Words to check".
- **The log** gets one row per sentence, on the word's recognition card, with the exercise `dictation`. It counts toward the daily goal. No card moves. A wrong sentence does not tell which word was wrong. So mistakes practice, the hardest words, the accuracy by direction and a word's error count skip dictation rows.
- Sounds, haptics and the summary are as in the other runs. The silent switch mutes Dictation, as all learning audio. The screen shows "No sound? Check the volume and the silent switch." (kyukhin, 2026-12-19, Open question 3).

### iPhone, iPad, Arabic, VoiceOver, Dynamic Type

- The new screens use E4's run shell, with the close button and the progress bar. On iPad and in landscape, the column is at most 600 pt wide.
- Every line wraps with Dynamic Type. The bar scrolls when its sentence and table do not fit (0132).
- Arabic mirrors the screens. A Greek or English sentence keeps left to right (FSI…PDI). Composed lines start with U+200F (#119).

### Decisions

- 2026-12-03 (kyukhin, #408): the drill's typed answers follow the answer mode. Every form of the cell is right.
- 2026-12-04 (kyukhin, #413): the gap hides the tense line until the answer. A cell without a sentence stays as today.
- 2026-12-10 (kyukhin, #432): the trainer uses no sentence without a translation in the via.
- 2026-12-11 (kyukhin, #442): a right second try after a slip keeps the card on its rung. Retyping is a setting, off by default.
- 2026-12-11 (kyukhin, #443): system voices only. Real-voice recordings stay postponed. No voice, no trainer.
- 2026-12-19 (kyukhin): the v2.2.0 goal (Why).
- 2026-12-19 (kyukhin, Open question 1): the gap hides the tense. The options leave out the twin cell and, with an English translation, the other "you".
- 2026-12-19 (kyukhin, Open question 2): a Sentences answer goes on the production card, which does not move.
- 2026-12-19 (kyukhin, Open question 3): the silent switch mutes Dictation. A hint names the switch.
- 2026-12-28 (kyukhin, #443): a Lenient accent word does not block Almost. "Don't know" shows no marks. Slower hides after the answer.

Choices of this spec, for review:
- a gap only from rung 1, with no setting (#413 left it to the spec)
- every drill question typed, new cards too
- no new word in Sentences and Dictation
- Dictation: 3 to 8 words, no card moves
- Almost marks places, never letters
- the order from `word_rank` at run time, with no pack change

### Out of scope

Real-voice recordings. Speaking a sentence aloud outside Dictation. Sentences for Russian, Spanish and Arabic (no examples). A second try in a choice question. Expanding an elision or a contraction in Dictation (I'm for "I am"). A model review of the drill sentences (Open question 1).

## Design

### Data

No new pack, format, table, column or migration. The app reads:

| Data | Where | For |
|---|---|---|
| Word examples (Tatoeba): `example_word` rows without `\|`, `example_sentence`, `example_translation` | `ell`, `eng-lists` | Sentences, Dictation |
| Drill cell rows (`<verb>\|<facet>\|<person>`): Tatoeba, and the `ell.tsv` and corpus rows that passed their check (0134) | `ell` | The drill's gap |
| `word_rank` | `ell`, `eng-lists` | The sentence order |
| `form_lookup`, `entries.word_normalized`, `wordlist_item.term` | The bundle and the packs | Real words |
| `morphy_exception`, `morphy_lemma` | The bundle | English real words |
| `learn_review.detail` | `user.sqlite` | A word's last sentence |

### The answer log

- `ExerciseKind` gains `conjugation_typed`, `conjugation_gap`, `conjugation_gap_typed`, `gap_choice`, `gap_typed` and `dictation`. Drill rows keep the person in `detail`. Sentences and Dictation rows put the sentence id there.
- **A held answer** (`AnswerRecord.holdsCard`): `recordAnswer` keeps the card's `step` and `due_day`, sets `last_day` to today and writes `step_after` = `step_before`. The slip's second try (when right), Sentences and Dictation use it.
- `mistakeCards`, `directionAccuracy`, `hardestWords` and `errorCount` add `exercise <> 'dictation'` (0131, 0166).

### Pure code (`Models/Learning.swift`)

| Type | Does | Ticket |
|---|---|---|
| `TypedDiff` | `marks(typed:expected:)`: an optimal string alignment (same, changed, extra, missing). `nearest(_:among:)`: the form with the fewest changes. `line(typed:forms:lang:)`: the typed line | #442 |
| `SlipRule` | `candidate(_:forms:lang:)`: step 4 without the read. It gives the nearest form and the words to check | #442 |
| `AnswerChecker.grade` | Gains `isFirstTry`. Step 4 sets `TypedGrade.slip`. `acceptedForms`: the forms for the typed line | #442 |
| `SentenceGap` | `word(_:)`, `cell(_:shownForm:)`, the answer, the text around the gap, the VoiceOver text | #413 |
| `ConjugationTense.twin` | A port of `TWIN_TENSES` (`build_examples.py`), both ways | #413 |
| `ConjugationQuestionBuilder.build(…, excluding:)` | Leaves out the forms of the given slots | #413 |
| `DrillItem.step`, `DrillGapRule.asksGap` | The card's rung at planning, and the rule of "When" | #413 |
| `GapOptions.pick(answer:word:candidates:forbidden:count:rng:)` | The Sentences options | #432 |
| `SentenceOrder.order(_:askedRank:ranks:lastShown:)` | The order and the rotation | #432 |
| `DictationGrader.grade(_:sentence:lang:mode:isFirstTry:)`, `dontKnow(sentence:lang:mode:)` | The alignment, the marks, the outcome | #443 |
| `DictationSentence.isUsable(_:lang:)`, `DictationSpeech.rate(slower:)` | The sentence rule. 0.85 or 0.6 times `AVSpeechUtteranceDefaultSpeechRate` | #443 |

`Question` gains `gap: SentenceGap?`, `hint` and `example`. `ConjugationQuestion` gains `gap` and `input`.

### Store (`Services/DatabaseService.swift`)

| Method | Read | Ticket |
|---|---|---|
| `knownWords(_:lang:) -> Set<String>` | The words that are real words: `form_lookup`, headwords (sources with `from_lang` = the language), list terms, morphy. One read per slip candidate | #442 |
| `wordRanks(lang:keys:) -> [String: Int]` | `word_rank` by its primary key, one read per page | #432 |
| `answeredWords(lang:words:) -> Set<WordKey>` | Words with an answer | #432 |
| `lastSentences(lang:words:exercises:) -> [WordKey: Int64]` | The newest `detail` per word, on `learn_review_word` | #432 |
| `exampleForms(lang:words:) -> [WordKey: String]` | The form of each word's first example (`ord` 1), one read per run | #432 |

The runs read examples with `examples(for keys:limit:)`, in pages of 50 words, until they have 10 usable words.

### Runs and views

- `ExerciseRunViewModel` (`LearnViewModel.swift`) gains the Almost state (`almost`), the retype state (`retyped`, `requiresRetype`, `canContinue`) and `Run.sentences`. `FeedbackBar` shows the typed line and the retype field. Continue, also on the example sheet, waits for the field. That run plans with `SessionPlanner.trainer(kind: .production, …)` without new words, reads the examples and builds gap questions. It shows no Example button and does not requeue a wrong answer.
- `ConjugationRunViewModel` gains `typed`, `check()`, `dontKnow()`, Almost and retype. `show()` reads the cell's example first, then applies the gap rule, then builds the question with the left-out slots.
- `DictationRunViewModel`, a new class in `LearnViewModel.swift`: the plan, the speech, the grade, the log.
- `ExerciseView.swift`: `ProductionTypedQuestion` keeps the field (#408 moves it into a shared `TypedAnswerField`), `AlmostBar`, `AlmostInline`, `TypedDiffLine`, `RetypeField`, `GapSentenceView`, `GapQuestionView`, the gap and typed modes of `ConjugationQuestionView`, `DictationRunView`.
- `LearnView.swift`: the two rows. `LearnViewModel.showsSentences`: the language has an examples schema (`DictionarySchemas.examplesSchema(for:)`). `showsDictation`: also a voice.
- `FeedbackPlayer.slipHaptic()`: `.warning`.
- Layering: SQL stays in `DatabaseService`. Grading, gaps, options, the order and the rate are pure. Views render what the view models give.

### Speech

`SpeechTarget` gains `rate`, the default rate unless set, and `speakWord` passes it to the utterance. Dictation speaks through a `WordSpeechSink`, so tests and `-muteSounds` stay silent. `questionWord` speaks the verb for every drill exercise, and nothing for `gap_*` and `dictation`. The session stays `.ambient` (Open question 3).

### Settings

`learning_retype` (`1`, `0`, absent = off), accessor `learningRetype`. Its row "Type the right answer after a mistake" sits under Typed answers in Settings → Learning while the mode is not Multiple choice. `-resetData` clears it.

### Identifiers

| Element | Identifier |
|---|---|
| Learn home | `learn_trainer_sentences`, `learn_trainer_dictation` |
| Gap | `gap_sentence` (label: the sentence with "blank", then the citation. Value: the verb spoken), `gap_hint` |
| Typed | `exercise_answer_field`, `exercise_check`, `exercise_dont_know` (also in the drill and Dictation), `exercise_almost`, `exercise_typed_diff`, `exercise_retype_field` |
| Dictation | `dictation_replay`, `dictation_slower`, `dictation_result` (value: the number of words to check), `dictation_translation` |
| Settings | `settings_learning_retype` |
| DEBUG | `exercise_expected` (label: the expected answer, only with `-learningAnswerHints`) |

DEBUG `-drillGaps` asks a gap for every drill item whose cell gives one and has a translation, on any rung.

### Strings

15 new keys, each in en, ru, es, ar and el. Composed Arabic values start with U+200F. `exercise.diff.count` has plural variants.

| Key | en |
|---|---|
| `learn.trainer.sentences`, `learn.trainer.dictation` | Sentences · Dictation |
| `exercise.gap.title` | Fill the gap |
| `exercise.gap.blank` | blank |
| `exercise.typeForm` | Type the form |
| `exercise.almost` | Almost. Check the marked letters and try once more. |
| `exercise.youTyped %@` | You typed: %@ |
| `exercise.diff.count %lld` | %lld letter differs |
| `exercise.retype` | Type the right answer once to go on. |
| `settings.learning.retype` | Type the right answer after a mistake |
| `dictation.prompt` | Type what you hear |
| `dictation.replay`, `dictation.slower` | Replay · Slower |
| `dictation.wordsToCheck %@` | Words to check: %@ |
| `dictation.soundHint` | No sound? Check the volume and the silent switch. |

`testEveryCatalogKeyIsTranslatedInEveryShippedLanguage` covers them.

### Code map

No new Swift file, so no Xcode step. The sections above name the files, with `SettingsService.swift`, `SettingsViewModel.swift`, `SettingsView.swift` and `Localizable.xcstrings`. UI suites go into the synchronized folder. The app name stays LibreDict (`INFOPLIST_KEY_CFBundleDisplayName`). No dependency, entitlement or Info.plist key.

### Changes to other specs, in each ticket's PR

| Spec | Change | Ticket |
|---|---|---|
| 0131 | Out of scope loses "Typo tolerance in typed answers". Typed answers, Settings and Settings keys point here | #442 |
| 0131 | Trainers lists Sentences and Dictation. Mistakes practice skips dictation rows | #432, #443 |
| 0132 | Out of scope loses "Typed answers in the drill". "A question" points here | #408, #413 |
| 0134 | Out of scope: "Exercises built from sentences" and "speaking a sentence aloud" point here (or to the files of #448's split) | #432, #443 |
| 0166 | The four error reads skip dictation rows | #443 |
| 0000 | Rules worth knowing: Dictation's rate. Preferences: `learning_retype` | #443, #442 |

## Test plan

Unit classes go in `DictAppTests.swift`, `@MainActor` when async (#229). UI suites run one per `xcodebuild` run on the four-simulator matrix, after `-resetData`.

| Acceptance criterion | Test |
|---|---|
| #442: after a wrong typed answer, the bar shows the typed word with its differing letters marked, not by colour alone | Unit `TypedDiffTests`. It covers each mark, an accent and the nearest form. `ExerciseRunViewModelTests.testAlmostMarksTheNearestForm`. UI `TypedAnswerFlowTests.testWrongAnswerShowsTheMarks`. Large text: `TypedAnswerLocalizationTests.testAlmostAtLargestTextSize` |
| #442: "beautifull" for beautiful gets one more try. "goes" for go is wrong. | Unit `SlipRuleTests` covers final σ in three modes and the letter-only edit rule. Slips: beautifull and a Greek list word one letter off that `knownWords` does not find. Wrong: goes and γράφε. UI `TypedAnswerFlowTests.testSlipThenSecondTry` |
| #442: a right second try after a slip does not move the card | Unit `HeldAnswerTests` (the card unchanged but `last_day`), `ExerciseRunViewModelTests.testSlipLogsOneRow`, `ExerciseRunViewModelTests.testOverlappingSubmissionsWriteOneRow`, `testTheTypedLineIsTheSubmittedText` |
| #442: a slip never accepts another real form of the word | Unit `SlipRuleTests.testKnownWords` and `KnownWordsNoPackTests` (Greek forms, English morphy), `SlipRuleTests.testRealWordIsWrong`, `testHeadwordIsFoldedLikeTheAnswer`, `testRussianYoHeadwordIsFound`, `testArabicTatweelHeadwordIsFound`, `ExerciseRunViewModelTests.testAFailedReadIsWrong` |
| #442: with the setting on, the learner types the right word once after a wrong answer | Unit `LearningSettingsTests.testRetypeKey`. UI `TypedAnswerFlowTests.testRetypeBeforeContinue` |
| #408: with a typed answer mode the drill shows a text field. With Multiple choice, the options as today | UI `ConjugationDrillFlowTests.testTypedRunUnderStrict`, `testChoiceModeKeepsOptions` |
| #408: every form of the asked cell is right. A missing accent follows the mode, as in Production | Unit `ConjugationTypedTests`: a cell of two forms, each with and without its accent, in Strict and Lenient |
| #408: Practise on Definition follows the same mode | UI `ConjugationDrillFlowTests.testPractiseTyped` (Lenient, Practise on γράφω) |
| #413: a sentence question shows the example with a gap and the verb in brackets, and asks the form the example shows | Unit `SentenceGapTests.testCellGap` (βαριόμουνα, a clitic between), `ConjugationGapTests` (the rung rule, the left-out options). UI `ConjugationDrillFlowTests.testGapQuestion` (`-drillGaps`: "blank" and the citation, no tense line) |
| #413: after the answer, the full sentence, the tense and the person show, as today | UI `testGapQuestion`: then `drill_prompt_tense`, `drill_prompt_person`, `drill_example` |
| #413: a cell without a sentence is asked as today | Unit `ConjugationRunViewModelTests.testNoSentenceNoGap`. UI `testCellWithoutSentenceShowsNoExample`, unchanged |
| #432: a run asks 10 words of the chosen language. Each question is an example with a gap and its translation | Unit `SentencesRunTests.testSentencesRunAsksTenWords`, `testRunAsksOnlyAnsweredWords`. UI `SentenceTrainerFlowTests.testOneRun` |
| #432: the trainer does not ask a word with no usable example | Unit `SentenceGapTests.testWordGap` (the four conditions), `SentencesRunTests.testRunSkipsWordsWithoutExamples` |
| #432: after each answer, the full sentence, its translation and its byline show | UI `SentenceTrainerFlowTests.testOneRun`: `example_1` in `exercise_feedback` |
| #432: answers go into the answer log and count toward the daily goal | Unit `SentencesRunTests.testSentencesAnswersAreHeld` |
| #432: Greek and English work. A language without examples shows no Sentences row | Unit `GapOptionsTests`, `SentenceOrderTests`, `SentenceStoreTests`, `SentencesRunTests`, `SentencesRealDataTests` (real packs). UI `LearnTabTests.testSentencesRowOnlyWithExamples` (a Spanish tab has none) |
| #443: a run speaks 10 sentences in the voice of the chosen language. Replay and Slower work | Unit `DictationRunViewModelTests` (a recording sink: text, voice, both rates, VoiceOver), `DictationSpeechTests`. UI `DictationFlowTests.testOneSentence` |
| #443: the trainer grades a typed sentence word by word. Case and punctuation do not count. Accents follow the answer mode | Unit `DictationGraderTests`: Greek accents in three modes, final σ, apostrophes, hyphens, missing, extra and slip words |
| #443: after each answer, the sentence shows with wrong words marked, and its translation | Unit `DictationGraderTests.testMarks`. UI `DictationFlowTests.testOneSentence`, `testWrongWordsAreMarked` |
| #443: the trainer is hidden when there is no voice for the language. It works offline | Unit `LearnViewModelTests.testDictationNeedsAVoice`, `NetworkAuditTests` |
| #472: `Ρωμαίος και Ιουλιέτα` is right for `«Ρωμαίος και Ιουλιέτα»`, and `am` for `a.m.`. An answer with the marks is right too. This holds in Production, the drill and Sentences | Unit `TypedPunctuationTests`: `ό,τι`, `«…»`, `a.m.`, `Mr.`, the Greek question mark, apostrophes, hyphens, the slip rule, the typed line, the other rules. `TypedPunctuationCallersTests`: Arabic, Spanish, Russian, digits, marks alone, the distractors, Match the pairs, the options of Sentences, the store read, the gender forms. UI `TypedAnswerFlowTests.testPunctuationAroundTheAnswerDoesNotCount` |
| #443: dictation rows stay out of the error statistics | Unit `DictationLogTests` (the four reads) |
| VoiceOver, Arabic, iPad, large text | UI `ArabicLocalizationTests.testGapRightToLeft`, `testSentencesRightToLeft`, `GapLocalizationTests.testSentencesInGreek`, `iPadSpecificTests.testSentencesOnIPad`, `TypedAnswerFlowTests.testLargestTextSize`, `SentenceTrainerFlowTests.testLargestTextSize`, `testDictationRightToLeft`, `testDictationOnIPad`, `DictationFlowTests.testLargestTextSize` |

## Tickets

Sizes are pipeline days: development, QA on the four simulators, review and the daily merge.

| Ticket | Scope | Needs | Size |
|---|---|---|---|
| #442 | `TypedDiff`, `SlipRule`, `knownWords`, Almost, the typed line, held answers, the retype setting, in Production | Approval | L, 2.5 |
| #413 | `SentenceGap` and `GapSentenceView` (shared), the gap rule, the left-out options, the hidden tense, `-drillGaps` | Approval | M, 1.75 |
| #408 | The shared field in the drill, typed feedback, the exercise values, the slip | Approval. +0.25 if it merges after #442 | M, 1.25 |
| #432 | The row, the run, the order, the rotation, the options, the hint line | #413's gap, #442's held answer | L, 2.5 |
| #443 | The row, the run, the grader, the rate, the error reads, the sound hint | #442's held answer and slip | L, 3 |

## Open questions

1. **The gap fits another tense or person (#413).** English does not reliably mark the aspect, or the number of "you". Resolved 2026-12-19 (kyukhin): see Decisions.
2. **The card of a Sentences answer (#432).** Resolved 2026-12-19 (kyukhin): see Decisions.
3. **Dictation and the silent switch (#443).** Resolved 2026-12-19 (kyukhin): see Decisions.

## History

- 2026-12-19: First draft, measured on the packs of master `803efcf`.
- 2026-12-19 (kyukhin): Open questions 1 to 3 resolved as recommended. Spec approved.
- 2026-12-19 (#442, QA): large text shows "Almost" under the field.
- 2026-12-19: #442 as built. The slip is `TypedGrade.slip`.
- 2026-12-19: #413 as built. The question replaces the large citation and gloss.
- 2026-12-19 (#413, QA): A form that repeats gives no gap. 1,811 cells give none.
- 2026-12-21: #408 as built. The field moved from `ProductionTypedQuestion` into `TypedAnswerField`. `ExerciseKind` gains `conjugation_typed` and `conjugation_gap_typed`.
- 2026-12-27: #443 as built, QA's apostrophe rule.
- 2026-12-28 (kyukhin, #472): every typed answer follows the Dictation rule. A punctuation mark or an apostrophe does not count, in either text. A hyphen is a space.
