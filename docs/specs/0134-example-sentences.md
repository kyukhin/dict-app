# Example sentences

> Status: Implemented (approved by kyukhin on 2026-11-04); the drill examples (#364, #365) approved by kyukhin on 2026-11-22; the B1 drill examples (#371) approved by kyukhin on 2026-11-25, its size budget set after the pilot; the asked form (#389) approved by kyukhin on 2026-11-29; the simple and continuous cells spelt alike (#390, with #389's data task) approved by kyukhin on 2026-11-29; the corpus sentences (#385) approved by kyukhin on 2026-11-28, and their review round (the replacement rule, a passive's own sense, a second sample) approved by kyukhin on 2026-11-30, and the Definition examples in the learned language (#417) approved by kyukhin on 2026-12-06, and the passive skips read again and the table-order cells (#388) approved by kyukhin on 2026-12-09, with the reviewer's edits · Epic: #134 · Tickets: #177, #178, #339, #364, #365, #362, #378, #371, #389, #390, #385, #395, #417, #388, #422 · Updated: 2026-12-20

Read [0000-overview.md](0000-overview.md), [0129-dictionary-file.md](0129-dictionary-file.md) and [0136-word-forms.md](0136-word-forms.md) first, then the approved specs this epic builds on, still in open PRs: 0237 (downloads: the English bundle and the language packs), 0130 (word lists: `WordKey`) and 0131 (learning). Numbers marked "measured" come from a prototype of the pipeline, run on 2026-11-04 against the Tatoeba export of 2026-10-31 (pinned below) and the dictionary file of master `e9997dd` (151,674,880 bytes, sha256 `24a1494d…`), Python 3.14.0, SQLite 3.51.2.

## Why

- A definition says what a word means. A real sentence shows how it is used, in the form it takes there (έγραψα, θα γράψω; went, mice). Learners need both, and LibreDict 2.0 is for learning Greek and English.
- Tatoeba has 42,985 Greek sentences: 30,811 with an English translation, 5,812 with a Russian one, 2,780 with a Spanish one and 399 with an Arabic one, each written by a named contributor, under CC BY 2.0 FR (measured). It has 2,040,024 English sentences, 675,444 of them directly linked to a Russian, Spanish, Arabic or Greek one.
- Goal: up to five real sentences per Greek word and per word of the English lists, the word's form highlighted, with a translation and the authors, on the Definition screen and in learning. The app code is language-neutral, so other languages need only data.

## Behaviour

### Definition screen (#178)

- A word with examples shows an **Examples** section below the definition and above the inflection table (#144).
- Up to 5 examples, in the order the build chose. 3 show. "More examples" shows the rest and becomes "Fewer examples"; it is hidden with 3 or fewer. The state is not stored, as with "All forms".
- Each example has three lines:
  - the sentence, the word's form in it in bold and in the accent colour. It is selectable, like the definition;
  - its translation, in the secondary colour (rule below);
  - a byline in small print: the sentence's author, then the translation's author when that is someone else, then "Tatoeba": "Zeus, CH · Tatoeba".
- **Translation on the Definition screen** (#178): the one in the UI language when Tatoeba has it and the UI language is not the sentence's own; otherwise the English one, unless the sentence is English; otherwise none. In learning the via language decides instead (Learning, below).

| UI language | Greek sentence | English sentence |
|---|---|---|
| English | English | none |
| Russian | Russian, else English | Russian, else none |
| Spanish | Spanish, else English | Spanish, else none |
| Arabic | Arabic, else English | Arabic, else none |
| Greek | English | Greek, else none |

- **Which words**: an entry shows the examples of its `WordKey` (0130): its dictionary's language and its headword. γράφω from El–En · FD and from El–En · WN show the same examples.
  - Greek headwords (El–En · FD, El–En · WN), from the Greek pack.
  - English headwords (WordNet, En–El · FD, En–El · WN, En–Es · FD) that are words of the English lists (CEFR-J and Octanove, 0130), from the English lists pack. That pack is downloaded only when the user starts learning English (0237, kyukhin 2026-11-04: nothing unneeded on the phone), so a user who only looks up English words sees no English examples.
  - Russian, Spanish, Arabic and imported dictionaries: none.
- A word without examples shows no section and no empty state, like a word without a table.
- Greek examples come with the Greek pack (0237); without it there is no Greek entry to open. English examples come with the English lists pack; without it an English entry shows no section.
- **Which language** (#417, approved by kyukhin on 2026-12-06): the sentences are in the language that the user learns. The translation under them is in the UI language ("Examples in the learned language", below). The rules above stay true for a headword in that language.

γράφω, as the prototype built it (the first three show):

| Sentence | English (en UI) | Russian (ru UI) | Byline in ru UI |
|---|---|---|---|
| **Έγραψε** ένα γράμμα. | She wrote a letter. | Она написала письмо. | Zeus, odexed · Tatoeba |
| **Έγραψα** ένα τραγούδι για σένα. | I wrote a song for you. | Я написал для тебя песню. | Zeus, marafon · Tatoeba |
| Θα **γράψω** ένα γράμμα στον Τομ. | I'm going to write Tom a letter. | Я напишу Тому письмо. | Zeus, Selena777 · Tatoeba |
| **Γράψε** το όνομα σου στον κατάλογο και δώστο σε αυτόν που είναι κοντά σου. | Write your name on the list … | Напиши свое имя … | glavkos, gleki · Tatoeba |
| **Γράφω** ποιήματα. | I write poems. | Я пишу стихи. | Zeus, marafon · Tatoeba |

go, from the English lists pack (the first three show; the build keeps one sentence per form first):

| Sentence | Spanish (es UI) | Greek (el UI) | Byline in es UI |
|---|---|---|---|
| I wish I could **go** to Japan. | Deseo poder ir a Japón. | Μακάρι να μπορούσα να πάω στην Ιαπωνία. | CK, Shishir · Tatoeba |
| What are you **going** to do? | ¿Qué vas a hacer? | Τι πας να κάνεις; | CK, alicia · Tatoeba |
| We **went** to London last year. | Fuimos a Londres el año pasado. | Την τελευταία χρονιά πήγαμε στο Λονδίνο. | CN, Shishir · Tatoeba |
| Which **goes** faster, a ship or a train? | ¿Qué viaja más rápido, un barco o un tren? | none: the line is left out | Dejo, kylecito · Tatoeba |
| For a moment there, I thought he had **gone** mad. | Por un momento yo pensé que él se había vuelto loco. | none | CK, marcelostockle · Tatoeba |

### Examples in the learned language (#417, approved by kyukhin on 2026-12-06)

kyukhin, 2026-12-05: on wait, an English word of En–El, Examples showed English sentences only, while the user learns Greek. An English word in an English UI showed no translation at all. His decision: on a Definition screen the examples are in the language that the user learns. Each example has its translation in the UI language under it, smaller. With Greek learned and an English UI, wait shows Greek sentences with περιμένω highlighted and English under them. Not in the UI language.

- **The example language.** An entry has its headword's language. An entry of a two-language dictionary also has a translation language (`DictionaryGrouping.parse`: En–El is English, then Greek, and WordNet has English only). The examples are in the first language of this list that applies:
  1. The language of the selected pair tab (0131: `learning_language`, else the first learned language), when it is one of the entry's languages.
  2. Another learned language of the entry, the first in tab order.
  3. With no learned language in the entry: the headword's language, as today. When that is the UI language, the translation language.
  4. The headword's language: a one-language dictionary in the UI language, such as WordNet in an English UI.

The selected tab decides, as kyukhin's issue says ("the pair tab's language"). 0131 also makes the selected tab's language the chosen language everywhere. With no learned language, the UI language is the example language only when the dictionary has no other language.

| Learned languages (selected tab first) | UI | wait (En–El) | γράφω (El–En) | house (WordNet) |
|---|---|---|---|---|
| Greek | English | Greek | Greek | English |
| Greek (via Russian) | Russian | Greek | Greek | English |
| English | Greek | English | English | English |
| English | English | English | English | English |
| Greek, English | English | Greek | Greek | English |
| English, Greek | English | English | English | English |
| none | English | Greek | Greek | English |
| none | Greek | English | English | English |
| none | Russian | English | Greek | English |

English examples need the English lists pack, which comes with learning English (0237). Without that pack, an entry whose example language is English shows no section.

- **A headword in the example language** (γράφω for a Greek learner): its own examples, as today (#178).
- **A headword in the other language** (wait for a Greek learner): the examples of its translations into the example language. Its translations are the one-word items of its entries in the dictionaries that go from its language into the example language. For wait, En–El · FD and En–El · WN give περίμενε, περιμένω, αναβολή, αναμονή and αναμένω. An example shows only when its translation into the headword's language holds the headword or one of its forms. "Wait a minute." and "I waited two hours …" hold wait. So μένω's "Where does he live?" never shows under wait. The translation word with the most such examples comes first.
  - The highlight is the translation word's form, which the pack stores with that word's examples (Περιμένετε, Περίμενα). So the app finds no form at run time.
  - Both En–El entries of wait show the same examples, as γράφω's two El–En entries do.

wait with Greek learned and an English UI (the first three show), measured on the full build:

| Sentence | English (en UI) |
|---|---|
| **Περιμένετε** ένα λεπτό. | Wait a minute. |
| **Περίμενα** δύο ώρες το λεωφορείο έξω στο χιόνι. | I waited two hours for the bus outside in the snow. |
| Αυτή τον **περίμενε** δύο ώρες. | She waited for him for two hours. |
| Πείτε του να **περιμένει**. | Tell him to wait. |
| Την **περιμένω** εδώ. | I wait for her here. |

- **The translation line** follows #178's rule with one new step. This step is for a sentence in the UI language. That happens for a Greek learner with a Greek UI, or for an English learner with an English UI. Such a sentence shows its translation in the entry's other language when Tatoeba has one. With English learned and an English UI, wait in En–El shows "I don't want to wait that long." over "Δε θέλω να περιμένω τόσο πολύ.". Today it shows no translation there. The line shows the first of these that applies:
  1. For a sentence that is not in the UI language: its translation in the UI language.
  2. For a sentence in the UI language: its translation in the entry's other language.
  3. English, unless the sentence is English.
  4. None.
- **No sentence in the example language**: the screen shows no section, as for a word without examples. It never shows sentences in another language in their place (Open question 34). With Greek learned, pull has no Greek example whose English translation holds pull. So pull shows no section, also when the user installed the English lists pack.
- **Layout** (kyukhin, 2026-12-05: smaller):
  - The sentence is in body type, with its form bold and tinted.
  - Its translation under it is in smaller secondary type: `.subheadline`, where today it is `.body`.
  - The byline is in small print, as today.
  - One shared view draws every example, so learning's sheet and the drill's answer panel change with it (Open question 35). Today the sheet shows the translation at the same size as the Definition screen.
  - VoiceOver still reads each example as one element: the sentence and the translation in their own voices, then the byline.
  - Every line scales with Dynamic Type and wraps without truncation. Arabic mirrors as today.
- **Learning's example sheet** keeps its rule. Its word is always in the learned language, since a card belongs to its language (0131), so its sentences are in the learned language already. Its translation stays in the via (kyukhin, 2026-11-04), because learning has a pair and the Definition screen has none. Only the smaller translation line reaches the sheet, so 0131 does not change.
- **Data**: none. The Greek pack already holds what wait needs: the En–El dictionaries and the Greek examples. #417 changes no table, column, pack version or format.

**Why these sentences.** The counts below come from the full dictionary build of 2026-12-02, in which 4,121 English sentences have Greek translations. Design gives the method.

| Way to find Greek sentences for an English headword | Data change | English list words that are En–El headwords (6,948) with 1+ / 3+ | All En–El headwords (43,531) with 1+ / 3+ |
|---|---|---|---|
| B: the examples of its Greek translations whose English translation holds the headword (chosen) | none | 2,674 / 1,455 | 3,587 / 1,628 |
| B without that check | none | 4,794 / 3,698, many in another sense | 13,814 / 9,532 |
| A: the Greek side of its own Tatoeba pairs, the form found in the Greek | Greek sides into `ell` | 2,094 / 504, of the 7,496 English words with examples | — |
| A and B | as A | 2,836 / at most 1,816 | — |
| An index of every Greek sentence of the pack by the English words of its translation | a new table in `ell` | 2,828 / 1,662 | 3,732 / 1,935 |

The check that the translation holds the headword keeps the sense right. Without it, write would show συνθέτω's "Tom composed a sonnet." and εκδίδω's "Tom won't be extradited to Australia." first. En–El · WN lists those senses before γράφω.

The Greek side of the headword's own Tatoeba pairs (A) gives three examples to fewer words: 504 against 1,455. A's data is in the English lists pack, which a Greek learner does not have (0237: it comes with learning English). To ship A in `ell`, the build needs a new table or English keys in the Greek pack's `example_word`. A new table bumps every file's format. After 2.0, a format bump makes every user download every pack again (0237, "Format rule").

A and B together add 162 words with an example. Another option is an index of every Greek sentence of the pack by the English words of its translation. It would add 207 words with three or more examples (1,662 against 1,455). That index is also a data change. kyukhin chose B on 2026-12-06 (Open question 33).

### Learning (#178)

#178 asked for "the first example on the new-word card". E4 has no such card: a new word is introduced by its first question, which carries the "New word" badge (kyukhin, 2026-11-03, 0131 Open question 5). Examples come in a sheet instead (kyukhin, 2026-11-04):

- **A new word.** The first answer to a new word's first question is graded as today (the options' colours, the haptic, the sound, the VoiceOver announcement). Then a sheet slides up over the run with:
  - the result line, as the bar has it: "Right!" or "Right answer: γράφω";
  - the word, as the question shows it (with its endings, `αγάπη η`);
  - 1–3 examples, each with the form highlighted, its translation in the via language (below) and the byline;
  - **Continue**, which closes the sheet and goes to the next question, as the bar's Continue does.
- **Every other question.** The feedback bar gets an **Example** button beside Continue when the word has examples. It opens the same sheet, whose Continue also goes to the next question. The button is on the new word's first bar too, so a sheet swiped down can be opened again; swiping it down returns to the bar.
- **A word without examples**: no sheet and no button; the bar is as today.
- Match the pairs has no feedback bar, so no button. Learning data does not change: no setting, card or log field, and a question's time (`duration_ms`) still ends at the answer.
- iPhone: the sheet opens at half height and can be pulled up; at accessibility text sizes it opens at full height and scrolls, Continue pinned at the bottom. iPad: a form sheet. Arabic: it mirrors as the Definition section does.
- **Translation in learning** (kyukhin, 2026-11-04: learning is chosen as a pair, 0131). In the sheet, an example's translation is the one in the via language of the word's language, a direct Tatoeba translation only, never one through English. In a limited pair (0131: Greek via Russian, whose word meanings are English), a sentence without a translation in the via shows its translation in the meanings language instead (kyukhin, 2026-11-04):

| Pair | Sentence | Translation shown |
|---|---|---|
| Greek via English | Greek | English (every stored Greek sentence has one) |
| Greek via Russian, limited | Greek | Russian when Tatoeba has a direct one, else English (every stored Greek sentence has one) |
| English via Spanish | English | Spanish when Tatoeba has a direct one, else none |
| English via Greek | English | Greek when Tatoeba has a direct one, else none |
| English via English | English | none: the sentence is already in the via |

- The sheet takes up to 3 of the word's examples, those with a translation in the via first, otherwise in the build's order. A sentence without one shows alone, with its byline.
- The Definition screen keeps its translation in the UI language. The screen belongs to the dictionary, not to a pair, and works for words of languages not learned. Since #417, its sentences are in the learned language (above). The sheet's word is always in the learned language, so the sheet keeps its rule.

### Credits (#178)

Credits gains "Example sentences: Tatoeba (tatoeba.org), CC BY 2.0 FR. Each example names its authors." in all five languages. The Greek pack and the English lists pack each store the source as a `data_source` row (0129).

### Offensive sentences (#177)

Filtered at build time, never at run time:
- Tatoeba's own tags: the sentence or translation carries a maintenance tag (`@change`, `@needs native check`, `@check translation`, `@delete`, …) or a content tag (`vulgar`, `offensive`, `rude`, `sexual`, `racist`, `slur`, `violence`, `drugs`, …). The full list is in `build_examples.py`.
- Measured (the build of 2026-11-08): tags drop 315 Greek sentences and 28 of their translations; for English, 486 sentences of the subset and 831 translations.
- A user who still finds a bad sentence reports it through "Report a bug"; we tag it on Tatoeba and the next data refresh drops it.

### Drill examples (#364, #365; approved by kyukhin on 2026-11-22)

After each drill answer, right or wrong, the answer panel shows one sentence with exactly the asked form: **Κάνε** αυτό που μπορείς! for κάνω · Imperative: simple form · εσύ (kyukhin, 2026-11-22). 0132 ("A question") has the panel; this spec has the data.

- **Which cells**: every cell the drill can ask: the verbs of the three Greek lists, every tense up to B2, both voices, impersonal verbs in αυτός only. That is 595 verbs and 57,000 cells (measured 2026-11-22, Design, "Drill examples").
- **Where the sentence comes from**, in this order: Tatoeba (#364), a Wiktionary usage example (#365), a sentence generated for LibreDict (#365). The sentences already in the pack hold the form for 5% of the cells, all of Tatoeba for 8%, and Wiktionary brings that to 9% (measured; Design, "Measured").
- **2.0** (kyukhin, 2026-11-22): every cell of the A1 and A2 verbs at tenses up to A2 gets a sentence, generated where none is found. Their B1 and B2 tenses and the B1 verbs come in 2.1; until then those cells show what Tatoeba and Wiktionary have.
- **2.1** (#371, kyukhin 2026-11-23 and 2026-11-25): every cell of the verbs of the three Greek lists at tenses up to B1 gets a sentence, or is skipped with its reason: 31,778 cells, 23,070 of them without one today. No cell is filled with a stilted sentence to reach none open: the continuous future and subjunctive skip generously. The B2 tenses come in 2.2; until then their cells show what the pack has (Design, "B1 drill examples").
- **Skipped cells** (kyukhin, 2026-11-22): a cell where no natural Greek sentence shows the form in the cell's meaning stays without an example, as a cell above the scope does. Most are passives of active verbs that Greeks do not use in that person (αναβόμαστε); some are forms not used in the list's sense (σήμανα for σημαίνω "mean") or an order nobody gives (μπόρεσε). They are listed with the reason (Design, "Data files").
- **Translations of the sentences LibreDict adds** (kyukhin, 2026-11-22): English and Russian only, the drill's two vias in 2.0. Spanish and Arabic come when a pair needs them. Tatoeba sentences keep their direct translations, as word examples do.
- **Byline**: every example names its source: the Tatoeba authors and "Tatoeba" as on the Definition screen, "Wiktionary", or "LibreDict, generated" (kyukhin, 2026-11-22; wording in Design, "Byline").
- **The asked form** (#389, found in #385's review; kyukhin 2026-11-29): when a cell's sentence shows another form of the cell than its first (**βαριόμουνα**, where the cell holds βαριόμουν / βαριόμουνα), the drill asks that form, whatever the sentence's source (0132, "The form the example shows").
- Drill examples show only in the drill. The Definition screen and learning keep their word examples.
- A learner with an older Greek pack sees no drill example until the pack is updated (0237: "Update available").

### Corpus sentences in the drill (#385; approved by kyukhin on 2026-11-28)

After #371, 21,816 of the 25,426 cells of the B1/B1 scope that have a sentence show a generated one (86%). kyukhin wants a sentence written by a person wherever an openly licensed corpus has a good one (2026-11-27, #385).
- **Which cells**: a cell that shows a generated sentence, or none because it was skipped, takes a corpus sentence. Its pair passed the pair check, and its translations passed a separate check. A cell with a Tatoeba or Wiktionary sentence keeps it.
  - A corpus sentence replaces a generated one only when it is self-contained and at least as good for a learner (kyukhin, 2026-11-28, after the review sample; approved by kyukhin on 2026-11-30). Written by a person is not better by itself: a reply such as «Ναι, την καθάρισα.», a line that means nothing out of its book, or an archaic word goes back, and the cell keeps its generated sentence (Design, "The replacement rule").
- **The first source** is BabyLM-ell: children's books, school and L2 textbooks and transcripts of conversation, each document under its own licence. Its subtitles are never used. The ticket's other sources (Common Voice, MASSIVE, Pame!) come later, each in its own round through the same files.
- **Licences** (kyukhin, 2026-11-27): the app stays free, with no ads and no purchases, so NonCommercial licences may ship. NoDerivatives never ship, since every sentence ships with our translations. A sentence ships only when its document's own licence statement allows it (Design, "Licences").
- **What the learner sees**: the answer panel as today (0132): the sentence with its form highlighted, then its translation in the via. Under them, in small secondary type, the provenance (kyukhin, 2026-11-28: it must not crowd the sentence): the document, its collection and its licence, then the translation's source. For example: Πηνελόπη Δέλτα, «Τρελαντώνης» · openbook.gr · public domain · translation: LibreDict, generated.
  - When LibreDict changed a sentence's punctuation, capitals or speaker tag, the provenance says "adapted" after the licence. The words are never changed.
  - VoiceOver reads the provenance after the translation, and Dynamic Type scales it.
- Credits gains a line naming the collections and their licences.
- **The skipped cells read again** (#371's pipeline, in the same PR): cells that a writer had skipped get a generated sentence, after a re-read found a natural one and a second pass checked it: 1,537 in the first pack, 1,364 after the review round and #395 (Design, "How the data was made").
- **Variant forms** (kyukhin, 2026-11-28; approved by kyukhin on 2026-11-30): a person's sentence may show a variant of the cell (χρώσταγα, φιλάνε). It stays, and the drill asks that variant, as #389 built it (0132, "The form the example shows (#389)").
- **A passive in its own sense** (kyukhin, 2026-11-28; approved by kyukhin on 2026-11-30): a passive used in its real everyday sense is fine even when the list's gloss does not name that sense (ασκούμαι "exercise", αφαιρούμαι "get distracted"), for corpus and generated sentences alike; slang stays out. The skipped cells whose reason cites such a sense are read again in #388, not here.
- **The review round** (kyukhin, 2026-11-28; approved by kyukhin on 2026-11-30): a reviewer's read of the sample found about one in seven corpus rows that should not replace their generated sentence, and a quarter of the 30 re-read rows forced. Every corpus row and every re-read row is checked once more against what the review found. Before the merge, kyukhin reads a second sample drawn by risk, 20 corpus rows and 30 re-read rows (kyukhin, 2026-11-29; Design, "How the data was made").
- **The first pack** (measured, before the review round; Design, "Corpus sentences"; History gives the counts after it):
  - corpus sentences in 2,659 of the 4,779 cells the run filled; the other 2,120 rows never ship (ND, no licence, or only a permission to copy), and one fails the "never a word" gate (as built, 2026-11-28);
  - in the B1/B1 cells that have a sentence, the share written by people goes from 14.2% to 23.2%;
  - the cells with a sentence go from 25,426 to 27,008: 45 skipped cells take a corpus sentence, and 1,537 a re-read one.

### Passive skips read again (#388, approved by kyukhin on 2026-12-09, with the reviewer's edits)

- **More cells with a sentence.** A passive form can show in its real everyday sense when the list's gloss does not name that sense. This is kyukhin's rule of 2026-11-28, approved on 2026-11-30 ("A passive in its own everyday sense", Design). Writers skipped such cells before the rule. #388 reads those skip lines again.
- **An example from the skip file.** The gloss of ασφαλίζω is "to secure". Its passive ασφαλίζομαι means "get insured", and a skip line says so.
- **The translation shows the sense that the Greek has.** The drill's prompt still shows the list gloss (0132).
- **No slang ships.** A cell whose passive is slang, or has no real use, stays without a sentence. Its skip line says what Greek says instead.
- **Which lines.** The re-read takes the skip lines whose reason rests on the list gloss. That is about 650 to 900 of the 5,042 lines (Design, "Passive skips read again"). The issue's "about 490" came from a simpler search, which finds 495 lines today.
- **Expected result.** About 200 to 350 more cells of the B1/B1 scope show a sentence. The app does not change. As built, 237 cells of 42 verbs show a sentence (History, 2026-12-11).
- **The table order** (0136, "The everyday form first (#388)"). In the cells of the issue's table and in three more cells, the table and the drill show the everyday form first: άκου before άκουγε. In 21 of these cells, the sentence changes one word, so it shows that form (Open question 37).
- **Two glosses** (0130, "Two more verb glosses (#388)"). παρακαλώ reads `to ask, to beg; please`, and σχεδιάζω reads `to plan; to draw, to design`.

### Decisions

- 2026-10-22 (kyukhin, #134): example sentences ship in 2.0.0. Acceptance: at least 85% of the top-500 Greek verbs show 3+ examples; each example has a translation, the highlighted form and its author; a Russian translation with the Russian UI when Tatoeba has one; offensive sentences filtered out; added size ≤ 10 MB; Tatoeba (CC BY 2.0 FR) credited.
- 2026-10-22 (kyukhin, #177): Tatoeba from a pinned export; el–en, el–ru and en–ru pairs with authors; sentences linked to lemmas through word forms (#141 for Greek, morphy #143 for English); up to 5 per word; a stoplist.
- 2026-10-22 (kyukhin, #178): an "Examples" section, 3 visible and the rest on tap; the form highlighted; the translation in the UI language when Tatoeba has it, else English; the author in small print; the first example in learning; Tatoeba in Credits.
- 2026-11-03 (kyukhin, 0131): no introduction screen for a new word (Open question 2).
- 2026-11-03 (kyukhin, 0237): the bundle holds English only; every other language's data comes in its pack. This replaces #177's "store in the read-only dictionary file".
- 2026-11-04 (kyukhin): code complete 11-27, submission to Apple 12-04. If the release is behind, E7 and #160 move to 2.0.x first. Keep E7 small and say what a minimal version is.
- 2026-11-04 (kyukhin, Open question 3): the three empty example tables land in format 4 with #240 (T1), whatever happens to E7.
- 2026-11-04 (kyukhin): nothing is cut from 2.0 if it runs late, E7 included: the release date moves instead. E7 ships in full; the first draft's minimal version is no longer a plan.
- 2026-11-04 (kyukhin, Open question 1): English examples ship in 2.0 (+1.25 days), in the `eng-lists` pack, which is downloaded only when the user starts learning English: nothing unneeded lies on the phone. Greek examples stay in the Greek pack.
- 2026-11-04 (kyukhin, Open question 2): examples in learning come in a popup: after the first answer to a new word's first question, a sheet shows the word with 1–3 example sentences and their translations, closed with "Continue"; in every other question the feedback bar has an "Example" button that opens the same sheet; a word without examples shows no sheet and no button.
- 2026-11-04 (kyukhin, Open question 4): direct Tatoeba translations only. Learning is chosen as a language pair (0131); a pair without a dictionary, such as Greek via Russian, is not offered in 2.0, so no note about limited Russian is needed.
- 2026-11-04 (kyukhin): learning is chosen as a language pair (0131), "Greek via English", "English via Spanish". Applied here: in learning, an example's translation is in the via language, a direct Tatoeba translation or none.
- 2026-11-04 (kyukhin): Greek via Russian is offered as a limited pair (0131), although there is no Greek–Russian dictionary. Applied here: in learning, its examples show the Russian translation when Tatoeba has a direct one, else the English one; examples with a Russian translation come first. Direct translations only, as before.
- 2026-11-04 (kyukhin, Open question 5): the 85% gate counts all 500 verbs; a data refresh that falls below asks kyukhin in its PR with the list of misses.
- 2026-11-04 (kyukhin, Open question 6): the examples section sits above the inflection table on the Definition screen.
- 2026-11-08 (kyukhin): no stoplist; only Tatoeba's own tags filter the sentences. Replaces #177's "a stoplist".
- 2026-11-22 (kyukhin, #364): after a drill answer, show a real sentence with exactly the asked form, in 2.0. Release/2.0 is frozen; this is kyukhin's exception: it lands on master, then is cherry-picked into release/2.0.
- 2026-11-22 (kyukhin, #364): for every cell the drill can ask, keep one Tatoeba sentence with the cell's whole form. Compound tenses need θα, να or έχω before the verb, with clitics allowed between. The filters and translations are the word examples'. Only the `ell` pack and its catalog pin change; its release is published only after kyukhin's yes.
- 2026-11-22 (kyukhin, #365): fill the cells Tatoeba lacks. Use only sources whose licence allows shipping (CC0, CC BY, CC BY-SA), first the Wiktionary usage examples of the pinned kaikki dump. No NC licences, nothing copied from learning sites. Generate the rest: one short sentence at the verb's list level, with the exact form, translated into English, Russian, Spanish and Arabic, committed as a data file under `Scripts/data`.
- 2026-11-22 (kyukhin, #365): the checks are the form gate, a second model pass and kyukhin's review of a random sample of 50 before the pack ships. The byline names the source, Wiktionary or "LibreDict, generated". In 2.0: the A1 and A2 verbs (about 4,500 sentences); B1 moves to 2.1.
- 2026-11-22 (kyukhin, Open question 7): in 2.0 the A1 and A2 verbs get a sentence for every cell at tenses up to A2; their B1 and B2 tenses come in 2.1, with the B1 verbs.
- 2026-11-22 (kyukhin, Open question 8): a homograph of another reading takes a found sentence only with a model-checked reading.
- 2026-11-22 (kyukhin, Open question 9): the 10 MB budget counts word examples only; the drill examples have their own 3.5 MB installed.
- 2026-11-22 (kyukhin, Open question 10): cell keys in `example_word`, sources by id range; the format stays 4.
- 2026-11-22 (kyukhin, Open question 11): the bylines as the byline table has them.
- 2026-11-22 (kyukhin, Open question 12, against the recommendation): generated translations are English and Russian only in 2.0, the only ones the drill shows; a Wiktionary sentence gets a generated Russian one only. Spanish and Arabic come when a pair needs them. This narrows #365's "English, Russian, Spanish and Arabic".
- 2026-11-22 (kyukhin): no date moves for #364 and #365: build 11 and the App Store submission stay on 2026-11-26.
- 2026-11-22 (kyukhin, #365, after approval): a cell where no natural Greek sentence shows the form in the cell's meaning stays without an example. Such cells are listed in `ell-skipped.tsv` with the reason and the checker; the 2.0 gate counts a listed cell as done, and the report lists the skips with their reasons. Mostly passives of active verbs with no real use (the generator's brief, rule 5).
- 2026-11-22 (kyukhin, #365, after approval): besides the spec's filters, Wiktionary usage examples are dropped for content: broken text, violence, offensive, politics, smoking, religion, quotations and brands (196 of 597; "Sources and licences").
- 2026-11-22 (kyukhin, #365, after approval; CodeRabbit on #366): attribution per row. The Wiktionary rows keep the entry they come from (`page`), and Credits names Wiktionary contributors with the source and the licence, as for the word forms (0136).
- 2026-11-22 (kyukhin, #365, after approval): `ell-readings.tsv` keeps the second pass's reason in a `reason` column, after `checked_by`.
- 2026-11-23 (kyukhin, #365): every Tatoeba sentence a drill cell uses is checked by a model too (its Greek, the form's reading, the Wiktionary rows' content filter, the English and Russian translations); a failure is a `no` verdict and the cell moves on to its next sentence (Checks, 4).
- 2026-11-23 (kyukhin, #365, sample review): the cause of the sample's three bad rows is fixed across the rows it could touch: the generated rows of passive cells of active verbs and of -μαι verbs, checked again (Checks, 3).
- 2026-11-23 (kyukhin, #371): 2.1 covers the whole B1 level: every drill cell of the verbs up to B1 at tenses up to B1 gets a sentence; the B2 tenses wait for 2.2. Same pipeline as #365: Tatoeba first, then Wiktionary, then generated sentences checked by a second model pass; a cell with no natural sentence is skipped with its reason. It starts after #362, so no cell without an imperative is generated, and after #378 (kyukhin, 2026-11-24), so the B1 sentences use the right forms. The drill rows' budget rises from 3.5 MB to about 8 MB; kyukhin reviews a sample of 50 before the pack ships.
- 2026-11-25 (kyukhin, #371, Open questions 13 to 18, after Claude's read in a separate session, which kyukhin accepted):
  - 13: no budget number before the pilot; #365's 3.3% main-voice skip rate will not hold for the B1 verbs, many of them third-person or impersonal in real use (συμβαίνει, αποτελεί, ισχύει, εξαρτάται). The pilot's skip rate and bytes per row set it;
  - 14: a verb whose continuous form is spelt as its simple one has both cells checked in their own aspect, the simple cells' Tatoeba sentences included; a bare clause with no marker counts for neither, as #378's rule;
  - 15: every verdict is recorded, `ok` too, and tied to the sentence's text by a hash besides its id, so a later fix leaves no stale `ok`; the 13 unchecked pairs of the 2.0 scope are a 2.0 defect, checked now. The gate proves a verdict exists, not that it is right: the human samples remain the real check;
  - 16: no blanket recheck of the B1-tense Tatoeba pairs; only the 50 future continuous pairs (the guess-about-now reading) and the pairs whose spelling is shared with the simple form or the aorist. A native sentence whose form is spelt differently is a correct use by definition;
  - 17: an A1 verb at a B1 tense uses A1 and A2 words, not B1; an A2 verb A1 and A2; a B1 verb all three. The pilot reports frame variety: no single frame word in more than about 15% of the continuous rows;
  - 18: kyukhin reads 50 pilot rows, with the pilot drawn by risk, not in proportion (continuous imperatives, passive-only B1 verbs, the first and second person of learned verbs, every kind of shared spelling); the pilot review also reads the skip list, since a wrong skip and a wrongly kept sentence are equal errors.
- 2026-11-25 (kyukhin, #371): the continuous future and subjunctive (10,386 open cells) teach the least per sentence and are the hardest to write naturally: the second pass skips generously there, and open 0 is not chased with stilted sentences.
- 2026-11-25 (kyukhin, #371, Claude's read in a separate session, accepted): καταστρέφομαι, πλένομαι and συμπεριλαμβάνομαι move from P2 to P1 of 0133's "Irregular aorists" in #371's PR, with no pack of their own (87 verbs).
- 2026-11-26 (kyukhin, #371, Open question 13): the drill rows' budget is 11 MB installed (`DRILL_BUDGET`), set from the pilot's skip rate and bytes per row (16% of its cells skipped; rows 13% longer than #365's, about 390 bytes installed; History).
- 2026-11-27 (kyukhin, #385): a sentence written by a person wherever an openly licensed corpus has a good one. It replaces the generated row or joins a Tatoeba one, ranked with Tatoeba above generated rows. NonCommercial licences are allowed, since the app stays free with no ads and no purchases. NoDerivatives never, since every sentence ships with our English and Russian translations. Acceptance:
  - every shipped corpus sentence credits its source, licence and author or document;
  - every shipped pair passed the pair check, and its translations a separate check, bound by `texts_sha256`;
  - no ND or unlicensed text in the pack;
  - drill rows within the 11 MB budget.
- 2026-11-27 (kyukhin, #385): the first of the survey's sources is BabyLM-ell, without its ND parts and subtitles. kyukhin had the run done before this spec (Design, "The run").
- 2026-11-28 (kyukhin, #385, Open questions 25 to 30, as recommended):
  - 19: paidika-paramythia.gr and the copy-only openbook.gr books are left out; the 7 free-ebooks.gr book pages are read in the licence check;
  - 20: the CLARIN:EL corpora ship on their records' licences, and a takedown request drops their rows;
  - 21: every sentence's provenance names its licence and, where LibreDict changed it, "adapted". It must not crowd the sentence (the next decision);
  - 22: a corpus row wins over a skip;
  - 23: kyukhin reads a sample: 50 corpus rows, the 45 corpus rows of skipped cells, and 30 of the 1,537 generated rows that replace skips;
  - 24: no pair round in #385 for the corpus rows' other cells.
- 2026-11-28 (#385, the provenance's place; kyukhin's two options): small secondary type under the sentence and its translation, not a ⓘ under the sentence that opens it. Why:
  - It is where every example's byline already sits (Tatoeba, Wiktionary, generated), so the panel keeps one look and gains no control.
  - The licence and the change note stay visible with the sentence they credit, with no tap. The acceptance asks every sentence to credit its licence, and CC BY asks to indicate the change where the material is shown.
  - The panel already has a ⓘ, the tense's (`drill_tense_info`). A second one under the sentence would be easy to confuse with it.
  - The example stays one VoiceOver element, read as sentence, translation, provenance. A ⓘ would need a second element and a popover inside it.
  - Its `.caption` type scales with Dynamic Type and wraps without truncation. The panel scrolls (0132), so a two- or three-line provenance never pushes the sentence out of view.
- 2026-11-28 (kyukhin, #385, on CodeRabbit's review of #387):
  - a corpus row that is excluded (stale, or NonCommercial with `NC_ALLOWED` off) never leaves its cell empty: the 45 cells a corpus row fills keep their skip lines, which count only while no sentence ships for the cell; with `NC_ALLOWED` off the build passes with 0 open cells (Design, "Skipped cells" and Checks 9);
  - a Global Storybooks byline names the story's title, as CC BY asks: the title first in `work`, then the names (Data files).
- 2026-11-28 (kyukhin, #385): the 1,537 generated rows of skipped cells that a re-read found natural (#371's pipeline: a writer, then a separate second pass) land in #385's PR as ordinary `ell.tsv` rows.
- 2026-11-28 (kyukhin, #385, on the reviewer's answer to his sample; Claude's read in a separate session, accepted by kyukhin). The sample: A, corpus rows that replace a generated sentence, 43 of 50 ok; B, corpus rows of skipped cells, 44 of 46; C, re-read rows, 22 of 30. No corpus row showed a wrong form for its cell. The decisions, by the reviewer's patterns:
  - pattern 1: the drill asks the form the cell's example shows; when the example shows a variant of the cell (βαριόμουνα, not βαριόμουν), the variant is the right option, and the other forms of the cell stay out of the options (built by #389: 0132, "The form the example shows (#389)");
  - patterns 2 and 3: a corpus row replaces a generated one only when it is self-contained (no pronoun without an antecedent, no speaker tag or speech frame, no archaic or dialect word) and at least as good for a learner; every corpus row is checked again with this rule, looking hardest at transcripts, old literature and textbooks ("The replacement rule");
  - patterns 4 and 5: every re-read row is checked again, against its old skip reason and for the crutches the review found ("How the data was made");
  - pattern 6: one rule for corpus and generated rows: a passive in its real everyday sense outside the list gloss is accepted (ασκούμαι "exercise", αφαιρούμαι "get distracted"), slang is not. The skips that cite a sense outside the gloss (about 490 lines of `ell-skipped.tsv`) are re-read in #388, not in #385;
  - final ν: both spellings stay (δε θέλεις, το γιατρό);
  - the review round goes into "How the data was made": the sample's result, the point fixes, the two re-check passes;
  - one more sample for kyukhin before the merge: 20 corpus rows and 30 re-read rows from the re-checked data, by Open question 29's procedure.
- 2026-11-29 (kyukhin, #385, on the reviewer's answer to the review round's questions; Claude's read in a separate session, accepted by kyukhin):
  - the drill asks the shown form for every source, read from the highlight, with no new column; the distractors stay (0132, Open question 17; built by #389). The 158 cells went to the reviewer, and wrong table orders (άκουγε before άκου) become #388's first fixes, which do not block #385;
  - the second sample is drawn by risk, not at random, and the bar stays 19 of 20 and 28 of 30 (Open question 31, below);
  - a fresh check of every rewritten Greek row, the reviewer's C sentences included, with the old skip reason in view. A rewrite that fails is not rewritten a third time (Open question 32);
  - `--no-skipped` for the second sample;
  - a textbook task line is a place to look, not a reason to send a row back (A4 and A44 stayed). The re-check's 121 backs for task lines are judged again.
- 2026-11-29 (kyukhin, #390): every form in both the simple and the continuous cell of one verb and person is judged under the aspect rule, and the table or the pair is fixed; πηγαίνω's eight Tatoeba pairs with θα πάω, να πάτε, να πάνε are `no` and their cells take checked sentences with πηγαίνω. The same PR carries #389's data task: υπογράφω's aorist εσύ takes a sentence with υπέγραψες instead of Tatoeba's «Υπόγραψες το συμβόλαιο;» (one pack, not two). It is backported to release/2.0 after the merge.
- 2026-11-29 (kyukhin, #390, Open questions 19 to 24, with Claude's reviewer's read in a separate session, which kyukhin accepted): the checker's verdicts stand, with ακούω's and γελάω's continuous imperative εσύ rejected too and the reviewer's sentence for περιμένω's continuous future αυτοί; the reviewer also read the 89 imperfect cells spelt like their aorist (all right) and the 27 cells whose master sentence the checker had not read (all right). Every aspect verdict is recorded, `ok` too (reason `aspect`), and the build fails when a cell spelt like its twin shows a sentence without one. In such a cell a checked row written for it comes before Tatoeba, so no reading round. The 6 generated rows take a `no` for their own cell. On release/2.0, master's 93 `no` verdicts on overlap cells are carried, with no unread pair shipping, and the twin rule goes there too; χωράω's noun sentences are fixed there only if 2.0's skip list can empty those cells.
- 2026-11-28 and 2026-11-29 (kyukhin, issue #388, milestone v2.1.0). A re-read takes the skip lines that cite a sense outside the list gloss, with the passive rule. A second checker pass follows, then a sample for kyukhin, then a new Greek pack. The issue's table puts the everyday form first in the cells of eight verbs. πετιέμαι changes only if its gloss is "jump up, butt in". Acceptance:
  - A writer judges every such skip again. A kept skip names what Greek says instead.
  - No slang ships.
  - The rule and the counts are in 0134.
- 2026-12-05 (kyukhin, #417): on a Definition screen the examples are in the language that the user learns. Each example has its translation in the UI language under it, smaller. Example: with Greek learned and an English UI, wait (an English headword of En–El) shows Greek sentences with περιμένω highlighted and English under them. Not in the UI language.
- 2026-12-06 (kyukhin, #417, Open questions 33 to 35, as recommended): kyukhin approved the spec. An English headword shows the examples of its translations, kept when their translation holds the headword. #417 changes no data. With no sentence in the learned language, the screen shows no Examples section. The translation line is smaller everywhere, in learning's sheet too.
- 2026-12-09 (kyukhin, #388, on the reviewer's read of this spec, Claude's read in a separate session, accepted by kyukhin). Approved, with the reviewer's edits:
  - PR A, the table order, goes into 2.1.0. PR B, the re-read, starts in parallel, with the cutoff 2026-12-16 (Open question 36).
  - PR A gains three cells: παρακαλώ's present εγώ, and ερευνάω's present εγώ and εμείς (0136).
  - 21 generated sentences show the old first form. Each changes one word, as the reviewer wrote it, and its translations stay (Open question 37).
  - The four αναζητάω skips stay, with a new reason. No writer or checker reads them.
  - PR A's pack cut also changes the glosses of παρακαλώ and σχεδιάζω (0130). The return of corpus row 3000002254 waits for 2.2.0 (Open question 39).
  - The active lines stay out (Open question 38). No ticket follows until #388's sample shows that rows in a passive's own sense read well.
  - PR B's writer gets #395's lessons and the verb's passive rows that ship.
  - A bodily function joins the slang rule. A new rule keeps the skip when a Greek adult hears the slang or sexual sense first (Open question 40).
  - Each sample row shows its gloss and its sense. A list of one line per verb goes with the sample. A bad sense sends all new rows of its verb back to skips.
  - When the second pass skips more than 30% of the rows, the round draws no sample and reports.

Design choices of this spec, for review:
- Greek examples ship in the Greek pack, English examples in the English lists pack; the bundle gains only empty tables.
- Examples are keyed by `WordKey` text, so the Definition screen and learning read the same rows, and nothing is stored in the user database. Drill cell keys (#364) are the one exception: they keep their capitals and are read with `examples(lang:word:limit:)`.
- Up to 5 per word, chosen and ordered by the build; the app does no ranking.
- Only Tatoeba's direct translations, never a translation of a translation (Open question 4).
- A sentence is linked by its exact forms (accents kept), not by folded keys.
- The pin is a committed subset of the export, since Tatoeba keeps only the latest one (as kaikki.org, 0136).
- The section sits above the inflection table (Open question 6).
- The Definition screen translates examples into the UI language and learning into the via language: the dictionary has no pair, learning always has one.
- Drill examples (#364, #365, approved by kyukhin on 2026-11-22):
  - the cell rows go into `example_word` under a cell key, and the source follows from the sentence id, so the format stays 4 and only `ell` changes (Open question 10, resolved);
  - the build's cell list is a Python port of 0132's rules, guarded by a Swift test on the committed pack;
  - a homograph whose other reading differs needs a checked reading (Open question 8, resolved);
  - real sentences come before generated ones;
  - the drill examples get a size budget of their own (Open question 9, resolved).
- Corpus sentences (#385, approved by kyukhin on 2026-11-28):
  - a fourth id range and a structured `author` field, so the format stays 4;
  - each document's licence taken from its own statement, not from BabyLM's column;
  - a corpus row serves a cell other than its own only with a verdict;
  - the generated rows it replaces stay as data;
  - (the review round, approved by kyukhin on 2026-11-30) a corpus row replaces a generated one only when self-contained, a rule the data applies, not the build's ranking.
  - (kyukhin, 2026-12-04, after CodeRabbit's review of PR #387) a CC licence stated without a version keeps the version current when the document was published, noted "version not stated" (Design, the licence check): 28 openbook.gr books, 326 corpus rows. Crediting the licence without a version, or leaving those rows out, was considered and not chosen.
- 2026-11-29 (kyukhin, #389, found in #385's review; Claude's read in a separate session, accepted by kyukhin): the drill asks the shown form for every source, read from the highlight, with no new column; the distractors stay (0132, Open question 17). Wrong table orders (άκουγε before άκου) are data fixes of #388, which do not block #389.
- Examples in the learned language (#417, approved by kyukhin on 2026-12-06):
  - The example language comes from the entry's two languages and the learned languages, the selected tab first. With no learned language, the example language is the UI language only when the dictionary has no other language.
  - An English headword of En–El shows the examples of its Greek translations. It keeps only those whose English translation holds the headword. #417 changes no data (Open question 33).
  - The screen shows no sentences of another language in place of missing ones (Open question 34).
  - The shared view gets one smaller translation line (Open question 35).
- The passive skips read again (#388, approved by kyukhin on 2026-12-09, with the reviewer's edits):
  - A classifier and a wider search select the lines. The issue's three-word search misses lines that name a sense with other words.
  - The re-read takes only passive cells, as the rule of 2026-11-28 says (Open question 38).
  - The new rows of a verb use the sense of its passive rows that ship, when that sense is outside the gloss. After #388 a verb can have two passive senses (Design).
  - The existing build, gates and tools do the work: `--add`, `--pairs` and `--sample --base`. No code changes.
  - Two PRs: the table order with its 21 changed rows and two glosses, and the re-read.

### Out of scope

Examples for Russian, Spanish and Arabic words (no lemmatizer for them in the app). Tatoeba audio (each recording has its own license). Speaking a sentence aloud, except in 0408's Dictation trainer. Searching sentences, or sentences in Search results. Reporting a sentence from the app. Translations through a third language. Exercises built from sentences, except 0408's Sentences trainer (cloze, build-a-sentence, 2.1.0 #147–#150). Examples for imported dictionaries without a language. Examples for English words outside the English lists: every English lemma at 3 examples each would take 12.5 MB, over the budget (measured).

## Design

### Depends on

| Spec | What E7 uses |
|---|---|
| 0129 | "Adding static data": a static step `Scripts/build_examples.py` with `SCHEMA` and `build(conn, cache_dir)` in `STEPS`; plain tables; a `data_source` row, never a `dict_metadata` row; inputs pinned in `Scripts/inputs.json`; sorted inserts, no timestamps; the size budget printed through `dbstat`. #213's `read` helper (one retry after an I/O error) for every read |
| 0136 | The Greek forms tables (`lemma`, `paradigm`, `form_link`) to link a token to its lemma; morphy (`morphy_exception`, `morphy_lemma`, and the rules of `Morphy`) for English; the top-500 verb ranking from FrequencyWords `el_50k.txt` (already pinned) for the gate |
| 0237 | Every file has every table; a file fills only its own rows. `Scripts/packs.json` row filters put the Greek rows in `ell` and the English rows in `eng-lists`. A new table bumps the format of every file, so the tables land with #240's format 4. `DictionarySchemas` maps a language to its pack schema. Tests install packs with `PackFixtures` (unit) and `-installPacks` (UI) |
| 0130 | `WordKey (lang, word)`: ISO 639-3 and the term as stored with only A–Z lowercased. `wordKey(for: EntryKey)` (#151) gives an entry's key. The English lists' terms (`wordlist_item`, series `cefr-eng`, #153) are the English words that get examples |
| 0131 | `ExerciseRunViewModel` builds each question just before it shows, with `isNew`; the feedback bar and its Continue are in `ExerciseView.swift`; `LearningPairs.via` gives a learned language's via |

### Placement and size

| Data | Where | Installed | Download (xz) |
|---|---|---|---|
| Greek examples: 10,810 sentences, 17,335 word links, translations in en, ru, es, ar | Greek pack `ell` | 2.34 MB | 0.68 MB |
| English examples: 28,718 sentences, 33,485 word links for 7,458 list words, translations in ru (24,450), es (20,970), ar (5,294), el (3,876) | English lists pack `eng-lists` | 6.90 MB | 2.31 MB |
| The three tables, empty | Bundle and `empty-pack.sqlite` | 12 KB each (one page per table) | — |
| All examples | | 9.24 MB | 2.99 MB |

- Measured on the prototype's tables (`dbstat`; `lzma` preset 6, as 0237 compresses). The Greek pack (0237: 55.1 MB installed, 10.7 MB to download, before E3's lists) grows by 2.34 and 0.68 MB; the English lists pack (0237: about 1.9 MB installed, 0.6 MB to download) by 6.90 and 2.31 MB. The App Store download does not change, and the English examples reach only users who learn English (kyukhin, 2026-11-04).
- Budget (#134): the example tables of all files together ≤ 10 MB installed: 9.24 MB, 0.76 MB to spare. If a refresh goes over, its PR keeps 4 English examples per word (5.78 MB, measured) and says so.

### Data: tables

DDL in `SCHEMA` of `Scripts/build_examples.py`. Every file gets them (0237), so the unit tests' `TestDictionary.make` copies them with the rest of the schema.

```sql
-- One row per Tatoeba sentence used as an example.
CREATE TABLE example_sentence (
    id      INTEGER PRIMARY KEY,   -- the Tatoeba sentence id (stable across exports)
    lang    TEXT NOT NULL,         -- ISO 639-3 of the sentence: 'ell' or 'eng' (the pack filter)
    text    TEXT NOT NULL,         -- NFC, otherwise as Tatoeba has it
    author  TEXT NOT NULL          -- Tatoeba username
);
-- Its direct translations: at most one per language.
CREATE TABLE example_translation (
    sentence_id INTEGER NOT NULL,  -- example_sentence.id
    lang        TEXT NOT NULL,     -- 'eng', 'rus', 'spa', 'arb' (Tatoeba's 'ara'); 'ell' for English sentences
    id          INTEGER NOT NULL,  -- the translation's Tatoeba id
    text        TEXT NOT NULL,
    author      TEXT NOT NULL,
    PRIMARY KEY (sentence_id, lang)
) WITHOUT ROWID;
-- A word's examples, in display order.
CREATE TABLE example_word (
    lang        TEXT NOT NULL,     -- WordKey.lang
    word        TEXT NOT NULL,     -- WordKey.word: a lemma or headword as stored (NFC; A–Z lowercased); a drill cell key (#364), not lowercased
    ord         INTEGER NOT NULL,  -- 1…5
    sentence_id INTEGER NOT NULL,
    form_start  INTEGER NOT NULL,  -- the highlighted form: offset in Unicode scalars of the NFC text
    form_length INTEGER NOT NULL,
    PRIMARY KEY (lang, word, ord)
) WITHOUT ROWID;
```

- A word's examples are one primary-key prefix read of `example_word`, then the sentences by `id` and their translations by `(sentence_id, lang)`. No other index, no `ANALYZE` (0129).
- `data_source` row: `tatoeba`, kind `example_sentences`, "Tatoeba (example sentences)", version `export 2026-10-31`, license `CC BY 2.0 FR`, url `https://tatoeba.org`. It goes with the rows into both packs (0237 lets a `data_source` row sit in several files).
- `Scripts/packs.json`: `example_sentence` and `example_word` where `lang = 'ell'` → `ell`, where `lang = 'eng'` → `eng-lists`; `example_translation` by its sentence's language (`sentence_id IN (SELECT id FROM example_sentence WHERE lang = …)`), to the same packs; the `tatoeba` `data_source` row → both. If T1's filter format takes only `column = value`, `example_translation` gets a `sentence_lang` column instead, with a History line. The cut's check that every row lands in exactly one file covers the three tables.
- **Format** (kyukhin, 2026-11-04). The three tables land empty in format 4 with #240 (0237 T1): #240 adds `build_examples.py` with its `SCHEMA` and a `build()` that writes nothing, registers it in `STEPS`, and puts the filters above in `packs.json`. #177 then fills the rows, which changes only the `ell` and `eng-lists` versions: an update of those packs, never a format bump that would make every user download every pack again (0237, "Format rule").

### Pipeline (#177)

**Source and pin.**
- Tatoeba publishes its exports every Saturday at 06:30 UTC and keeps only the latest (downloads.tatoeba.org/exports). As with kaikki.org (0136), a URL plus hash cannot pin it, so the committed subset is the pin.
- Subset: `Scripts/data/tatoeba-20261031/` in Git LFS (`.gitattributes` gains `Scripts/data/tatoeba-*/*.xz`). Two projections of the export with no quality filter, so a filter change needs no new subset. Each has `sentences.tsv.xz` (`id`, `lang`, `text`, `author`), `links.tsv.xz`, `tags.tsv.xz` (the tags of its sentences) and `natives.tsv.xz` (its authors who declare level 5 in a sentence's language):
  - `ell-*`: every Greek sentence and every eng, rus, spa and ara sentence directly linked to one: 75,127 sentences, 42,276 links, 31,113 tags; 1.39 MB (xz preset 9, measured with every native speaker of ell, eng and rus, an upper bound);
  - `eng-*`: every English sentence directly linked to a rus, spa, ara or ell one, and those translations: 1,728,400 sentences, 1,198,407 links, 596,390 tags, 2,598 natives; 24.8 MB (sentences 19.2, links 4.4, tags 1.2).
  - 26.2 MB in all, once per snapshot (0136's kaikki subset is 19.1 MB).
- `Scripts/inputs.json` records the export (date 2026-10-31, every file's URL, size and sha256, below) and each subset file's sha256, checked by `inputs.committed()` before use. The step works offline.
- `build_examples.py --refresh` downloads the current export files, writes a new dated subset and its `inputs.json` entry. A refresh is a reviewed PR of its own, and the report's diff shows what changed.

Export of 2026-10-31 (`Last-Modified` Sat, 31 Oct 2026 06:39–06:59 GMT), 22 files, under `https://downloads.tatoeba.org/exports/per_language/`:

| File | Bytes | sha256 |
|---|---|---|
| `ell/ell_sentences_detailed.tsv.bz2` | 817,801 | `9e724855f0c0fc44e2a46762f628fe4ee8849ac54e9a4043f6e86b50e7d7ae44` |
| `ell/ell-eng_links.tsv.bz2` | 192,619 | `c4220bfa0c57d852716aa090eb995374cbcd36a65bdb42f2e281ade31579af46` |
| `ell/ell-rus_links.tsv.bz2` | 39,818 | `e28cfbc546802c3a50d845f183e83609ad217e744abda86d89a7ab0534f9680a` |
| `ell/ell-spa_links.tsv.bz2` | 19,423 | `9d8b26ffdb97b7e0399fbbc2d975ced5bf113c46ac9bbd15be5f174af30dd1b0` |
| `ell/ell-ara_links.tsv.bz2` | 2,383 | `544a8a75b7e04d43c7df37de72c4981174896e3eba012262a18fbd44c4b74f83` |
| `eng/eng-rus_links.tsv.bz2` | 5,011,078 | `a732da5398ea5026aca8aabe2a0d588f42a2139a17347fc7b6ec8e16f528467b` |
| `eng/eng-spa_links.tsv.bz2` | 1,761,958 | `13bcf23b8890f9666d30c0e1c03ab4fc3e6be9fa5f8dbb587a4cd5f61e167b8f` |
| `eng/eng-ara_links.tsv.bz2` | 299,441 | `20f4671b42bbbcb037fb7498519096d8a90053d34274c58aae9d3c103fcada93` |
| `eng/eng_sentences_detailed.tsv.bz2` | 34,969,370 | `7d8a98a1322c63eb62199b0e928efc5b9afbf8f4bb9bc4b60ebde1ea99a30cda` |
| `rus/rus_sentences_detailed.tsv.bz2` | 23,620,785 | `16e6147510b4f09f97636940aaf674dee68a47910276c9a122e81453527eb329` |
| `spa/spa_sentences_detailed.tsv.bz2` | 9,521,526 | `8ebe95f5a71651c9407606e898fa59efe43295c461d24d32c1804a5dd908e67e` |
| `ara/ara_sentences_detailed.tsv.bz2` | 1,213,294 | `d6f188e382e437d0632f2bdcad23941acd9bf7eba984069327977b84837f411d` |
| `ell/ell_tags.tsv.bz2` | 4,633 | `c85217922d10ecf4d171a69e78b8965908317104a126b10f6f3310b73f882a0e` |
| `eng/eng_tags.tsv.bz2` | 2,338,387 | `b681bd2a38453765464a69e3da61f1adb1e2e54914b571a7960e4f5cf7c9751d` |
| `rus/rus_tags.tsv.bz2` | 254,344 | `a16d7ad9f873d528b0061547a2ff7fed8a80da5dc63ca425e9159f811aab0413` |
| `spa/spa_tags.tsv.bz2` | 70,726 | `27753b89b9b74e1f4ebc0d8fe676386dd4f32e496852dfebdb859fa9394900a4` |
| `ara/ara_tags.tsv.bz2` | 4,435 | `f31a67a0ac99762c3a4bf657d84c6cff5a095d0e4bc5f34526ce0f13054a5115` |
| `ell/ell_user_languages.tsv.bz2` | 3,641 | `9db1d182ffe506e4d8612c3f1195d8d1ddda169428a7f15646809aff769db422` |
| `eng/eng_user_languages.tsv.bz2` | 291,815 | `8fe1e08ec64e4ff76a9b642e5a77db950ae09513c6a72af78de290c81c6c323e` |
| `rus/rus_user_languages.tsv.bz2` | 28,027 | `4a344119972443d01b1270b065a265b5d04f6548a58286f06b98f857a049c012` |
| `spa/spa_user_languages.tsv.bz2` | 39,725 | `1324a9a46e1469b3dfcee91244b23f93be830147acef921ba8d86b7eb8ed1cba` |
| `ara/ara_user_languages.tsv.bz2` | 15,552 | `9975fabe921f3033ad135e5954a900b2c6f3141f82a41b35643cbb5c978124d9` |

**Steps** (`build(conn, cache_dir)`, after `build_forms`, `build_morphy` and `build_wordlists`, whose tables it reads):

1. **Sentences.** A Greek sentence is a candidate when, in this order (drops measured on the build of 2026-11-08):
   - it has an author: an orphan has no one to credit (476);
   - it has no blocking tag (315);
   - it has at most 15 words (911);
   - it has a usable English translation (11,413: most link only to other languages; 297 English translations have no author, 15 are tagged).
   - 29,870 candidates remain.

   An English sentence is a candidate when it has an author (44,402 of 2,040,024 have none, most of them Tanaka corpus sentences), no blocking tag (1,037), at most 15 words (73,557) and at least one usable direct translation into rus, spa, arb or ell: an example for learners whose UI or via is one of those.
2. **Translations.** Tatoeba's direct links only, both directions. Per language the first usable one (author, no blocking tag), by: author declares that language native, then lowest id. Candidates with Russian: 3,172, Spanish 1,865, Arabic 264 (the build of 2026-11-08).
3. **Tokens.** Runs of letters and marks, an inner apostrophe kept (`[^\W\d_]+(?:['’][^\W\d_]+)*`), each with its start and length in Unicode scalars.
4. **Keys.** A token, lowercased (Python `str.lower()`) and NFC, gives:
   - the `word` of every lemma it is a cell of (`paradigm`), the lemma's own word, or one of its link pages (`form_link`): έγραψα → γράφω, πάει → πάω;
   - the token itself, as written or lowercased, when it is a headword of El–En · FD or El–En · WN: μέρα keys μέρα as well as its lemma's forms.
   - **A Greek list word** (#339, kyukhin 2026-11-17): a token that is, as written or lowercased, a one-word term of the Greek lists (`wordlist_item` of series `ky-ell`) keys that term, itself when it is a headword, and of its lemmas only the verbs. So αυτό keys αυτό, not αυτός, and ο no longer shows sentences with η, τον or τα, which are list words of their own; πάω keys πάω and πηγαίνω, γράφω keeps έγραψα (no list word), and είμαι keeps είναι. A list word's examples are keyed by its term (`WordKey`, 0130), so learning shows them in the word's own form. A term's spellings are the term and its cleaned spellings (0130, linking rule 2) that are one token: στη(ν) is στη and στην, Γεια! is Γεια; a term with a space, (ένα) σωρό, has none. Tokens that are no list word key as above. English is unchanged.
   - Exact, not folded: folding finds one more top verb (429), but makes πότε (when) an example of ποτέ (never). Measured: 5,980 keys with an example, 2,958 of them with 3 or more; 5,511 of the 51,230 Greek headwords have examples.
   - English: the keys are the one-word terms of the English lists (`wordlist_item` of series `cefr-eng`, #153), lowercased; 8,431 words (the one-word terms of #153's lists, the build of 2026-11-08). A token of a–z letters, lowercased, keys every morphy lemma of it (the rules of 0136's `Morphy` on `morphy_exception` and `morphy_lemma`, mirrored in Python) and itself, when that is a list word: went, going, goes and gone key go. Measured: 7,496 list words have an example, 6,662 have 3 or more.
5. **Choice**, per key. Rank the sentences that contain it by:
   1. the author declares the sentence's language native (Tatoeba level 5; 26,815 of the Greek sentences);
   2. more of eng, rus, spa, arb translated;
   3. 3 to 10 words before others;
   4. lower Tatoeba id.

   English ranks the number of translations first, then the native author: nearly every English candidate has a native author, and the vias of English (Spanish, Greek) are the rarer translations.

   Then take, in that order, one sentence per new form first, then the rest, up to 5. So γράφω shows έγραψε, έγραψα, γράψω, γράψε, γράφω, and go shows go, going, went, goes, gone. The highlight is the first token of the sentence that gave the key. A Greek list word that is no verb shows its own forms (its term's spellings) first, in that order, and other forms only fill up to 5 (#339): ο shows ο, not των, τη, τες. A list word that is a verb keeps one sentence per form; when that pass leaves its own form out, its best own-form sentence leads and the last pick drops: λέω shows λέω, then είπε, πω ….
6. **Credit.** The `data_source` row.

**Gates** (`build()` raises, so the build fails):

| Gate | Measured |
|---|---|
| Top-500 Greek verbs (0136's ranking) with 3+ examples ≥ 85% | 429 of 500, 85.8% (the build of 2026-11-08). Many of the 71 misses are participles tagged as verbs (καλεσμένος, δεμένος) or rare in Tatoeba (ερευνάω, κανονίζω). 476 have at least one. Top-500 nouns with 3+: 434 (reported, not gated) |
| Every Greek sentence stored has an English translation; every English one has a translation into rus, spa, arb or ell; every stored text has an author | holds |
| English list words with 3+ examples (reported, not gated) | 6,662 of 8,431; 7,496 have at least one |
| Every span lies inside its text, and its token gives its key | holds |
| No stored sentence or translation has a blocking tag (checked again on the output) | 0 |
| Example tables ≤ 10 MB in the full file | 9.31 MB (Greek 2.34, English 6.98) |
| Every translation and word row points at a stored sentence | holds |

**Report** `Scripts/reports/examples-qa.md`, rewritten by every build and committed: the export date and hashes; counts per filter; candidates and translations per language; the coverage gate with the missing verbs listed; the list-word rule against the keys without it, on the same candidates (keys that gain, lose or change examples, the 20 that lose the most sentences) and #339's cornerstone words with how many of their examples show their own form; the blocking tags hit; samples (γράφω, είμαι, σπίτι, καλός, μέρα; go, house, write, good); table sizes and a sha256 of each table's rows in key order.

**Reproducibility.** Sorted inserts, no timestamps; `build_dictionaries.py --verify` and `cut_packs.py --verify` (0237) prove the files byte-identical. `build_examples.py --self-check` runs offline on `Scripts/fixtures/tatoeba-sample/` (about 30 lines in the subset's format, with a small forms fixture): a tagged sentence and a tagged translation, an orphan, a 16-word sentence, a Greek sentence without English, γράφω in six forms (five kept, the new forms first), μέρα, πότε and ποτέ, the list words η, γράφω, πάω and στη(ν) (#339: Η keys η, not ο; πάω keys πηγαίνω too; στην keys στη(ν)), two Russian translations by a native and a non-native author; went, going and gone keying go, an English sentence without any translation (dropped), an English word not in the lists fixture (no key). It builds twice and requires equal table hashes, as `build_forms.py --self-check` does.

### Reading (#178)

- `DatabaseService.examples(for key: WordKey, limit: Int = 5) async throws -> [ExampleSentence]`:
  - the schema is `DictionarySchemas.examplesSchema(for: key.lang)`: `ell` → `ell`, `eng` → `eng_lists`, nil for every other language → `[]` without a read;
  - one `read` (with #213's retry): the `example_word` rows by `(lang, word)` in `ord` order up to `limit`, joined with `example_sentence`; then the translations of those ids;
  - a missing pack reads its stub (0237), so the result is `[]` with no special code.
- Models (`Models.swift`, pure):
  - `ExampleSentence { id, lang, text, author, form: Range<Int>, translations: [ExampleTranslation] }`, `ExampleTranslation { lang, text, author }`;
  - `ExampleText.translation(for:uiLanguage:)`: the Definition screen's rule in Behaviour; the UI language as ISO 639-3 (en → eng, ru → rus, es → spa, ar → arb, el → ell, the inverse of `SettingsViewModel.languageNameKeys`);
  - `ExampleText.learningTranslation(for:via:meanings:) -> ExampleTranslation?`: the translation whose `lang` is the via; else, when `meanings` differs from the via (a limited pair), the one in `meanings`; nil when there is none or the sentence is in the via itself; `ExampleText.forLearning(_ examples:, via:, limit: 3)`: those with a via translation first, in the build's order otherwise;
  - `ExampleText.sentence(_:)`: an `AttributedString`, the form bold and tinted; the sentence's runs carry its language (`el` for Greek), so VoiceOver reads them with the Greek voice, as #144's cells do. A span that does not fit the text (never, per the gates) gives the plain sentence;
  - `ExampleText.byline(_:translation:bundle:)` and `accessibilityLabel(_:translation:bundle:)`, resolved through the in-app language's bundle (`LocalizationManager.localizedBundle`), as `FormCaption` does.
- Layering: SQL only in `DatabaseService`; the choice of translation, the highlight and the byline are pure and unit-tested; views render what they are given.

### Definition screen (#178)

- `DefinitionViewModel` gains `@Published private(set) var examples: [ExampleSentence]` and `loadExamples()`: `wordKey(for: EntryKey(entry))` (E3 #151), then `examples(for:)`. It runs in the view's `.task`, as `loadInflection` does. A failed read leaves the screen without examples, as for tables.
- `DefinitionView.swift` gains `ExamplesSection` (title, rows, the More button) and `ExampleSentenceView` (one example), which learning's sheet reuses. Both are shared from this file, as `ReadingModeToolbarButton` is. The UI language comes from the view's `\.locale`, which the app root sets.
- **VoiceOver**: each example is one element, read as "Έγραψα ένα τραγούδι για σένα. I wrote a song for you. From Tatoeba: Zeus and Shishir." The section title is a header; More is a button.
- **Arabic**: the section mirrors. A Greek or English sentence keeps its own direction; the byline is a composed string, so it starts with U+200F and the usernames are wrapped in FSI…PDI (#119).
- **iPad, Dynamic Type**: the same column inside the screen's scroll view; every line wraps, nothing is truncated.

### Examples in the learned language (#417, approved by kyukhin on 2026-12-06)

Behaviour gives the rules. This section tells how the code applies them. Logic stays out of the views. The choice of language, the translation words, the check and the order are pure functions with unit tests. `DatabaseService` holds the SQL.

- **Pure logic** (`Models/Models.swift`):
  - `ExampleText.exampleLanguage(headword:translation:learned:selected:uiLanguage:) -> String`: Behaviour's four steps, with ISO 639-3 codes. `translation` is the source's second language (`SpeechService.translationLanguage(forSource:)`). It is nil for WordNet and for imports. A translation language equal to the headword's language counts as nil. `learned` is `settings.learningLanguages`, and `selected` is `settings.learningLanguage`, as `LearningLanguages.chosen(stored:learned:)` reads them.
  - `ExampleText.translation(for:uiLanguage:other:)` replaces `translation(for:uiLanguage:)`. It returns the first of these that applies:
    1. For a sentence that is not in the UI language: the translation in the UI language.
    2. For a sentence in the UI language: the translation in `other`, the entry's language that is not the sentence's language. `other` is nil for a one-language source.
    3. English, unless the sentence is English.
    4. None.

    `learningTranslation(for:via:meanings:)` does not change.
  - `ExampleLinks.translationWords(_ definition: String) -> [String]`: an entry's one-word translations, in the order that the entry lists them. It reads the definition line by line:
    1. It skips part-of-speech headers and example lines, as `Gloss.short` step 1 does.
    2. In a sense line, it keeps the text before " — " (a WordNet sense).
    3. It drops text in parentheses.
    4. It splits the line at commas and semicolons and trims each item.
    5. It keeps an item that is one word by the build's token rule (Pipeline, step 3), in NFC. It keeps each word once.

    En–El · FD's wait gives περίμενε, περιμένω. "μένω στο ίδιο μέρος, περιμένω — stay in one place …" gives περιμένω. "σπίτι (το χτίριο), οίκος, στεγάζω" gives σπίτι, οίκος, στεγάζω.
  - `ExampleLinks.tokens(_:) -> Set<String>`: the build's token rule, lowercased, NFC.
  - `ExampleLinks.pick(_ candidates: [(word: String, examples: [ExampleSentence])], headwordLang: String, headwordForms: Set<String>, limit: Int = 5) -> [ExampleSentence]`:
    1. It keeps an example when its translation in `headwordLang` has a token in `headwordForms`.
    2. It ranks the words by the number of examples that they keep, most first. Words with equal numbers keep their given order.
    3. It takes the kept examples word by word, each word's examples in the build's order, up to `limit`. It takes each sentence once.
- **Reads** (`DatabaseService`, each one `read` with #213's retry):
  - `translationDefinitions(of:from:to:sourceOrder:) -> [String]`: it reads the definitions of `word` in the installed dictionaries whose `dict_metadata` row goes from `from` to `to`, and the imports that record both languages, as 0131's `meanings` reads a pair's dictionaries (#208). It matches `word` by its stored spelling with `COLLATE NOCASE`, as entry keys do. The order is `sourceOrder`: Dictionary Order, enabled first, as `LearningPairs.sourceOrder` gives it. It runs one query per file that holds such a dictionary. For En–El, that file is the Greek pack.
  - `examples(for keys: [WordKey], limit: Int = 5) -> [WordKey: [ExampleSentence]]`: it reads the examples of several words of one language in one read: `example_word` by `lang` and `word IN (…)`, its primary-key prefix. It then reads their sentences and translations as `examples(for:limit:)` does. It reads in chunks of 500 words, as `meanings(of:)` does. For the English list words, En–El gives at most 38 translation words (measured: median 2, and at most 7 for 90% of them).
  - `headwordForms(of:lang:among:) -> Set<String>`: the tokens that are the word or one of its forms.
    - English uses `Morphy`, as the English form step does (#143). A token is a form when `Morphy.analyses(of:exceptions:lemmas:)` gives the word as a base: waited and waiting give wait, and went gives go. The read runs `morphyExceptionSQL` for each token and one `morphyLemmaSQL` (in chunks of 500) for the rule bases of the tokens whose exceptions or rule bases hold the word: no other token can give it.
    - A language with forms tables (0136: `lemma`, `paradigm` and `form_link` by `lemma.lang`, Greek in 2.0) uses the forms of the word's lemmas: the cells and the link pages (`form_link`) of the lemmas spelt as the word, as the build keys a token, in the forms tables of every installed file, and the word itself. The read lowercases them in NFC and compares them exactly, as the build keys examples. It does not fold them: πότε is no form of ποτέ.
    - Any other language uses the word itself, lowercased. So does a word without a lemma.
- **`DefinitionViewModel`**:
  - `loadExamples(uiLanguage:)` replaces `loadExamples()`. The view's `.task` passes the ISO 639-3 code of its `\.locale` (`LearningPairs.code(ofUILanguage:)`, as `ExamplesSection` computes it today). A language switch rebuilds the screen (`.id(language)`), so the examples load again.
  - It gets the example language from `exampleLanguage`, with the entry's two languages, the learned languages and the selected tab.
  - When the example language is the headword's language, it reads `examples(for: wordKey)`, as today.
  - Otherwise, it does these steps (three or four reads, no write):
    1. `translationDefinitions` from the headword's language into the example language.
    2. `translationWords` of each definition, in order, each word once.
    3. `examples(for keys:)` with their `WordKey`s in the example language (only A–Z lowercased, 0130).
    4. `headwordForms` for the tokens of those examples' translations in the headword's language.
    5. `pick`.
  - `examples` becomes `[ShownExample]`, each with its translation from `translation(for:uiLanguage:other:)`. `ExamplesSection` renders them and chooses no translation.
  - **A failed read** (#422): a failed `wordKey` or example read leaves the screen without examples, as today. It also clears the examples on screen, unless they are in the language that the call found. So a failed reload never leaves examples of the old language. Learn (`answer`) and Practise (`answerPractise`) reload alike. Practise also reloads when `refreshLearning` fails after `learn(language:)`, because the language is learned already.
  - **Late results** (#422): each `loadExamples` call takes a number. A call publishes its result, or its clearing, only while its number is the latest. So a slow older load never replaces a newer one.
- **`ExampleSentenceView`** (`DefinitionView.swift`): its three fonts become static constants (`sentenceFont` `.body`, `translationFont` `.subheadline` in place of `.body`, `bylineFont` `.caption`), and the translation stays `.secondary`. Identifiers, the VoiceOver label and the Arabic layout do not change. Learning's `ExampleSheet` and the drill's panel (0132) use the same view.
- **Learning**: `ExerciseRunViewModel` and the sheet do not change.
- **Other languages**: this code names no language. A learned language gets examples here when its pack holds its example tables (`DictionarySchemas.examplesSchema`) and a dictionary goes from another language into it. Its headword check uses forms tables when the language has them, else the exact word. Only English uses `Morphy`.
- **Data**: none. #417 changes no table, column, pack version or format. Format 4 stays, and `ell` and `eng-lists` stay as published. Size: 0 bytes.
- **Measured** (the counts in Behaviour): a Python prototype of `translationWords` and `pick` ran on the full build of 2026-12-02. It used the token rule of `Scripts/build_examples.py` and its `EnglishWords` for morphy. The prototype lives only in the scratchpad, outside the repo.

### Learning (#178)

- `ExerciseRunViewModel` (`LearnViewModel.swift`): when it builds a question, it reads the word's examples once per run and word (`examples(for: card's WordKey, limit: 5)`, kept by `WordKey` for the run) and publishes `sheetExamples = ExampleText.forLearning(_:via: pair.via, limit: 3)` for the language's `LearningPair` (0131), with `learningTranslation(for:via:meanings:)` for each. The read is one primary-key lookup and ends before the question shows, so the bar never changes after it appears.
- After grading the first answer to a question with `isNew`, it sets `showsExampleSheet` when `sheetExamples` is not empty. The bar's Example button sets it too. Continue on the sheet calls the same `continue()` as the bar's; a swipe down only clears `showsExampleSheet`.
- `ExerciseView.swift`: `ExampleSheet` (the result line, the word, `ExampleSentenceView` for each example, Continue), presented with `.sheet`, detents `.medium` and `.large` (`.large` at accessibility text sizes, Continue in a bottom bar); the bar's Example button when `sheetExamples` is not empty.
- E4's data does not change: no new setting, table or log field.

### Licenses

- Tatoeba sentences are CC BY 2.0 FR. Tatoeba's terms of use: reuse "is only allowed if the name of the author is cited" (6.2), and "it is your responsibility to quote the author of the sentence" (6.5). Some sentences are also CC0; the app treats all as CC BY.
- So each example names the author of every text it shows: the sentence and the translation. Translation authors differ from the sentence's in 83% of the English translations (measured), hence the two names in the byline.
- Orphan sentences and translations (no author in the export) are never used.
- Texts are shown unchanged (only NFC), so no notice of changes is needed.
- Credits names Tatoeba, the license and tatoeba.org; the `data_source` row records the same. The committed subset keeps every author.
- The dictionaries already ship CC BY-SA 3.0 and 4.0 data with attribution in Credits; CC BY 2.0 FR asks no more than that.
- Build input only, nothing shipped: FrequencyWords for the gate (CC BY-SA 4.0, as in 0136).

### Drill examples (#364, #365; approved by kyukhin on 2026-11-22)

Figures marked "measured" come from a prototype run on 2026-11-22 (scratchpad, not committed). It used:
- the Greek pack of master `63e7bda` (`ell-a94e8f99ecb8`);
- the Tatoeba subset of 2026-10-31: 29,870 Greek candidates after this spec's filters, 11,259 of them already in the pack;
- the kaikki subset of 2026-10-01 (0136);
- Python 3.15.2 and SQLite 3.54.1.

**Cells.** A cell is what one drill question asks: a verb, a facet and a person (0132).
- The build's cell list is exactly the drill's:
  - the verbs are 0132's session pool over the three Greek lists, `droppingSharedPassives` included;
  - the cells of each verb are every (facet, person) that `ConjugationQuestionBuilder.questions(verb:level: .b2)` lists. That means every tense up to B2 in both voices, an impersonal verb in αυτός only, never the cited cell, and never a question without three distractors.
- A cell's forms are `DrillVerb.forms(facet, person)`: the table's own forms (γράφτηκα, γράφηκα) and the generated ones (θα γράψω, να γράψω, έχω γράψει, είχα γράψει, θα έχω γράψει, and θα είμαι from the θα/να fallback).
- Measured: 595 verbs (196 A1, 66 A2, 333 B1, as 0132 counts them) and 57,000 cells.
- **Key**: `<word>|<facet>|<person>`, in NFC. `<word>` is the card's word (0132: πηγαίνω for πάω, ντύνομαι for a passive link), `<facet>` is `ConjugationFacet.rawValue` and `<person>` is `Person.rawValue`. Example: `κάνω|imperativeSimple.active|2sg`. No Greek word has a `|`. The key keeps its capitals (`imperativeSimple`): it is not a `WordKey`, so the app reads it with `examples(lang:word:limit:)`, never lowercased. Elsewhere `example_word.word` stays `WordKey.word` (A-Z lowercased).
- **Port**: `Scripts/drill_cells.py` ports 0132's rules to Python, with the Swift names: the pool (`drillVerbs` with its link rule), `DrillVerb.make`, `ParadigmLayout.verbSlot` and `VoiceForms`, `ConjugationTense.forms`, `DrillLevel.facets` and the ask rule of `questions`. The prototype port gives the counts above. The Swift tests `testCellKeysAreDrillCells` and `testEveryCellInScopeHasASentence` catch drift (Test plan).
- Practise on a verb outside the pool shows no sentence (0132, Practise on any Greek verb). So does a voice the pool drills under another word: ντύνω's passive, drilled as ντύνομαι.

**Match rule** (does a sentence hold a cell?). The build tokenizes as in step 3, lowercased and in NFC. An elided clitic glued to its word is split off: σ'αγαπώ is σ' and αγαπώ. An elided θ' or ν' (either apostrophe, glued or before a space) only blocks (rule 3): it is never the θα or να of a compound form, which needs the whole word (kyukhin: exactly the asked form). So ν' ανεβαίνουν is no present and θ' ακούσετε no future. A cell form is the verb alone, or the verb with θα, να, an auxiliary (έχω … έχουν, είχα … είχαν) or θα with an auxiliary before it. A sentence holds the cell when it holds one of the cell's forms whole:
1. **Exact words.** Accents are kept, as for word examples. Only case is ignored, so a sentence may start with Θα or Κάνε.
2. **Compound forms.** Each word of the form comes in order, with only clitics between: μου, σου, του, της, μας, σας, τους, τον, την, τη, το, τα, τις, τες, με, σε, μ', σ', τ'. After να, μη and μην may come too. So θα σου γράψω, να μην το κάνεις and το έχω γράψει match. An adverb between does not: έχω ήδη γράψει.
3. **Particles.** A simple tense (present, imperfect, aorist, imperatives), a perfect or a pluperfect does not match after θα, να, an elided θ' or ν', ας or μη(ν), skipping clitics. μη(ν) blocks after να and as a prohibitive (decided 2026-11-22 after QA, as kyukhin's homograph rule keeps a found sentence only in the asked reading). θα έγραφα is no imperfect, να γράφω no present, θα έχω γράψει no perfect, Μην ανησυχείς and ας γράφει no present.
4. **Auxiliaries.** έχω or είχα with an aorist infinitive in the next 3 words, only clitics or one other word between, is an auxiliary. In έχει γράψει and έχει ήδη γράψει, έχει is not έχω's present αυτός, and θα έχω γράψει is not έχω's future; in έχει ένα γράμμα it is. The perfect itself still needs its words in order with only clitics between (rule 2).
5. **Homographs.** One spelling can fill several cells of a verb, or of two verbs, that rules 2 to 4 cannot tell apart. There are two kinds:
   - **Aspect only.** The two cells have the same person, voice and mood; only the continuous and simple forms share a spelling: κάνε, θα κάνουν, να κάνουν. One sentence serves both cells. Measured: 317 cells.
     - A simple-imperative cell takes no sentence whose form is the continuous imperative, unless both imperatives are one word (#365, the Tatoeba check, 2026-11-23). Wiktionary's table also lists μίλα and κράτα as simple imperatives, but **Μίλα** is no sentence for μίλησε, nor **Κράτα** for κράτησε; κάνε, both imperatives of κάνω, serves both cells. The check applies the rule with `no` verdicts (Checks, 4), not the match rule. "One word" means the two cells' asked forms are spelt alike: κάνε, and since #362 (kyukhin, 2026-11-23) σταμάτα, ξύπνα, παράτα, προχώρα and χαμογέλα, which 0136's `first` rows make the asked simple imperative. So the 13 `no` verdicts "Tatoeba check, form: … is the continuous imperative" on those five verbs' simple-imperative εσύ cells go, their sentences become usable there, and the sentence each cell then takes gets the rest of the Tatoeba check (Checks, 4). The two older `no` verdicts on σταμάτησε and ξύπνησε read as an aorist stay.
   - **Another reading.** The spelling also has another person, tense or mood:
     - γράφετε: present and imperative εσείς;
     - μίλησε: aorist αυτός and imperative εσύ;
     - διάβαζε: imperfect αυτός and imperative εσύ;
     - είναι: αυτός and αυτοί;
     - γραφόμαστε: present and imperfect εμείς;
     - πέστε: λέω and πέφτω.

     A found sentence counts for such a cell only with an `ok` reading verdict from the second model pass (#365, "Data files"). Otherwise the cell stays open, and #365 generates a sentence written for that reading. A Wiktionary or generated row's `check` `ok` is the verdict for its own cell, since the second pass checked it in that reading; a verdict in `ell-readings.tsv` for the same cell and sentence decides instead. For any other cell its spelling holds, the row needs a verdict like any found sentence. A `no` verdict keeps its sentence out of its cell whatever the cell is, homograph or not: the second pass also refused πείνα (the noun) for πεινάω's imperative (#365, after QA). Measured: 4,578 cells; 950 of them in the 2.0 scope, 396 of those with a found sentence to check. Without the rule the prototype gave the imperative μίλησε the sentence "Αυτός **μίλησε** για δέκα λεπτά χωρίς σταματημό."
6. **Highlight.** The highlight covers the form as the sentence writes it, from its first word to the verb, clitics included: Δε χρειάζεται **να μου το πεις** αυτό. Word examples highlight one token; a cell row may highlight several words.

**Choice** (one sentence per cell). Of the sentences that hold the cell:
1. Tatoeba first, then Wiktionary, then generated: real sentences come first.
2. A sentence with the cell's first form comes before one with another form: κάνε before κάμε. Since #389 the drill asks whichever form the chosen sentence shows (0132, "The form the example shows (#389)"); this rule keeps the table's first form wherever a source has a sentence with it.
3. Tatoeba sentences are ranked by step 5's rank: native author, more of eng, rus, spa and arb, 3 to 10 words, lower id. Wiktionary and generated sentences: the row written or translated for the cell (its `cell`) first, then 3 to 10 words, then fewer words, then the id (for Wiktionary the dump's order).
4. The highlight is the first occurrence in the sentence.

A sentence can serve several cells and is one `example_sentence` row. One that is already a word example is reused.

**Where it lives** (no new table). The cell rows go into the existing `example_word` table: `lang` 'ell', `word` the cell key, `ord` 1, `sentence_id` and the span. Sentences and translations are `example_sentence` and `example_translation` rows, as today.
- The table shapes do not change, so the format stays 4 (0237's format rule). `packs.json`'s `lang = 'ell'` filters put the rows in the Greek pack, and only the `ell` asset and its catalog row change (#364).
- The Definition screen and learning read headwords and list words, which never hold a `|`, so they never read a cell row.
- **Source by sentence id**, since a source column would need a new format:

  | Source | Sentence ids |
  |---|---|
  | Tatoeba | below 1,000,000,000 (the export's highest is 14,087,789) |
  | Wiktionary | 1,000,000,000 + n |
  | generated | 2,000,000,000 + n |

  n numbers each source's rows in the data file (below) in the order they were added. It is given once and never reused, so a row dropped later leaves a gap: the second pass dropped 50 of the 401 Wiktionary rows.
- A translation has its sentence's source, with one exception: a Wiktionary sentence's English is Wiktionary's, and its Russian is generated. The translations of a Wiktionary or generated sentence take its id as their `id`.
- `author` is "Wiktionary" or "LibreDict" for the texts not from Tatoeba, so every text keeps an author (the step's gate).
- Swift's `ExampleSource` reads the same ranges.
- Rejected for 2.0: a new `example_cell` table with a `source` column. It is cleaner, but it is format 5: the bundle, the stub and all five packs change, and every installed pack is downloaded again (0237). It can come in 2.x with the next format bump (Open question 10).

**Sources and licences** (kyukhin, 2026-11-22: CC0, CC BY or CC BY-SA only).
1. **Tatoeba** (#364), as above: CC BY 2.0 FR. Each text names its author. The candidates pass the same filters (an author, no blocking tag, at most 15 words, an English translation) and keep their direct translations.
2. **Wiktionary usage examples** (#365), from the senses' `examples` in the pinned subset `Scripts/data/kaikki-el-20261001.jsonl.gz` (0136). Nothing new is downloaded.
   - Taken: `type` "example" without a `ref`, with an English translation, on one line, in Greek letters, at most 15 words. Measured: 6,027 of the subset's 8,907 examples.
   - Never taken:
     - quotations (`type` "quotation" or any `ref`): third-party text from books and press, quoted as citations, which Wiktionary's licence cannot grant;
     - untyped entries, which are notes ("See related expressions").
   - **Content filter** (kyukhin, 2026-11-22): besides the filters above, an example is dropped for its content, as the generator's brief keeps generated ones neutral. Of the 597 usage examples that held a cell Tatoeba lacks, 196 were dropped before any translation: broken text 86 (a fragment, a misspelling, a lost accent), violence 41, offensive 33, politics 25, smoking 4, religion 4, quotation 2 (a citation typed as an example), brand 1. The second pass then dropped 50 of the 401 kept: 21 for content, 18 whose form has another reading than the cell's (a prohibition with μη(ν), an imperative, a homograph with no subject), 7 with broken Greek and 4 whose Russian it could not make right. 351 rows ship.
   - Licence: Wiktionary's text, and so kaikki.org's data, is under CC BY-SA 4.0 (also GFDL; we use CC BY-SA 4.0).
     - Attribution (kyukhin, 2026-11-22; CodeRabbit on #366): as for the word forms (0136). Credits names "Wiktionary contributors" with the source (via kaikki.org) and the licence; the `data_source` row records the source, its version and the licence (the table under "Credits and `data_source`"). The data file keeps each row's entry (`page`, the Wiktionary page the example is on in the pinned subset), so every sentence leads back to its page and that page's history of authors; the build checks the page against the pin.
     - Share-alike: the rows, with our translations of them, ship under CC BY-SA 4.0 in the Greek pack, as the word forms do (0136).
     - The Greek text and its English are Wiktionary's, unchanged but for NFC. Our Russian translation is marked as generated in the byline, as CC BY-SA 4.0 asks of changes.
3. **Generated** (#365): a model writes one sentence for one cell and translates it into eng and rus (kyukhin, 2026-11-22: the drill's two vias in 2.0; spa and arb come when a pair needs them). It is LibreDict's own data under CC BY-SA 4.0, like the grammar notes (0133). The model gets the cell and the list words, and no web content, so nothing comes from learning sites.

Other licensed corpora wait for 2.1, each with its licence checked first.

**Data files** (#365), plain text in Git (not LFS), so a PR shows every sentence:
- **`Scripts/data/drill-examples/ell.tsv`**: one row per Wiktionary or generated sentence. UTF-8, tab-separated, a header line, rows sorted by `id`. 1.5 MB for the 2.0 scope (#365 as built, 2026-11-23: 351 Wiktionary and 4,436 generated rows; the estimate was about 1.3 MB and 5,600 rows).

  | Column | Content |
  |---|---|
  | `id` | 1,000,000,001… (Wiktionary), 2,000,000,001… (generated) |
  | `source` | `wiktionary` or `generated` |
  | `page` | A Wiktionary row's entry in the pinned subset (the page it is on, checked against the pin); empty for a generated row (kyukhin, 2026-11-22) |
  | `cell` | The cell key it was written or translated for |
  | `text` | Greek, NFC. A Wiktionary row repeats the pinned text, which the build checks, so it cannot be edited by hand |
  | `eng`, `rus` | Translations. A Wiktionary row's `eng` is Wiktionary's own (checked against the pin). `spa` and `arb` columns are added when a pair needs them |
  | `model` | The generator's id and the date |
  | `check` | `ok`, or the second pass's reason |
  | `checked_by` | The checking model's id and the date |
  | `texts_sha256` | #371: what `check` was given on, the hash of the row's `text`, `eng` and `rus` ("B1 drill examples", "Verdicts tied to the text") |

- **`Scripts/data/drill-examples/ell-readings.tsv`**: the second pass's verdicts on found sentences of homograph cells, and the Tatoeba check's `no` verdicts on any cell (Checks, 4). Columns `cell`, `sentence_id` (a Tatoeba id, or a Wiktionary or generated row's id), `texts_sha256` (#371, below), `verdict` (`ok` or `no`), `checked_by` and `reason`, the second pass's reason (kyukhin, 2026-11-22).
- **`Scripts/data/drill-examples/ell-skipped.tsv`** (kyukhin, 2026-11-22): the cells with no natural sentence. Columns `cell`, `reason` (the generator's, confirmed by the second pass) and `checked_by`. A cell listed here counts as done for the 2.0 gate and stays without an example, even when a sentence holds its form another way (#365, after QA: 3 such cells, "Αν χρειαστείτε κάτι" is a subjunctive after αν, not χρειάζομαι's imperative εσείς). Lines of cells the drill no longer asks are stale: reported, never used.
- **`Scripts/drill_examples.py`** is the tool around them. The build never runs it and stays offline:
  - `--todo [--scope A2/A2] [--source FILE] [--out DIR]` lists the open cells of a scope (verb lists up to / tenses up to; A2/A2 is 2.0's): no row in a built file and not skipped, with what the generator needs: the cell, its form and spellings, the verb, its list term, meaning and level, the tense title, voice and person, its homographs and their other readings; with `--out` also the allowed words, one file per list level;
  - `--add <file>` appends generated or checked rows and gives them ids, the next of their source; a Wiktionary row without a `page` gets it from the pin;
  - `--sample 50` writes `Scripts/reports/drill-examples-sample.md`: 50 rows that did not come from Tatoeba, drawn with a seed taken from the data file's sha256, so nobody picks the sample.
- **The generator's brief**:
  - one sentence of 3 to 10 words, with the cell's form exactly once, in the cell's reading (tense, voice, person);
  - its other words from the Greek lists up to the verb's level (A1 for an A1 verb, A1 and A2 for an A2 verb), plus function words;
  - everyday, neutral content, with no real people, brands, politics or violence;
  - modern monotonic spelling;
  - faithful translations in English and Russian that keep the tense and person;
  - a cell with no sentence a Greek would really say in the cell's meaning is skipped with its reason, not forced (kyukhin, 2026-11-22): above all a passive of an active verb with no real use in that person.

  The rows record the model ids; this spec does not fix them.

**Checks** (#365):
1. **Form gate.** The build fails unless every Wiktionary and generated row:
   - holds its cell by the match rule (the build finds the span);
   - has at most 15 words, is in NFC and has both translations, eng and rus;
   - has `check` `ok` and an id in its range, the ids unique and ascending, and a text no other row has;
   - for a Wiktionary row, has the pinned text, English and page; a generated row has no page;
   - and every reading verdict is `ok` or `no` with its checker, every skip has its reason and checker.
2. **Second model pass.** A separate run, in a fresh context, checks each row:
   - the Greek's grammar and naturalness;
   - that the highlighted form has the cell's reading;
   - that each translation is faithful;
   - the vocabulary level and the content.

   A row that fails is generated again and checked again. The same pass writes the reading verdicts and confirms each skip.
3. **kyukhin's sample of 50**, in the data PR. He reads the Greek, English and Russian: every language the rows hold. If the sample has a wrong form or a wrong meaning, the cause is fixed, the rows it touched are generated again and a new sample is drawn. The `ell` release waits for his ok (0237, "Release").
   - First sample (kyukhin, 2026-11-23): every form matched its cell. Two rows were unnatural, a passive where a Greek says an active third person plural (φέρνονται) and a figurative aorist (αστράψατε), and one translation was wrong (παρουσιαστήκαμε is "we reported to", not "we introduced ourselves").
   - The cause fixed: the second pass checked again, with those patterns, all 828 generated rows of passive cells of active verbs and of -μαι verbs. 163 rows changed in place, keeping their ids (kyukhin's three among them); 19 were removed and their cells skipped. A new sample was drawn.
4. **Tatoeba check** (kyukhin, 2026-11-23). Every pair of a cell and the Tatoeba sentence it uses is checked by a model too, as a Wiktionary row is:
   - its Greek: errors and spelling (a sweep for δε μπορώ, μη ξεχάσεις, ΄ for ’);
   - the reading of its form, the cell's;
   - the content filter of the Wiktionary rows ("Sources and licences");
   - both translations the drill shows, English and Russian.

   A failure is a `no` verdict in `ell-readings.tsv` (the reason starts "Tatoeba check"). A Greek, content, English or Russian failure is the sentence's own, so it gets a `no` verdict for every cell the sentence serves; a form failure holds for its cell only. The cell then takes its next Tatoeba sentence, and that pair is checked in turn; this repeats until no unchecked pair comes up (#365, after QA: a check keyed by the sentence alone missed the cells that took a checked sentence later). A 2.0 cell left without one is generated or skipped like any open cell. As run: 996 `no` verdicts on 897 sentences. 646 sentences fail for themselves, in 708 pairs: content 293, Greek 244, English 87, Russian 22. 288 pairs fail on the form: mostly χώρα the noun in χωράω's imperative, and continuous imperatives in simple-imperative cells (rule 5). Drill rows from Tatoeba: 3,958 before the check, 3,602 after (3,429 sentences); in the 2.0 scope 2,284 before and 2,140 after. The 2.0 cells left without a sentence got 114 generated rows and 3 skips, and 2 more took generated rows already in the data file. 94 of the verdicts name a Tatoeba sentence that is no candidate (the build's filters drop it), so they are stale: reported, never used.

**Byline** (kyukhin, 2026-11-22). Every example names its source. Wiktionary is named as Credits names it in each language: Wiktionary, Викисловарь, Wikcionario, ويكاموس, Βικιλεξικό.

| Sentence | Translation shown | Byline (en) | VoiceOver (en) |
|---|---|---|---|
| Tatoeba | Tatoeba's | Zeus, CH · Tatoeba (as today) | From Tatoeba: Zeus and CH |
| Wiktionary | its English | Wiktionary | From Wiktionary |
| Wiktionary | a generated one (rus) | Wiktionary · translation: LibreDict, generated | From Wiktionary; translation generated by LibreDict |
| Generated | generated | LibreDict, generated | Generated by LibreDict |

**Credits and `data_source`** (#365).
- The Wiktionary line becomes "Word forms and usage examples: Wiktionary contributors, via kaikki.org (CC BY-SA 4.0)". It credits both Wiktionary rows.
- A new line: "Generated conjugation examples: written with an AI model for LibreDict and checked (CC BY-SA 4.0). Each is marked “LibreDict, generated”."
- Two new `data_source` rows in the Greek pack, also listed under `ell` in `packs.json`:

  | id | kind | Name | Version | Licence | URL |
  |---|---|---|---|---|---|
  | `wiktionary-ell-examples` | `example_sentences` | Wiktionary (Greek usage examples) | `enwiktionary 2026-10-01` | CC BY-SA 4.0 | `https://kaikki.org/dictionary/` |
  | `libredict-drill-ell` | `example_sentences` | Drill examples (LibreDict, generated) | the data file's date: the latest in its generated rows' `model` and `checked_by` | CC BY-SA 4.0 | `https://github.com/kyukhin/dict-app/tree/master/Scripts/data/drill-examples` |

**Report and gates.** `examples-qa.md` gains a "Drill cells" section:
- the pool: verbs per list;
- cells by list and tense level, and by tense and voice, each split into covered by Tatoeba, by Wiktionary, generated, skipped and none;
- the data files: rows per source and how many ship, verdicts, skips, stale lines, and the 2.0 scope's open cells;
- homograph cells of both kinds, with their verdicts, and the spellings shared by two verbs;
- samples: κάνω imperative εσύ, γράφω aorist εγώ, γράφω future εγώ, λέω simple subjunctive εσύ, βλέπω perfect εγώ, έχω present αυτός;
- the open cells of the 20 most frequent verbs;
- stale data rows: cells the drill no longer asks, which the build skips;
- the share of each generated row's words that are list words up to its verb's level;
- the skipped cells with their reasons (kyukhin, 2026-11-22);
- the size of the drill rows and a hash of them.

| Gate | Ticket |
|---|---|
| Every cell row's span holds its cell's form by the match rule, checked again on the output | #364 |
| Every cell key is in the build's cell list; one row per cell (`ord` 1); every Tatoeba id below 10^9 | #364 |
| The word examples do not change: the rows of word keys keep their hash | #364 |
| Every cell of the 2.0 scope (the A1 and A2 verbs, tenses up to A2) has a sentence, or is listed in `ell-skipped.tsv` (kyukhin, 2026-11-22); no listed cell has a row | #365 |
| The data files pass the form gate (Checks, 1) | #365 |
| Size: the 10 MB budget counts word examples only (9.36 MB now). The drill rows and the sentences only they use stay within 3.5 MB installed (kyukhin, 2026-11-22) | #364, #365 |

**Measured** (2026-11-22). Cells per verb list and tense level. The coverage columns count cells with at least one matching sentence:
- **Pack**: a sentence already in the Greek pack;
- **Tatoeba**: any candidate after the filters;
- **+ Wiktionary**: Tatoeba or a Wiktionary usage example;
- **Homographs**: of the found cells, those of another reading that wait for a reading verdict;
- **To generate**: the cells without a found sentence, counting every homograph cell as open (an upper bound).

| Verbs, tenses | Cells | Pack | Tatoeba | + Wiktionary | Homographs | To generate |
|---|---|---|---|---|---|---|
| A1 verbs, A1 tenses | 4,319 | 1,221 (28%) | 1,874 (43%) | 2,006 (46%) | 304 | 2,617 |
| A1 verbs, A2 tenses | 1,156 | 148 (13%) | 242 (21%) | 281 (24%) | 23 | 898 |
| A1 verbs, B1 tenses | 5,124 | 390 (8%) | 672 (13%) | 738 (14%) | 202 | 4,588 |
| A1 verbs, B2 tenses | 8,450 | 109 (1%) | 262 (3%) | 316 (4%) | 8 | 8,142 |
| A2 verbs, A1 tenses | 1,465 | 205 (14%) | 273 (19%) | 317 (22%) | 65 | 1,213 |
| A2 verbs, A2 tenses | 394 | 32 (8%) | 54 (14%) | 64 (16%) | 4 | 334 |
| A2 verbs, B1 tenses | 1,722 | 48 (3%) | 72 (4%) | 88 (5%) | 35 | 1,669 |
| A2 verbs, B2 tenses | 2,786 | 20 (1%) | 32 (1%) | 45 (2%) | 0 | 2,741 |
| B1 verbs, all tenses | 31,584 | 840 (3%) | 1,039 (3%) | 1,294 (4%) | 265 | 30,555 |
| All | 57,000 | 3,013 (5%) | 4,520 (8%) | 5,149 (9%) | 906 | 52,757 |

The A1 and A2 verbs by tense, all tense levels. Each cell gives cells / Tatoeba / + Wiktionary:

| Tense | Main voice | Passive of a verb with both voices |
|---|---|---|
| Present | 1,295 / 598 (46%) / 643 (50%) | 902 / 47 (5%) / 77 (9%) |
| Imperfect | 1,555 / 260 (17%) / 299 (19%) | 868 / 4 / 7 (1%) |
| Aorist | 1,526 / 640 (42%) / 688 (45%) | 887 / 40 (5%) / 65 (7%) |
| Future: simple form | 1,556 / 351 (23%) / 392 (25%) | 903 / 8 / 12 (1%) |
| Imperative: continuous form | 465 / 154 (33%) / 166 (36%) | 149 / 1 / 2 (1%) |
| Imperative: simple form | 499 / 247 (49%) / 268 (54%) | 284 / 5 / 5 (2%) |
| Future: continuous form | 1,526 / 44 (3%) / 50 (3%) | 887 / 1 / 1 |
| Perfect | 1,526 / 173 (11%) / 191 (13%) | 888 / 9 / 13 (1%) |
| Pluperfect | 1,526 / 30 (2%) / 34 (2%) | 888 / 0 / 0 |
| Future perfect | 1,526 / 2 / 5 | 888 / 0 / 0 |
| Subjunctive: continuous form | 1,526 / 280 (18%) / 304 (20%) | 887 / 5 / 6 (1%) |
| Subjunctive: simple form | 1,556 / 560 (36%) / 600 (39%) | 903 / 22 (2%) / 27 (3%) |

- κάνω · Imperative: simple form · εσύ (κάνε, κάμε) gets "**Κάνε** αυτό που μπορείς!" from Tatoeba. It is an aspect-only homograph of the continuous imperative, so it is no reading to check.
- The 50 verbs ranked highest, tenses up to A2: 1,334 cells, 42% covered by the pack, 62% by Tatoeba, 65% with Wiktionary. The issue's 13% and 23% (41% and 67% for those 50 verbs) came from a rough script (active voice, approximate cells); the figures above replace them.

Scopes and size. "Installed" is measured: the pack rebuilt with the rows, then `VACUUM`. Generated rows were stood in by real sentences of the same languages, each with an English and a Russian translation; a Wiktionary row has a Russian one added. "Download" adds xz as measured for the found rows (+0.14 MB), plus the generated rows' bytes at today's Greek example ratio (0.68 / 2.34). It is an estimate, since xz compresses the stand-ins, which repeat stored text, too well.

| Scope | Cells | Found, homographs excluded | To generate | `ell` installed | `ell` download |
|---|---|---|---|---|---|
| Found sentences only, every cell (#364 and the Wiktionary part of #365) | 57,000 | 4,243 | — | +0.59 MB | +0.14 MB |
| A1 and A2 verbs, tenses up to A2 (2.0, kyukhin 2026-11-22) | 7,334 | 2,272 | 4,666 to 5,062 | +1.9 MB | about +0.5 MB |
| A1 and A2 verbs, every tense (2.1) | 25,416 | 3,214 | 21,561 to 22,202 | +6.6 MB | about +1.9 MB |
| Every cell (with the B1 verbs, 2.1) | 57,000 | 4,243 | 51,851 to 52,757 | +14.8 MB | about +4.3 MB |

The `ell` pack is 60.6 MB installed and 11.9 MB to download today. The low bound of "To generate" assumes every found homograph sentence passes its reading check. "About 4,500" in #365 matches the tenses up to A2: what the drill asks with Greek A1 and A2 checked, until "Tenses up to" is raised.

**Reading in the app.** 0132 ("Example in the answer panel") reads a cell's sentence with `examples(lang: "ell", word: <cell key>, limit: 1)`, the read that `examples(for:limit:)` calls, so the key is never lowercased as a `WordKey` would be (Key, above). `ExampleSentence.source` (`ExampleSource`: `.tatoeba`, `.wiktionary`, `.generated`, from the id) chooses the byline. `ExampleText.byline` and `accessibilityLabel` keep the Tatoeba text and add the other three rows of the byline table. `ExampleText.sourceOfTranslation` gives a translation's source. Everything stays pure and unit-tested.

### The asked form (#389; approved by kyukhin on 2026-11-29)

- A cell can hold several forms, and its sentence shows one of them. A person's sentence often shows a colloquial or regional variant (βαριόμουνα, χρώσταγα, φιλάνε). The drill asks the form the sentence shows, which the app reads from the highlight (0132, "The form the example shows"). So the data, the build, the choice and the pack do not change.
- Every cell row's highlight ends on exactly one form of its cell: no cell holds two forms with the same last word (measured over the 57,034 cells, 2026-11-28). 0132's data test checks it on the pack.

### B1 drill examples (#371; approved by kyukhin on 2026-11-25)

2.1.0, on master. The sources, the match rule, the choice, the data files and the checks are #365's, above; this section adds what the B1 level needs. Approved by kyukhin on 2026-11-25 with his answers to Open questions 13 to 18 (Claude's read in a separate session, accepted by kyukhin), except the size budget's number, which the pilot sets (Open question 13). Measured on 2026-11-25 on master `cbe3c3c`, the Greek pack `ell-65984dc98d58`.

**Scope** (kyukhin, 2026-11-23): every cell of the three Greek lists' verbs at tenses up to B1 ("B1/B1") has a sentence, or is listed in `ell-skipped.tsv`.
- Method: `python3 Scripts/drill_examples.py --todo --scope B1/B1 --source <ell-65984dc98d58, decompressed> --out <dir>` lists the open cells (the same 23,070 as on the full file of #363's build). A scratch run of the build's own choice (`build_drill` over the pinned Tatoeba subset, the data files and the verdicts) gives back all 8,540 cell rows of the pack, and counts the rest.

| Verbs, tenses | Cells | Tatoeba | Wiktionary | Generated | Skipped | Open | Open, waiting for a reading verdict |
|---|---|---|---|---|---|---|---|
| A1 and A2 verbs, tenses up to A2 (2.0) | 7,278 | 2,150 | 142 | 4,437 | 549 | 0 | 0 |
| A1 verbs, B1 tenses | 5,106 | 483 | 37 | 73 | 0 | 4,513 | 269 |
| A2 verbs, B1 tenses | 1,695 | 49 | 6 | 20 | 0 | 1,620 | 66 |
| B1 verbs, A1 tenses | 6,331 | 334 | 81 | 0 | 0 | 5,916 | 128 |
| B1 verbs, A2 tenses | 2,894 | 204 | 34 | 0 | 0 | 2,656 | 15 |
| B1 verbs, B1 tenses | 8,474 | 86 | 23 | 0 | 0 | 8,365 | 51 |
| **B1/B1** | 31,778 | 3,306 | 323 | 4,530 | 549 | 23,070 | 529 |

The open cells by tense ("passive": the passive of a verb with both voices):

| Tense | Level (main voice; passive) | Main voice | Passive | Open |
|---|---|---|---|---|
| Future: continuous form | B1; B1 | 3,393 | 1,944 | 5,337 |
| Subjunctive: continuous form | B1; B1 | 3,113 | 1,936 | 5,049 |
| Imperfect | B1; B2 | 3,270 | — | 3,270 |
| Present | A1; A2 | 1,453 | 1,033 | 2,486 |
| Future: simple form | A1; B2 | 1,938 | — | 1,938 |
| Subjunctive: simple form | A1; B2 | 1,848 | — | 1,848 |
| Aorist | A1; B2 | 1,784 | — | 1,784 |
| Imperative: continuous form | B1; B2 | 842 | — | 842 |
| Imperative: simple form | A1; B2 | 516 | — | 516 |

- By verb list: A1 4,513, A2 1,620, B1 16,937 (333 verbs, about 51 open cells each). The ticket's "about 23,400" was counted before #362 took imperative cells out and #378 changed three tables.
- **No stilted sentences for open 0** (kyukhin, 2026-11-25): the continuous future and subjunctive (10,386 open cells) teach the least per sentence and are the hardest to write naturally. There the second pass skips generously; a cell without a natural sentence is skipped with its reason, never filled with a forced one.
- Out: the B2 tenses (the perfect tenses, and the past and simple tenses of the passive of a verb with both voices), 24,960 cells, in 2.2; #373's passive imperatives are among them. Spanish and Arabic translations (kyukhin, 2026-11-22: when a pair needs them). Other corpora. No app change: the answer panel shows what the pack has (0132).

**Forecast, an upper bound.** At #365's skip rates (135 of 4,146 main-voice cells, 3.3%; 414 of 840 passive present cells of active verbs, 49%) the 23,070 open cells (18,157 in the main voice, 4,913 in the passive of a verb with both voices) would give about 3,000 skips, about 350 cells filled by found sentences, and 18,500 to 19,700 generated rows. The main-voice rate will not hold for the B1 verbs (kyukhin, 2026-11-25): many are said in real use only in the third person or impersonally (συμβαίνει, αποτελεί, ισχύει, εξαρτάται), and the continuous forms skip generously (above). The pilot measures the real rate.

**As built** (2026-11-27, `ell-b5b2b8b8ff22`). #371 adds 17,346 generated rows (727 of the pilot, 16,592 of the generation, 2 written after the pair rounds, 15 after the sample review and 10 after the second review) and 5,797 skipped cells: 25.1% of the 23,070 open cells, 4,437 of them in the continuous future and subjunctive. The B1/B1 scope's 31,769 cells (9 of συνθέτω's left with 0136's "Pilot tables"): Tatoeba 3,291, Wiktionary 319, generated 21,816, skipped 6,343, open 0. Found sentences fill 3,610 cells of it (3,629 before). Every shipped pair has its verdict: the pair rounds (Pipeline 7) checked 320 pairs, 103 `ok` and 217 `no`; the last two, after the generated data, 39 (35 ok, 4 no) and 2 (1 ok, 1 no). Two cells got a row of their own last: κλίνω's simple imperative εσείς (open since 0136's "Pilot tables" made it κλίνετε) and σταματάω's continuous imperative εσύ (which kept falling to other cells' sentences). After the sample review, the passive present, continuous future and continuous subjunctive αυτός and αυτοί of προτιμάω and συνθέτω, skipped while they asked προτιμιέται and συνθέτεται, got rows on their new forms, and so did μελετάω's passive present αυτοί, continuous future αυτός and continuous subjunctive αυτοί, skipped while they asked μελετιούνται or μελετιέται (0136, "Pilot tables"). After the second review, ten skipped cells got rows: two whose rows the check had rejected, six skips the review overturned and two CodeRabbit named (History, 2026-11-27).

**What is new against #365.** Rules for the generator, the second pass and the Tatoeba check. Their briefs live outside the repo; their B1 versions add these points to #365's (the generator's brief above, Checks 2 and 4, and the error patterns #365's checks found). The Tatoeba check takes rules 1 to 3 and 6 into its `form` criterion; its content criterion stays as it is.
1. **Aspect of the continuous forms**: Future: continuous form (θα + the present), Subjunctive: continuous form (να + the present) and Imperative: continuous form, nearly half the open cells (11,228).
   - The action is ongoing, repeated or habitual, or fills a stretch of time: a frequency (κάθε, συχνά, πάντα, συνήθως), a duration, a phase verb before να (αρχίζω, σταματάω, συνεχίζω), a habit or a liking, the background of another event.
   - A sentence that reads as one whole, finished act is the simple form's: wrong for the cell (second pass: `reject` or `fix`, reason "aspect").
   - θα + the present as a guess about now ("he must be asleep now") is no future: wrong for the cell.
   - A continuous imperative is an order to keep doing something, to do it regularly, or a general instruction, not a one-off request.
   - Variety: no single frame word in more than about 15% of the continuous rows (kyukhin, 2026-11-25); the pilot reports it.
   - Translations keep the aspect: English "will be ...ing", "will" with a frequency, "keep ...ing" or "to" + the verb in a habit; Russian the imperfective (future, infinitive, imperative).
   - The θα / να fallback (0132, Gaps: θα είμαι, να ξέρω) is the verb's only future and subjunctive: no aspect rule.
2. **Imperfect** (3,270 open, B1 in the main voice): an ongoing, repeated or habitual past action, or the background of another past event. One finished event at a point in time is the aorist's: wrong for the cell. English "was ...ing", "used to" or the past simple of a state; Russian the imperfective past. Where the imperfect and the aorist are spelt alike (16 verbs, such as κάνω's έκανα and περιμένω's περίμενα; 90 open imperfect cells), #378's reading rule decides (kyukhin, 2026-11-24): a bounded stretch of time reads as the aorist, a background or habitual frame as the imperfect, a bare clause as neither.
3. **Homographs of another reading** (Match rule 5): 2,351 open cells (continuous imperative 758, present 660, imperfect 518, aorist 211, simple imperative 192, others 12). Each kind, with what makes only the cell's reading fit:
   - present εσείς and continuous imperative εσείς, both voices (γράφετε, έρχεστε): the present is a statement or a question with its subject; the imperative an order;
   - imperfect αυτός and continuous imperative εσύ (διάβαζε): the imperfect has a third-person subject and a past frame; the imperative is an order to εσύ, with no past frame;
   - aorist αυτός and simple imperative εσύ (μίλησε), as in #365;
   - present and imperfect εμείς, εσείς of a passive (γραφόμαστε; a deponent's ερχόμαστε): present time words for the present, a past frame for the imperfect;
   - imperfect and aorist spelt alike: rule 2.

   A found sentence (Tatoeba, or a data row written for another cell) counts for such a cell only with an `ok` reading verdict, as today: 529 open cells wait for one.
4. **The B1 verbs**: 333 verbs, 16,937 open cells (73%).
   - Meaning: the list's translation. 151 of the 333 give several senses; the sentence uses one a learner can match to it, and the form must exist in that sense (#365: σήμανα is no σημαίνω "mean").
   - Real use: many are said only in the third person or impersonally (συμβαίνει, αποτελεί, ισχύει, εξαρτάται). Their first- and second-person cells are skipped when no Greek would say them.
   - Register: many are learned (αποτελώ, παρέχω, συμμετέχω, εξαρτώμαι). Their sentences sit where Greeks use them: instructions, notices, work, school, news-like statements, as #365's second pass moved them.
   - 75 have passive forms only (2,980 open cells). The lists' process passives (δημιουργούμαι, αναπτύσσομαι, παράγομαι, #362's list) are mostly said in the third person with a thing as the subject; a first- or second-person cell with no real use is skipped.
   - 179 have both voices: 3,144 open passive cells, the present (1,033) and θα and να + the passive present (2,111). These, and the same B1-tense passives of the A1 and A2 verbs (1,769), follow #365's passive rule: a true passive, a reflexive or reciprocal, a middle meaning, a set phrase, else a skip; and never a passive that Greeks say with the active third person plural (kyukhin's sample, #365: φέρνονται).
5. **Words** (kyukhin, 2026-11-25). `--todo --out` writes `words-A1.tsv`, `words-A2.tsv` and `words-B1.tsv` (2,486 terms). An A1 verb's sentence at a B1 tense uses words of Greek A1 and A2, not B1; an A2 verb's Greek A1 and A2; a B1 verb's all three lists. Function words are always allowed, conjunctions such as ενώ included: the forms of an article, pronoun, determiner, preposition, conjunction, particle or numeral (the lemma's part of speech in the forms tables), and of έχω and είμαι. The report's "List words in the generated rows" covers the new rows, at these levels, and counts function words as allowed, listed or not, and the forms of the row's own verb, whose level the cell carries (CodeRabbit on #384).
6. **A verb whose continuous form is spelt as its simple one** (kyukhin, 2026-11-25): θα κάνω, να κρίνω, κάνε. Both cells, simple and continuous, are checked in their own aspect, whatever the source: the simple cells' Tatoeba sentences too, which #365's check read with no aspect rule. A bare clause with no marker of either aspect counts for neither cell, as #378's rule for the imperfect and the aorist. Measured: 69 verbs, 486 cells of the scope (243 simple, 243 continuous); 345 have a sentence today (Tatoeba 138, data rows 207), 135 are open, 6 skipped. A `no` sends a cell to its next sentence, then to generation, where the continuous cell gets a sentence written for its own aspect.
7. **A sentence written for one cell that holds another.** The build gives it to that cell without a verdict unless the matched spelling is a homograph of another reading. Today 124 cell rows use a data row written for another cell, and no check has seen any of them for the cell it serves: 84 of the same verb (83 continuous forms written for the simple cell, rule 6, and 1 other) and 40 of other verbs. 13 are in the 2.0 scope: a 2.0 defect, checked first (Pipeline, 1). 104 more are in the B1 scope, 7 beyond it.

**Verdicts tied to the text** (kyukhin, 2026-11-25). Every check's verdict is recorded, `ok` as well as `no`, so the build proves that every pair that ships was checked for its cell.
- A verdict covers the Greek and both translations (CodeRabbit on #384; kyukhin, 2026-11-27). `ell-readings.tsv` gains `texts_sha256`, and so does `ell.tsv` for a row's own `check`: the first 16 hex digits of the sha256 of the sentence's NFC text, its English and its Russian (NFC, empty for none), joined by a tab, which no field of the data files can hold. The translations are the ones the pair ships with: a Tatoeba sentence's as the build chooses them (one per language), a data row's `eng` and `rus`. A verdict or a row's own `check` whose hash does not match is stale: reported, never used. So a row fixed in place after its check (as #365's 163 were), an `eng` or `rus` edited in `ell.tsv`, or a re-pinned export that gives a Tatoeba sentence another translation leaves no `ok` in force, and the pair comes back to the check.
- Migration (2026-11-27): every verdict in the files was given on the texts and translations the build ships, so each hash is recomputed from the current data: the 22,122 rows' own checks and 4,987 verdicts on sentences the build takes. The checks' inputs (the Tatoeba check's batches, the pair files) show the same English and Russian for 4,691 Tatoeba verdicts and 207 on data rows, and another for none, so no verdict goes stale; 79 Tatoeba verdicts, all `no` (#365's reading pass and the form verdicts on Κράτα, Μίλα and Ρώτα), and 10 on Wiktionary rows have no record of their input. The 86 verdicts on Tatoeba sentences the build does not take, all `no`, get the hash of what their check saw (77), or of the Greek alone (9 without a record), which no candidate can match since every candidate has an English.
- The file gains the `ok` verdicts of the Tatoeba check and of the pair check, with their checker. The 3,637 Tatoeba pairs of the pack are filled in from the records of #365's, #362's and #378's checks; the 1,330 verdicts of today get their hashes.
- The gate proves that a verdict exists, not that it is right. kyukhin's samples remain the real check.

**The Tatoeba side.**
- 3,306 cells of the scope have a Tatoeba sentence: 2,150 in the 2.0 scope and 1,156 beyond it (A1 verbs at B1 tenses 483, A2 verbs at B1 tenses 49, B1 verbs 624).
- Every one of these (cell, sentence) pairs has had the Tatoeba check (Checks, 4): 3,293 in #365's and #362's rounds, 13 in #378's PR (επιμένω's aorist αυτός, περιμένω's 12 continuous future and subjunctive cells). Pairs not yet checked: 0.
- **No blanket recheck** (kyukhin, 2026-11-25). A native sentence whose form is spelt differently from its simple counterpart (or from the aorist) is a correct continuous (or imperfect) use by definition. Checked again, with the B1 rules, are only 183 pairs:
  - the 50 future continuous pairs, for the guess-about-now reading;
  - the 138 pairs of the same-spelling cells (rule 6), simple and continuous;
  - the 17 pairs of the imperfect and aorist cells of the 16 verbs that spell them alike (rule 2).
- New pairs come from the 529 waiting cells once a reading verdict is `ok`, and from the loop: a `no` moves a cell to its next Tatoeba sentence, which is checked in turn, until no unchecked pair comes up (#365, after QA). 160 open cells have Tatoeba sentences that all carry a `no` verdict; they go to generation.

**Wiktionary.** 313 usage examples of the pinned subset hold an open cell of the scope and were never filtered or translated (not in `ell.tsv`, not among #365's 196 dropped). They hold 106 cells, 74 of them through a spelling of another reading. They take #365's steps: the content filter, a generated Russian translation, the second pass, `--add`; a cell of another reading then needs its verdict. #365 kept 351 of 597 such examples (59%).

**Pipeline and order** (as #365, kyukhin 2026-11-23). Each step ends with a rebuild of the full file and `--todo` again.
1. **The 13 pairs of the 2.0 scope** (rule 7): the second pass checks each for the cell it serves. A `no` keeps the row out of that cell, which then takes its next sentence, a new row or a skip.
2. **Tatoeba**: the reading pass on the 529 waiting cells (Match rule 5, rules 2, 3 and 6); the 183 pairs checked again; the Tatoeba check on every new pair; the pair loop until no unchecked pair comes up.
3. **Wiktionary**: the 313 usage examples, as above.
4. **Pilot** (kyukhin, 2026-11-25): about 500 open cells drawn by risk, not in proportion, with a seed taken from `todo.tsv`'s sha256. Its strata: continuous imperatives; passive-only B1 verbs; the first and second person of learned verbs; every kind of shared spelling (rules 2, 3 and 6). Generated and checked as in steps 5 and 6.
   - Claude's reviewer in a separate session reads every pilot row and the pilot's skip list; kyukhin reads 50 rows drawn from the same strata. A wrong skip and a wrongly kept sentence are equal errors.
   - The error patterns found go into both briefs.
   - The pilot measures the skip rate, the bytes per row and the frame variety (rule 1). The skip rate and bytes per row set the size budget (Open question 13).
5. **Generation** in batches of about 600 cells, whole verbs per batch (so one verb keeps one sense and register across its cells), a fresh generator per batch. A second pass per batch, in a fresh context: `ok`, `fix` with the fixed fields, or `reject`.
6. **Fix rounds**: fixed rows, and new sentences for cells a checker thinks wrongly skipped, are checked again by a fresh pass until every row is `ok`. A cell with no natural sentence goes into `ell-skipped.tsv` with the second pass's reason and checker (the skip rule, kyukhin 2026-11-22).
7. **Pairs of data rows**: the second pass checks every cell row whose data row was written for another cell, for the cell it serves (rule 7), and every data row of the same-spelling cells in its cell's aspect (rule 6). A `no` keeps the row out, and the cell goes back to step 5.
8. **Sweeps**: a pattern found after its batches (as kyukhin's three in #365's sample) is checked again across every new row it can touch.
9. The rebuild, the gates, the sample, then the `ell` cut; its release waits for kyukhin's ok (0237).

**Sample** (Checks, 3). `drill_examples.py --sample 50 --base <rev>` draws 50 of the rows #371 adds (those not in `<rev>`'s `ell.tsv`), with the seed from the data file's sha256, into `Scripts/reports/drill-examples-sample.md`, as #365 did. kyukhin reads the Greek, the English and the Russian, each with its cell's tense line. A wrong form or a wrong meaning: its cause is fixed across the rows it touched, and a new sample is drawn. His ok goes into History.

**Size budget** (kyukhin, 2026-11-25: no number before the pilot; Open question 13).
- Measured as the build measures (`dbstat` on a VACUUMed file of the rows alone; xz preset 6). The drill rows take 2,084,864 bytes installed and 440,488 to download (8,540 cell rows, 6,420 sentences of their own).
- Per sentence: a generated row with its English and Russian 347 bytes installed and 68 xz (4,428 rows: 1,536,000 and 300,984); a Tatoeba sentence only the drill uses 200 and 57; a Wiktionary row 397 and 112. The pack grew by as much: #365's 4,656 rows added 1,613,824 bytes installed and 317,184 to download (0237).
- Upper bound at #365's skip rates: 18,500 to 19,700 generated rows, 6.4 to 6.8 MB installed and 1.3 MB to download; the drill rows would reach 8.6 to 9.0 MB, the `ell` pack about 69.4 MB installed and 13.7 MB to download (62.7 and 12.3 today). The App Store download does not change.
- The budget (`DRILL_BUDGET`), set at the pilot review from the pilot's measured skip rate and bytes per row: 11 MB installed (kyukhin, 2026-11-26).
- As built (2026-11-27): the drill rows take 8,540,160 bytes installed (budget 11 MB) and 1,605,700 to download (25,832 cell rows, 23,767 sentences of their own); the `ell` pack 69.2 MB installed and 13.5 MB to download (`ell-b5b2b8b8ff22`, 0237).
- `ell.tsv` (317 bytes a row) grows from 1.5 MB to at most about 7.6 MB of plain text in Git (7.9 MB as built, 22,135 rows, with the 17 bytes a row of `texts_sha256`). GitHub will not show its diff in full; the review is the sample.

**Build and tool changes.**
- `build_examples.py`:
  - the coverage gate's scope becomes B1/B1 (`SCOPE`), and the report gains the row "Verbs up to B1, tenses up to B1 (2.1)";
  - `DRILL_BUDGET` takes the value set after the pilot;
  - the pair gate: the build fails when a cell row's (cell, sentence) is neither its data row's own cell (`check` ok) nor `ok` in `ell-readings.tsv`, each with the `texts_sha256` of the Greek, English and Russian the pair ships with (an edited row's own `check` is stale, and `--pairs` on a file built before an edit lists the row's pair; CodeRabbit on #384); the report lists such pairs and the stale verdicts;
  - the `texts_sha256` of both files is read and checked: 16 hex digits on every line, and a verdict or own `check` with another hash is stale.
- `drill_examples.py`:
  - `--sample N --base <rev>` (above);
  - `--pairs [--source FILE]` writes the cell rows of a built file that have no current verdict, as the next batch of the check, each with the `texts_sha256` its verdict line takes: the scratch loop of #365, after QA, as a tool;
  - `--add` gives a row with `check` ok and no `texts_sha256` the hash of its text, English and Russian as added: the check was given on those;
  - `--todo` is unchanged: it takes `--scope B1/B1` and writes `words-B1.tsv`.
- 0133's "Irregular aorists" moves καταστρέφομαι, πλένομαι and συμπεριλαμβάνομαι from P2 to P1 in this PR (Claude's read in a separate session, accepted by kyukhin on 2026-11-25): 87 verbs; no pack of its own.
- No app code, string, Swift file or Xcode step; `INFOPLIST_KEY_CFBundleDisplayName` stays `LibreDict`. One new `ell` asset and its catalog row (0237).

**Code map** (#371):

| Path | Change |
|---|---|
| `Scripts/build_examples.py` | The B1/B1 scope of the coverage gate and its report row; `DRILL_BUDGET`; the pair gate, the texts hash (`texts_hash`, `shipped_texts`) and their report lists; function words and the row's own verb in the report's list-word share (`FUNCTION_POS`); `--self-check` cases |
| `Scripts/drill_examples.py` | `--sample --base`; `--pairs`, with the `texts_sha256` each verdict line takes; `--add` hashes a checked row's texts |
| `Scripts/data/drill-examples/ell.tsv`, `ell-readings.tsv` (both with `texts_sha256`), `ell-skipped.tsv`; `Scripts/reports/drill-examples-sample.md`, `examples-qa.md` | The new rows, verdicts and skips; the sample; the report |
| `Scripts/fixtures/tatoeba-sample/drill-examples/` | The self-check's B1 and pair cases |
| `Scripts/data/grammar/eng/ell-aorist-irregular.md`, `rus/ell-aorist-irregular.md`; `grammar-review.md` | The `words` line of both files: καταστρέφομαι, πλένομαι, συμπεριλαμβάνομαι after στέκομαι (0133) |
| `Packs/ell-*.sqlite.xz`, the bundle's `catalog_pack` row | Rebuilt `ell`, a new version and its pin |
| `DictAppTests/DictAppTests.swift` | `DrillExampleDataTests.testEveryCellInScopeHasASentence` raised to B1/B1; `testEveryShippedPairWasChecked`; `GrammarContentTests.testIrregularAoristsListsTheApprovedVerbs` with the three (87) |
| `CHANGELOG.md` | One line under Unreleased for #371: the B1 drill examples and the three verbs in Irregular aorists |
| `docs/specs/0134-example-sentences.md`, `0132-conjugation-drill.md`, `0133-grammar.md`, `0237-downloads.md` | The counts and the budget as built; the 2.1 line; the three verbs; the `ell` pack's sizes |

**Size of the work**: L, about 6 stream-days: tools and gates 0.5, the 2.0 pairs, Tatoeba and Wiktionary 0.5, the pilot and its review 0.5 (plus kyukhin's read), generation and the second pass 3 (at most about 33 batches), the fix rounds, the pair check and sweeps 0.75, the sample, the pack, the three verbs and QA 0.75. On master for 2.1.0.

### Simple and continuous cells spelt alike (#390; approved by kyukhin on 2026-11-29)

2.1.0, on master, then backported to release/2.0 (kyukhin, 2026-11-29). Measured on master `1c3fd58`, pack `ell-b5b2b8b8ff22`, and on release/2.0's `ell-9ddc96d088d1`. kyukhin answered Open questions 19 to 24 on 2026-11-29 with Claude's reviewer's read in a separate session, which he accepted (Decisions); the answers are written in below.

**Twin cells.** A cell's twin is the cell of the same verb, voice and person in the other aspect of its tense: the continuous future and the future, the continuous and the simple subjunctive, the continuous and the simple imperative, the imperfect and the aorist. A cell is spelt like its twin when the two share a form.

**What was found.** πηγαίνω's continuous future and subjunctive held θα πάω, να πάτε …, simple forms, and eight of those cells showed a Tatoeba sentence about one trip (0136, "πηγαίνω's continuous cells"). A sweep then listed every continuous cell spelt like its simple twin, a checker read each pair under the aspect rule ("B1 drill examples", rules 1 and 6), and a reviewer read the checker's verdicts and the sweep's gap (Claude's reads in separate sessions, accepted by kyukhin on 2026-11-29).
- On master: 244 continuous cells of 69 verbs are spelt like their simple twin: 84 continuous futures and 84 continuous subjunctives of 14 verbs, 76 continuous imperatives. The sweep ran on #385's pack and counted 254 cells of 77 verbs: its cell list predates #362 and kept 10 imperative cells the drill no longer asks.
- The sweep's gap: 89 imperfect cells of 16 verbs are spelt like their aorist (κάνω's έκανα; the one-word verbs below and απέχω, παρέχω, συμμετέχω). The reviewer read all 89: all right, no data change.
- The table is right in every cell but πηγαίνω's 12 (0136). The rest share a spelling by construction: 13 one-word verbs whose present is spelt as their dependent (κάνω, αρέσω, αναφέρω, αποθαρρύνω, διαφέρω, ενδιαφέρω, κλίνω, κρίνω, μεταφέρω, περιμένω, προσφέρω, προτείνω, σερβίρω), and imperatives that are one word for both aspects (κάνε, πήγαινε, the -άω short forms). After 0136's fix: 232 continuous and simple pairs and the 89 imperfect and aorist pairs, 321 pairs of 642 cells.
- 57 cells show a sentence of the wrong aspect, or for υπογράφω a form the drill should not teach. The reviewer added two to the checker's 55: ακούω's continuous imperative εσύ (Tatoeba 5300817, «Άκου· έχω ανάγκη να σε δω.», a one-off call) and γελάω's (Tatoeba 8239728, «Έλα, κοίτα και γέλα!»).

| Cells | Tatoeba | Generated | What the reads found |
|---|---|---|---|
| 46 continuous: πηγαίνω 8, κάνω 13, περιμένω 3, κλίνω, μεταφέρω, προτείνω 2 each, one each of αρέσω, κρίνω, προσφέρω, 12 imperatives of -άω verbs and ακούω's | 46 | | one finished act or a one-off order («Θα μου κάνεις μια χάρη;», «Ζήτα από τον Τομ να σε βοηθήσει.»), or θα πάω, a simple form |
| 10 simple: αρέσω 3, κρίνω 4, προσφέρω 2, σερβίρω 1 | 4 | 6 | a habit, a rule or a lasting state («Δεν πρέπει να κρίνουμε τους ανθρώπους από τα ρούχα τους.») |
| υπογράφω's aorist εσύ | 1 | | «Υπόγραψες το συμβόλαιο;»: with #389 the drill would ask υπόγραψες; it teaches υπέγραψες (kyukhin, 2026-11-29) |
| **57** | **51** | **6** | |

- Each of the 51 Tatoeba pairs had an `ok`: the Tatoeba check (2026-11-23) or #371's pair check (2026-11-26). Of the 6 generated rows, 4 also carry a `no` for their continuous twin from #371's pair check (one act there): those sentences fit neither aspect, a bare clause as rule 6 has it.
- Kept as they are: πηγαίνω's other 4 continuous cells, whose sentences already show πηγαίν- («Καλύτερα να πηγαίνουμε.», «Πρέπει να πηγαίνω.», …), and every other pair the reads found right.
- 27 overlap cells show on master another sentence than on #385's pack, which the checker read: the reviewer read them on master, all right (7 continuous, 20 simple). κουνώ's continuous imperative εσύ is one of them (2000014429); #385's corpus sentence there («Κούνα και συ τα χέρια σου.») was read `no`, which #385 carries when it rebases.

**The verdicts in the data.** An aspect verdict is a line of `ell-readings.tsv` whose `reason` is `aspect` (an `ok`) or starts with `aspect:` (a `no`, with the fault). A line keeps the latest verdict on its pair: an `ok` with reason `aspect` passed the aspect read on top of the checks before it.
1. The 51 Tatoeba pairs' `ok` lines become `no`, with the same `texts_sha256`, the reader's id and date, and the reason "aspect: …"; υπογράφω's reads "form: υπόγραψες; the drill teaches υπέγραψες". πηγαίνω's eight no longer match their cells once 0136's fix is in; their `no` records the verdict and keeps them out if πάω ever came back.
2. The 6 generated rows get a `no` line for their own cell ("aspect: …", the row's `texts_sha256`): a verdict in the readings file decides over a row's own `check` (Match rule 5). They are not rewritten in place (Open question 21): 2000002101 («Δεν θα κρίνω κανέναν από τα ρούχα του.») and 2000002109 keep serving κρίνω's continuous future εγώ and continuous subjunctive εμείς; the other four serve no cell.
3. Every pair the reads found right gets its `ok` aspect verdict, with the reader's id and date (Open question 20): a Tatoeba pair's existing line takes the reason `aspect`; a data row gets a line for the cell it serves, its own included, with the row's `texts_sha256`. The new rows get theirs from the pass that checked them.
4. `ell.tsv` gains 57 generated rows, one written for each cell: 40 as the writer wrote them and the second pass passed them, and 17 through a fresh pass (`check-w2.tsv`): the 14 the second pass fixed and 3 the reviewer wrote: ακούω's «Όταν μιλάει ο δάσκαλος, άκου προσεκτικά!», γελάω's «Γέλα πιο συχνά, σου πάει!» and περιμένω's continuous future αυτοί «Κάθε πρωί τα παιδιά θα περιμένουν το σχολικό στην πλατεία.», which replaces the writer's «Με δύο μάγειρες οι πελάτες δεν θα περιμένουν πολύ.». The fresh pass passed all 17 (13 as they are, 4 with translations added or completed: the reviewer's 3 had none, and περιμένω's continuous να εμείς lacked its Russian); none failed. Each row has `source` generated, no `page`, its `cell`, `model` the writer's id and 2026-11-29, `check` ok, `checked_by` the last pass, and `texts_sha256` from `--add`. Ids are the next of the generated range when the rows are added (2000023342 … after #385's rows, which take 2000021805 to 2000023341 on PR #387); `--add` numbers them after any rows already in the file. Five of the writer's 60 rows are left out: πηγαίνω's 4 continuous subjunctive cells keep their sentences, and κουνώ's cell is #385's.

**The choice in a twin cell** (kyukhin, 2026-11-29, Open question 22: no reading round). In a cell spelt like its twin, a checked row written for the cell comes before Tatoeba and Wiktionary. The order there is the cell's first form (Choice 2), then a row written for the cell with `check` ok, then Choice 1's sources and Choice 3's rank; other cells keep 0134's choice. A twin cell shows only a sentence with an `ok` aspect verdict for its current texts: a candidate without one is skipped, and the cell falls to the next or stays open.
- Choice 2 stays first so the rule keeps #362's asked forms (0136, "Imperative cells"): σταματάω's and ξυπνάω's simple imperative εσύ ask σταμάτα and ξύπνα, which their Tatoeba sentences show, while their #365 rows show σταμάτησε and ξύπνησε, second forms. Without it they would take those rows (and with #389 ask them).
- Measured with the build's choice on master's data, the verdicts and the 57 rows: every one of the 57 cells shows its new row. Against Tatoeba first, the rule changes 33 cells: the 31 that would fall to their next Tatoeba sentence, ακούω's continuous imperative (Tatoeba 5507001 «Άκου τη βροχή.»; its new row shows άκου too), and μετράω's simple imperative εσύ, which takes its #365 row 2000001203 (μέτρησε, the first form) ahead of Tatoeba 2429697 (μέτρα). The PR lists them.
- The B1/B1 scope keeps open 0, and no cell joins or leaves (56,728). The drill rows grow by about 22 KB installed (57 rows), within the 11 MB budget.

**The aspect gate** (kyukhin, 2026-11-29, Open question 20). The build fails when a cell spelt like its twin shows a sentence without an aspect verdict: an `ok` line for (cell, sentence) with the reason `aspect` and the `texts_sha256` of what the pair ships with. A row's own `check` does not count here: 55 of the 244 pairs had passed an earlier check, and #385's rebase changes the sentence in at least 27 of these cells. `--pairs` also lists the twin cells' pairs without an aspect verdict, as the next batch to read. Under the gate on master: about 565 pairs (400 of the continuous and simple twins, 165 of the imperfect and aorist ones; the other cells are skipped). The reads cover them but μετράω's row 2000001203, which the twin rule gives its cell: the PR reads it, and any other pair the gate lists.

**The report.** `examples-qa.md` gains "Cells spelt like their twin (#390)", written by the build: by verb, each pair of twin cells, the forms they share, the kind (a one-word verb, one imperative for both aspects, a present form under a `keep` row of 0136's aspect flag, an imperfect spelt as the aorist) and the sentence each cell shows (source, id) with its aspect verdict (reader and date); and the gate's count.

**2.0** (backported after the merge, kyukhin 2026-11-29; Open question 24 answered with conditions). On `ell-9ddc96d088d1`, 58 of the 62 cells (the 57 and πηγαίνω's 4 kept, and κουνώ's) show the sentence they show on master: 48 Tatoeba rejects, 6 generated rows and πηγαίνω's 4; περιμένω's 3 continuous cells do not exist there (no dependent before #378), and κουνώ's has no sentence. The cherry-pick:
1. `ell-readings.tsv` on 2.0 has the columns `cell`, `sentence_id`, `verdict`, `checked_by`, `reason`: no `texts_sha256`, and only `no` lines. The 54 `no` lines (48 Tatoeba pairs, 6 generated rows' own cells) go in without the hash. 2.0 records no `ok` and takes no aspect gate.
2. `ell.tsv` on 2.0 has no `texts_sha256` either. The 54 rows of cells 2.0 has go in without it and with master's ids: 2.0 must not number its own, as its rows end at 2000004455 and master's 2000004456 and 2000004457 are #378's.
3. The twin rule goes to 2.0 too (`cell_order`, as on master).
4. Master's other `no` verdicts: 93 overlap cells of 2.0 show a sentence master's checks rejected (#371's pair check and the Tatoeba check), and the cherry-pick carries those 93 lines (on the same texts: master's `texts_sha256` equals the hash of 2.0's text, English and Russian). 80 of the 91 continuous ones show a simple cell's generated row, so a `no` empties them, beyond 2.0's scope as 2.0 allows. The other 11 are Tatoeba or Wiktionary, and a `no` exposes the next sentence: no unread pair may ship, so the PR shows a verdict for every pair that newly appears (master's on the same texts, else a read).
5. 2.0's coverage gate (the A1 and A2 verbs, tenses up to A2) holds 13 of these cells: the 11 of the 57 (αρέσω's simple να εσύ, αυτός and αυτοί; κρίνω's future εγώ and simple να εγώ, εσύ and εμείς; προσφέρω's future αυτός and αυτοί; σερβίρω's simple να αυτοί; υπογράφω's aorist εσύ), each with its new row, and 2 of the 93: κρίνω's simple να αυτός takes master's row 2000005184 with its id, and μετράω's simple imperative εσύ, which shows μέτρα the noun on 2.0, takes its row 2000001203 by the twin rule, as on master (the reviewer's 2429697 comes after it).
6. 2.0 has no pair gate and no `--pairs`: the PR lists the cell rows that changed against `ell-9ddc96d088d1`, each with its verdict.
7. χωράω's two noun sentences on 2.0 (Tatoeba 3611254, Wiktionary 1000000354), the reviewer's condition: 2.0's skip list does keep a cell empty, but 2.0's `testEveryCellInScopeHasASentence` wants every skipped cell inside the 2.0 scope, and χωράω is a B1 verb. So they stay for 2.1, where #362 takes those cells out, unless kyukhin lets the 2.0 test accept these two skips.
8. A new 2.0 `ell` asset from `ell-9ddc96d088d1` and the 2.0 bundle's catalog pin; with 0136's Swift change this is a 2.0.x build. Its packs release waits for kyukhin's ok (0237).

**With #389.** #389's UI test uses ακούω's continuous imperative εσύ; PR #391 makes it hold for the new sentence, which shows άκου, as Tatoeba's did.

**Size**: about 1.25 stream-days for the examples: the aspect verdicts (about 565 lines, most from the reads), the fresh pass's 17 rows, `--add`, the twin rule and the aspect gate in `build_examples.py` with `--self-check` cases, `--pairs`, the report section, the rebuild and the reports (1.0); tests and QA (0.25). The 2.0 cherry-pick about 1 more. Files: `Scripts/data/drill-examples/ell.tsv`, `ell-readings.tsv`, `Scripts/build_examples.py`, `Scripts/drill_examples.py`, `Scripts/reports/examples-qa.md`, the `ell` asset, `DictAppTests.swift`; with 0136's files.

### Corpus sentences (#385; approved by kyukhin on 2026-11-28)

2.1.0, on master. The match rule, the choice, the data files, the checks and the pair gate are #365's and #371's, above. This section adds a fourth source: sentences written by people, from openly licensed corpora. The same PR adds the generated rows of the skipped cells that a re-read found natural ("The re-read skips"). kyukhin approved it on 2026-11-28 with his answers to Open questions 25 to 30 (Decisions). Measured on 2026-11-27 and 2026-11-28 on:
- master `1c3fd58` and the Greek pack `ell-b5b2b8b8ff22`;
- the run's `corpus-rows.tsv` (scratchpad, not committed);
- BabyLM-ell at Hugging Face revision `5a8f8df0fc19` (`data/train-00000-of-00001.parquet`, 55,220,309 bytes, sha256 `8401dc189b234319967018908d3577efdaa6d640b9a27e6d165605090ba0c31d`);
- Python 3.15.2, SQLite 3.54.1.

**The run** (done before this spec, as kyukhin asked).
- **Source**: `BabyLM-community/babylm-ell`, 11,104 documents, licence "unknown" for the dataset, "see license in individual documents" (its card). Its OpenSubtitles padding is never used.
- **Candidates**: a sentence of at most 15 words holding the cell's form by the match rule, with at most one word outside the lists up to the cell's level (#385, task 1). Only cells that show a generated sentence or none (skipped) were tried. Each round took, per open cell, the best untried candidate: fairy tales first, then books, textbooks, Vikidia and transcripts, then fewer words off the lists, then shorter.
- **Pass 1** (a model, in batches of 500) judged each pair: `no` for the form (another tense, aspect, reading or sense; an idiom; θα + the present with no future frame), a fragment, register, content (the Tatoeba check's rule 3), level or Greek (a missing final ν of δεν, μην, την). For an `ok`, it gave `clean`, the text with only the allowed edits (Checks, 4), and the English and Russian translations, by the generator's translation rules.
- **Pass 2**, a separate model in a fresh context, checked every pass-1 `ok`: `ok`, `fix` (only the translations or the punctuation of `clean`) or `reject`.
- **Rounds**: 11,859 pairs judged in three rounds (8,436, 2,247, 1,176). Pass 1 passed 4,936. Pass 2 passed 4,627 as written, fixed 158 and rejected 151, which gives 4,785 cells. A deterministic sweep for a missing final ν dropped 6, leaving 4,779 cells: 4,712 that show a generated sentence today and 67 skipped.
- **Edits**: 3,538 rows ship as the document has them; 1,241 have an allowed edit.
- **Rows by BabyLM source**: openbook.gr 1,831, CLARIN:EL textbook corpora 1,217, paidika-paramythia.gr 893, CLARIN:EL transcripts 757, Global Storybooks 46, free-ebooks.gr 34, Vikidia 1.
- **Provenance**: 4,768 of the originals are in their document verbatim. The other 11 are transcript lines whose tab after the speaker tag became a space.

**Licences: the document's own statement, not BabyLM's column.** BabyLM gives each document a `license`. It is not reliable:
- **ND labelled NC.** 963 rows from 77 openbook.gr books carry "CC-BY-NC" in BabyLM's column. The book's own statement, which BabyLM keeps in `misc` ("Άδεια διανομής: Creative Commons BY-NC-ND (… Όχι παράγωγα έργα)"), is NoDerivatives. They never ship.
- **"Public Domain" for every story of paidika-paramythia.gr** (893 rows, 140 of its 162 documents). The stories name living authors (Σοφία Νόνα, Φώτης Λουκάς, Δημήτρης Γαλουτζής), and some are Greek versions of Andersen, Grimm and Saint-Exupéry, whose translators hold rights. The site's terms could not be read (HTTP 403). So these rows are unlicensed until shown otherwise, and they do not ship (kyukhin, 2026-11-28, Open question 25).
- **Free copying, no adaptation.** 225 rows from 21 openbook.gr books say "Ελεύθερη αναπαραγωγή (με αναφορά της πηγής)" (198) or "Ελεύθερη διάθεση για μη εμπορική χρήση" (27). Either grants copying, not adaptation, and our translations are adaptations, which is why ND is out. They do not ship (kyukhin, 2026-11-28).
- **No statement.** The 34 rows from 7 free-ebooks.gr books have no licence statement in the data. The licence check reads each book's page, and a book ships only if its page states an allowed licence (kyukhin, 2026-11-28). As checked (2026-11-28): the old addresses lead to freebooks.gr's home page, and each book's new page (freebooks.gr/book/…) states no licence, only the site's footer ("either under a Creative Commons licence or with the consent of their authors"). None ships.
- **Public domain without a basis for the Greek text.** One openbook.gr book (4 rows), «Παραμύθι για ένα παλικάρι που ξεκίνησε να μάθει τι θα πει φόβος», says "Public Domain" and names the Brothers Grimm (died 1859 and 1863), but not the translator of its Greek text, whose rights the page does not settle. It does not ship (the licence check, 2026-11-28).

So every document gets a **licence check** before its rows ship:
- someone reads the licence where the document states it (the book's page, the corpus's CLARIN:EL record, the story's page) and records it verbatim, with the version;
- when two statements differ, the stricter wins;
- an unversioned CC licence takes the version current when the document was published (4.0 from 2013-11-25, 3.0 before), noted "version not stated". An openbook.gr page gives only the year ("Έτος έκδοσης"): 2014 and later is 4.0, 2013 and earlier 3.0. A Global Storybooks story takes the version its master index links (`MASTER.md` of global-asp/global-asp: CC BY 3.0 or 4.0, CC BY-NC 3.0);
- public domain needs its basis: the author died more than 70 years ago (Greek law 2121/1993: 70 years after death), as Πηνελόπη Δέλτα (1874–1941).

The licences that ship: public domain, CC BY, CC BY-SA, CC BY-NC and CC BY-NC-SA, at the versions found. Never ND, never a bare permission to copy or distribute.

| Collection | Licence as the document or its record states it | Rows | Documents | Ships |
|---|---|---|---|---|
| CLARIN:EL, CGL Modern Greek Texts Corpora: corpus of Educational Textbooks (school textbooks; `inventory.clarin.gr/corpus/908`) | CC BY-NC-SA 4.0 | 668 | 523 | yes (Open question 26) |
| CLARIN:EL, Pedagogical Greek L2 textbooks corpus (`hdl.handle.net/11500/ATHENA-0000-0000-2631-E`) | CC BY-NC-SA 4.0 | 549 | 353 | yes (Open question 26) |
| CLARIN:EL, Babiniotis archive of everyday conversations (`…/11500/UOA-0000-0000-2515-F`) | CC BY-NC 4.0 | 739 | 371 | yes |
| CLARIN:EL, Corpus of written transcripts of everyday conversations of the Department of Linguistics (BabyLM's child speech; `…/11500/UOA-0000-0000-5D9C-9`) | CC BY 4.0 | 18 | 11 | yes |
| openbook.gr | CC BY-SA, 4.0 by its year | 211 | 5 | yes |
| openbook.gr | CC BY-NC-SA: 4.0 by its year (13 books) and 3.0 (5 books of 2011 to 2013) | 161 | 18 | yes |
| openbook.gr | Public domain (Πηνελόπη Δέλτα, 1874–1941) | 154 | 5 | yes |
| openbook.gr | CC BY-NC: 4.0 by its year (5 books) and 3.0 (one of 2012) | 112 | 6 | yes |
| Global Storybooks (BabyLM's GlotStoryBook) | CC BY 3.0 (23 rows), CC BY 4.0 (22), CC BY-NC 3.0 (1), as its master index links | 46 | 23 | yes |
| Vikidia | CC BY-SA 3.0 (the wiki's licence) | 1 | 1 | yes |
| openbook.gr | CC BY-NC-ND (BabyLM: CC-BY-NC) | 963 | 77 | never |
| openbook.gr | free copying, no adaptation | 225 | 21 | no (Open question 25) |
| openbook.gr | "Public Domain", no basis for the Greek text (an unnamed translation of the Brothers Grimm) | 4 | 1 | no |
| paidika-paramythia.gr | none found (BabyLM: Public Domain) | 893 | 140 | no (Open question 25) |
| free-ebooks.gr | none on the book pages (BabyLM: CC-BY-NC-SA 26, CC-BY-NC 8) | 34 | 7 | no (Open question 25) |
| All | | 4,779 | 1,562 | 2,659 |

As checked on 2026-11-28 (the licence check; the run's counts were 2,664 rows from 1,317 documents):
- The 2,659 rows that ship: 2,614 cells that showed a generated sentence and 45 skipped cells. The documents of 2,660 rows cleared the check; one of those rows fails gate 4 and is left out: κοιμάμαι's simple imperative passive εσείς, whose original has an apostrophe for a comma ("οι δυο' εμείς"), which the gate cannot tell from an elision. 850 rows have an allowed edit.
- By licence: NonCommercial 2,230 (CC BY-NC-SA 1,378, CC BY-NC 852), CC BY-SA 212, public domain 154, CC BY 63.
- Their documents: 1,316 BabyLM documents from 62 works (34 books, 4 CLARIN:EL records, 23 stories, 1 Vikidia page). The 7 free-ebooks.gr books and the Grimm book are refused.
- The repository is public, so its data files hold only rows that ship. Text under ND, or with no licence, is never committed, not even as data that does not ship: the repository would distribute it.

**Data files** (#385), plain text in Git beside #365's, UTF-8, tab-separated, a header line, no quoting.

**`Scripts/data/drill-examples/ell-corpus.tsv`**: one row per cell that takes a corpus sentence, sorted by `id`. 1.33 MB for the 2,659 rows of the first pack (about 2.5 MB for all 4,779).

| Column | Content |
|---|---|
| `id` | 3,000,000,001…: given once, in the order added, never reused (as #365's ranges) |
| `cell` | The cell key it was checked for; one row per cell |
| `doc` | Its document: BabyLM's `doc-id`, a row of `ell-corpus-documents.tsv` |
| `original` | The sentence as the document has it, runs of whitespace as one space (a tab cannot be a field) |
| `text` | What ships, NFC: `original` with only the allowed edits (Checks, 4) |
| `eng`, `rus` | LibreDict's translations: pass 1's, or pass 2's where it said `fix` |
| `model` | Pass 1's model id and date: it judged the pair, made `text` and translated |
| `check` | `ok`: pass 2 passed it as written or as fixed |
| `checked_by` | Pass 2's model id and date |
| `texts_sha256` | `texts_hash(text, eng, rus)`: what `check` was given on (#371) |

- One Greek text may be several rows, one per cell, since each row's translations were written to show its own cell's form. In the run, 133 texts serve two or more cells, and only 29 of them with the same translations. The build stores each row as a sentence of its own.

**`Scripts/data/drill-examples/ell-corpus-documents.tsv`**: one row per document a row cites (1,316 for the first pack), sorted by `doc`.

| Column | Content |
|---|---|
| `doc` | BabyLM's `doc-id` |
| `collection` | As the byline names it: `openbook.gr`, `CLARIN:EL`, `Global Storybooks`, `Vikidia` (and `free-ebooks.gr`, `paidika-paramythia.gr` if cleared) |
| `work` | The byline's first part. For a book: "author, «title»", the author as the book names them, without dates; «title» alone when it names none. For a corpus: the title of its CLARIN:EL record ("Babiniotis archive"). For a story of Global Storybooks: "title, author, translator" (CC BY asks for the title; kyukhin, 2026-11-28): the title is the first line of the story at `url`, as checked on 2026-11-28 ("Φωτιά, Deborah Namugosa, …, Eleni Manou"). For a Vikidia page: «title» |
| `licence` | `pd`, or a `CreditLicense` id: `cc_by_4_0`, `cc_by_sa_3_0`, `cc_by_sa_4_0`, `cc_by_nc_4_0`, `cc_by_nc_sa_4_0`, … |
| `statement` | The licence as the document or its record states it, verbatim: "Creative Commons BY-NC-SA (Αναφορά δημιουργού - Μη εμπορική χρήση - Παρόμοια διανομή)". For public domain, its basis: "Πηνελόπη Δέλτα, 1874–1941" |
| `url` | The document's page, or its corpus's handle |
| `checked_by` | Who read `statement` at `url`, and the date (the licence check) |

- The documents of one corpus repeat its record. The `doc` id ties each row to its text in BabyLM.
- **The pin.** The data files are the pin, as the Tatoeba subset is: `original` holds the text, and the documents file holds the licence. The parquet is gated (a Hugging Face login) and not committed. Its revision and sha256 are above, and the `data_source` version names the revision.
- **Licences of the files**: `Scripts/data/drill-examples/README.md` (new, a few lines) says what the folder is under:
  - `ell.tsv`: CC BY-SA 4.0;
  - each row of `ell-corpus.tsv`: under its document's licence, with LibreDict's edits and translations (Licences of what LibreDict adds, below);
  - the NonCommercial rows: no commercial use.

  The repository's MIT licence covers the software only.

**Checks** (the build's corpus gate; the build fails):
1. Ids in 3,000,000,001…3,999,999,999, unique and ascending; one row per cell. A cell the drill no longer asks makes its row stale: reported, never used.
2. The row holds its cell by the match rule. One row of the run fails it and is dropped: αργώ, aorist αυτοί, "Καλώς τους κι ας αργήσανε!", where ας blocks the aorist (rule 3).
3. At most 15 words, NFC, and both translations (two rows of the run have 16 words; neither is in the first pack).
4. **Never a word.** `text` has the words of `original`, in order, once these allowed edits are undone:
   - a leading speaker tag, dash, or exercise number or letter (`14)`, `19`, `(6δ)`, `ε.`) dropped. A speaker tag is a name of one or two words before a colon, as plays and transcripts write them (`*ΜΑ:`, `ΠΑΙΔΙ 6:`, `Ο Εβραίος:`, `(Ο τελωνειακός):`, `Σ.:`), or a narrator's part without one (`Αφηγητής`; as built, 2026-11-28). Each word of the name is capitalised or in capitals (a stray small letter allowed, as in `ΜΑρΘΑ:`), a number may follow (`ΠΑΙΔΙ-1:`), and a tag in parentheses may hold any words; so a clause before a colon (`Δεν μιλάω:`) is no tag and stays (CodeRabbit on #387);
   - a look-alike character mapped to its Greek letter (µ → μ, ∆ → Δ; a Latin A, O … inside a Greek word or alone; the digit 0 for the article Ο);
   - the case of the first letter;
   - punctuation, quotation marks and spacing; an elision apostrophe keeps to its word across a space (σ'ένα and σ' ένα, να' ναι and να 'ναι are the same words). Two apostrophes used as quotation marks are quotation marks: one that opens a word, not after a letter, and the next apostrophe, closing a word of two or more letters (or a final mark) and not followed by a letter (`'Ναι' είπε.` and `«Ναι» είπε.` are the same words; CodeRabbit on #387).

   An elision apostrophe ('πείσαν, σ' αγαπώ) and the comma of ό,τι belong to the word: a word-initial apostrophe with no such partner, or one whose next apostrophe follows a one-letter elision (σ', μ', τ'), is an elision. A number keeps its separators (1,5 is not 1–5) and its sign attached to it, also at the start of the text (-5 is not 5; a separate dialogue dash is punctuation). A changed, added, dropped or reordered word, or a moved accent, fails.
5. Greek: no δε, μη or τη before a vowel or κ, π, τ, ξ, ψ, μπ, ντ, γκ, τσ, τζ (the run's final-ν sweep, kept as a gate).
6. **Licence.** The row's document is in the documents file with a `checked_by`, and its `licence` is `pd` or a CC BY, BY-SA, BY-NC or BY-NC-SA id that `Credits.licenses` lists. Its `statement` names no NoDerivatives ("ND", "NoDerivatives", "NoDerivs", "Όχι παράγωγα") and is no bare grant to copy or distribute ("Ελεύθερη αναπαραγωγή", "Ελεύθερη διάθεση"). This is belt and braces against a mislabel like BabyLM's. The `statement` is not blank, and a statement that names a Creative Commons licence ("Creative Commons", "CC BY", "BY") says the ID's: the same NonCommercial and ShareAlike parts, and the same version when it gives any version number. A statement with several offers ("X or Y") is read offer by offer: one whole offer must name the ID's licence (an offer with no version matches; an offer that denies the licence, "Not licensed under CC BY 4.0", is no grant). A `checked_by` of spaces alone is none, for a document and for a corpus row. A Creative Commons ID needs a statement that names a Creative Commons licence, and a statement that restricts translation, derivative use or modifying the work never ships. Each offer names a licence family (BY, Attribution), not just "Creative Commons". `pd` needs a basis in `statement`: an author's life that ended by 1955 (`PD_DIED_BY`, 70 years in 2026). The NonCommercial ids pass only while `NC_ALLOWED` is true (Licences of what LibreDict adds).
7. `check` is `ok` with a `checked_by`, and `texts_sha256` matches. Otherwise the row is stale: reported, never used, and its cell falls back to its next sentence, or to its skip line (Skipped cells, below).
8. `work` and `collection` hold no `|`, the separator of the `author` field.
9. **A fallback for every corpus cell** (kyukhin, 2026-11-28, on CodeRabbit's review of #387: a corpus row that is excluded never leaves its cell empty). Built without any corpus row, as if each were stale or NonCommercial with `NC_ALLOWED` off, every cell of the coverage gate's scope that shows a corpus row still has a sentence or a line in `ell-skipped.tsv`; the sentence needs an `ok` pair verdict (while the pair gate is on) and, in a twin cell, an `ok` aspect verdict. The same holds for the build with only the NonCommercial rows dropped, where a non-NonCommercial corpus row may win a cell. A cell that has one then keeps one whichever corpus rows drop. As built: none fails, and the build with `NC_ALLOWED` off passes with 0 open cells.

**How it ships** (no new table; the format stays 4, and only `ell` changes):
- `example_sentence`: `id`, `'ell'`, `text`, and an `author` built from the documents file: `<work>|<collection>|<licence>|<change>`. `change` is `adapted` when `text` is not `original` (NFC), else empty: `Πηνελόπη Δέλτα, «Τρελαντώνης»|openbook.gr|pd|`. It is a structured text in a format-4 column, as the cell key is in `example_word.word`. Every text keeps an author (the step's gate).
- `example_translation`: `eng` and `rus`, their `id` the sentence's, author "LibreDict".
- `example_word`: the cell row, `ord` 1, its span by Match rule 6.
- **Sources by id**: Tatoeba below 10^9, Wiktionary 1,000,000,000 + n, generated 2,000,000,000 + n, corpus 3,000,000,000 + n. `source_of` gives 0 to 3, and Swift's `ExampleSource` gains `.corpus`.
  - The current app reads any id from 2·10^9 up as generated, so an old app would mislabel a corpus row. It never sees one: a pack version comes only with the app update that carries its catalog row (0237).
- **`data_source`** (one row, listed under `ell` in `packs.json`):

  | id | kind | Name | Version | Licence | URL |
  |---|---|---|---|---|---|
  | `corpus-ell-drill` | `example_sentences` | Greek texts via BabyLM-ell (drill examples) | `babylm-ell 5a8f8df0fc19` | the licences of the documents that ship, by name, as built: "public domain; CC BY 3.0; CC BY 4.0; CC BY-SA 3.0; CC BY-SA 4.0; CC BY-NC 3.0; CC BY-NC 4.0; CC BY-NC-SA 3.0; CC BY-NC-SA 4.0 (each document's own)" | `https://github.com/kyukhin/dict-app/blob/master/Scripts/data/drill-examples/ell-corpus-documents.tsv` |

**Choice** (amends "Choice", above):
1. Sources in this order: Tatoeba, Wiktionary, corpus, generated, so people's sentences come before generated ones. Tatoeba stays first: its translations are people's too. A cell spelt like its twin (#390) has its own order, "The choice in a twin cell": the cell's first form, then a row written for the cell (a data row, or the cell's own corpus row) before Tatoeba and Wiktionary, then this order.
2. Within a source, as today: the cell's first form first, then the row written for the cell, then the source's rank. A corpus row's rank is a data row's: 3 to 10 words, fewer words, the id.
3. **A corpus row serves its own cell** on its own `check` (the verdict, bound by its texts hash). **It serves another cell only with an `ok` verdict** in `ell-readings.tsv` for that (cell, id), as a spelling of another reading does (Match rule 5). Without one it waits: reported, not taken (Open question 30).
   - Why: the 2,664 rows hold 2,585 (cell, row) pairs besides their own. 858 of them (540 cells) would take a cell that shows a generated sentence or none, and none of these pairs was checked for that cell (594 are spellings of another reading anyway). Taking them would fail the pair gate.
   - With this rule, the pair gate does not change and passes. Exactly the corpus rows' own cells change.
4. Nothing else moves, except where the twin order puts a row written for the cell before Tatoeba and Wiktionary. Other Tatoeba and Wiktionary cells keep their sentences, and the word examples keep their hash.

**The pair gate** is unchanged. A corpus row's own `check` joins its inputs (`data_verdicts`), as a data row's does, and `ell-readings.tsv` may name corpus ids.

**Skipped cells.** 45 of the rows that ship (67 in the run) are for cells in `ell-skipped.tsv`: a writer found no natural sentence there, and a person's text shows one. The corpus row wins (kyukhin, 2026-11-28). kyukhin reads all 45 with the sample.
- **The skip line stays as the fallback** (kyukhin, 2026-11-28, on CodeRabbit's review of #387; the draft removed it). These cells have no generated row, so without the line a corpus row that drops (stale, or NonCommercial with `NC_ALLOWED` off) would leave its cell open and fail the coverage gate. The build reads a skipped cell's line only when no sentence ships for it: its own corpus row ships over the line, and any other sentence that holds the cell stays out, as #365's skips keep it (12 skipped cells have one). All 45 rows are NonCommercial, so with `NC_ALLOWED` off all 45 cells are skipped again (Checks, 9).
- The run counted its cells against an earlier data file: αρέσω's continuous να εμείς has taken a generated row since, which its corpus row now replaces. The PR recounts against master, and a cell that has taken a Tatoeba or Wiktionary sentence since keeps it.

**The re-read skips** (#371's pipeline; kyukhin, 2026-11-28: they land in #385 as ordinary generated rows). A reviewer's sample of #371's skips found 6 of 30 wrong (Claude's read in a separate session, accepted by kyukhin, 2026-11-27).
- **The re-read**: 2,301 skipped cells were read again (batches s1 to s6) by a writer with the review's rules: a generic reason is no reason; never skip because a frame would repeat; a feeling's change of state is fine after μη, δεν αξίζει, δεν θέλω, δεν χρειάζεται; a bounded aorist is normal; a personal passive exists when Greek says it. The writer wrote 1,628 rows, and the other cells stay skipped with a reason that names what Greek says instead.
- **The check**: a separate second pass, in a fresh context, checked every row: 1,293 `ok`, 244 fixed (the text or a translation), 91 rejected. 1,537 rows land; the cells of the 91 stay skipped.
- **The rows**: `ell.tsv` rows of source `generated`, ids from 2,000,021,805 (after the highest today, 2,000,021,804). Their `model` is the writer's id and date, their `check` `ok` with the second pass's `checked_by`, and their `texts_sha256` the hash of the text, English and Russian as checked (`--add`). A fix takes the fixed fields; an empty fixed field keeps the row's own (68 fixes leave `fixed_text` empty).
- **Where they land**: all 1,537 are in the B1/B1 scope, and each holds its own cell by the match rule (measured). None of these cells has a corpus row. Their 1,537 skip lines go. The 764 other cells re-read keep their lines with the re-read's reason (as `merge_all.py` applies a batch): 673 the writer's new one, which names what Greek says instead, and 91 "rejected by the check: …", each checked by the second pass of 2026-11-27.
- **Other cells they hold**, by the choice as it stands (Tatoeba, Wiktionary and the own row first):
  - 582 holds in cells with a Tatoeba or Wiktionary sentence, 119 in cells with their own generated row, and 296 spellings of another reading: none of them changes a cell;
  - 28 may outrank another cell's generated row, and 4 fill an empty cell beyond the scope: at most 10 cells change.
  - The pair gate catches any such new pair. The PR runs `--pairs` and the pair check on them, as #371's Pipeline 7.
- `ell.tsv` grows by 0.6 MB, from 7.9 to 8.5 MB. `ell-skipped.tsv` loses the 1,537 lines of the re-read rows: from 6,406 to 4,869, 4,806 of them in the B1/B1 scope (45 of those the corpus rows' cells, which keep their lines as the fallback; 4,761 skipped cells without a sentence).

**The replacement rule** (kyukhin, 2026-11-28, from the reviewer's patterns 2 and 3; approved by kyukhin on 2026-11-30). A sentence written by a person is not better by itself. A corpus row replaces a generated sentence only when it is self-contained and at least as good for a learner:
1. **Self-contained.** It makes sense alone. No pronoun or demonstrative whose referent the reader must guess when the meaning hangs on it («αυτά» with no antecedent: "these things" or the children?). A three-word reply with a pronoun pointing at nothing («Δεν το αντιγράψατε.», «Ναι, την καθάρισα.») is correct but poorer than a full sentence. A line that means nothing without its context («Με την πρώτη θα πέσουν!») goes back. Ordinary clitics in a clear sentence are fine.
2. **No speaker tag or speech frame** in the text: «…, είπε του Αποστόλη». A leading speaker tag that gate 4 drops is not in the text.
3. **No archaic, katharevousa, dialect or old literary word or syntax** a learner should not copy: «ενθυμήσεις» (today αναμνήσεις), the genitive for the indirect object after είπε. Slang stays out.
4. **The edits did not change the reading.** «Μόνη η γερόντισσα μαγείρευε» without its comma reads first as "Only the old woman was cooking", while the translations say "on her own": back.
5. **By source**, the check looks hardest at these places. A place to look is not a reason to send a row back: the row goes back only by rules 1 to 4.
   - speech transcripts: fragments and grammar slips («θα κλαίγομαι πάρα πολλά» for πάρα πολύ; «Δε μ' έχεις δει εγώ να χτυπιέμαι», with εγώ after μ');
   - old literature: archaic words and syntax;
   - textbooks: bare task lines («Να αναπτύξετε ένα παράδειγμα.»). A task line that is a whole, clear sentence stays (kyukhin, 2026-11-29: A4 and A44 stayed).
6. **For a skipped cell** the alternative is no sentence at all, so the row stays unless it has a slip, broken syntax, an archaic word, or means nothing alone.

Accepted, never sent back for:
- a passive in its own everyday sense (below);
- a variant form of the cell (χρώσταγα, φιλάνε), which the drill then asks (below);
- either final-ν spelling (δε θέλεις, το γιατρό), as the reviewer advised; gate 5 does not change;
- a short sentence that is whole («Άντε, τελειώνετε!»).

The translations are checked again with it: the sense the Greek has (γελιέμαι "or am I mistaken?", not "am I being fooled?"), the referent («τη» is «её», not «это») and the aspect («С чего бы тебе пропадать?», not «пропасть»).
- It is a rule for the data, not for the build: a row that fails it leaves `ell-corpus.tsv`, and the choice does not change.
- It applies to every corpus row: the review round's re-check reads all of #385's ("How the data was made"). Pass 1 of a later round (Common Voice, MASSIVE, Pame!) takes it as its own rule, and its pass 2 checks it.

**A passive in its own everyday sense** (kyukhin, 2026-11-28, from the reviewer's pattern 6; approved by kyukhin on 2026-11-30). One rule for corpus and generated rows:
- A cell's sentence uses the verb in its list sense. A passive form may also be used in the real everyday sense of that passive when the list's gloss does not name it: ασκούμαι "exercise", αφαιρούμαι "get distracted", συγχωρείστε. Slang stays out.
- It holds for the corpus rounds' two passes, the generator's brief and the second pass (#365, #371), and both re-checks of the review round. It widens #365's skipped cells ("forms not used in the list's sense") and #371's "a B1 verb in its list sense" for passives only.
- Before it, writers skipped passives for this reason (αγριεύομαι, ρίχνομαι, χαρίζομαι), while the corpus rows used them. The skip lines whose reason cites a sense outside the gloss (about 490; a search of `ell-skipped.tsv` for "sense", "gloss" or "meaning" finds 493 on 2026-11-28) are read again with this rule in #388 (v2.1.0), not in #385. Until then they stay. #388's selection, which also finds lines that name a sense with other words, is in "Passive skips read again (#388)".

**Variant forms** (kyukhin, 2026-11-28, from the reviewer's pattern 1; approved by kyukhin on 2026-11-30).
- A cell can hold several forms, and its sentence shows one of them. A person's sentence often shows a colloquial or regional variant: χρώσταγα, φιλάνε, προχωράμε, ξεχνάει, χαλάμε. Such a row stays.
- The drill asks the form the sentence shows, which the app reads from the highlight: that is #389's, on master (0132, "The form the example shows (#389)"; "The asked form", above). So the data, the build, the choice and the pack do not change.
- Measured on #385's first pack (2026-11-28): 158 of its 27,417 cell rows show another form than their cell's first (corpus 85, Tatoeba 57, Wiktionary 11, generated 5). In `ell.tsv`, 16 generated rows show another form; 5 of them ship.
- Every cell row's highlight ends on exactly one form of its cell: no cell holds two forms with the same last word (measured over the 57,034 cells). 0132's data test checks it on the pack.
- The 158 cells went to the reviewer as a list (`shown-forms.tsv` in the round's working files, not committed: lemma, cell, first form, shown form, source). Some show that the table's order is wrong: άκου is the everyday form, so άκουγε should not come first. Those cells are #388's first fixes (kyukhin, 2026-11-29), and they do not block #385.

**How the data was made** (in order, for whoever repeats it with the next source):
1. The run: candidates, pass 1, pass 2, the final-ν sweep ("The run", above).
2. The licence check ("Licences", above).
3. The re-read of #371's skips ("The re-read skips", above).
4. **The review round** (kyukhin, 2026-11-28; approved by kyukhin on 2026-11-30). The bracketed counts are filled in by the PR, as built.
   - **The sample** (`drill-examples-sample.md`, Open question 29), read by a reviewer (Claude's read in a separate session, accepted by kyukhin, 2026-11-28). It read 96 corpus rows and 30 re-read rows:
     - A, corpus rows that replace a generated sentence: 43 of 50 ok;
     - B, corpus rows of skipped cells: 44 of 46 ok;
     - C, re-read rows: 22 of 30 ok.

     No corpus row showed a wrong form for its cell. The reviewer named six patterns to check across all rows: decided on 2026-11-28 (Decisions).
   - **The point fixes**, on the sampled rows:
     - A: A7, A20, A29, A33, A34, A37 and A43 go back, and their cells show their generated rows again; A4's translations are fixed ("Elaborate on one example.", «Подробно разберите один пример»);
     - B: B18 and B43, both slips in transcripts, are dropped, and their cells fall back to their skip lines; B7's, B16's and B25's translations are fixed;
     - C: C14's skip returns; C5, C6, C7, C11, C15, C18 and C22 take the reviewer's Greek, keeping their ids, with translations written and checked as a re-check fix (below); C3's Russian is fixed.

     The reviewer wrote these fixes and kyukhin accepted them. A translation fixed as the reviewer wrote it carries `checked_by` "Claude's read in a separate session, accepted by kyukhin 2026-11-28" and a new `texts_sha256`. A C row the reviewer rewrote carries the same value in `model`, since the reviewer wrote its Greek. Its translations follow the generator's rules, and the fresh check (below) gives its `checked_by`.

     As applied (2026-11-30). A, B and C are the rows of the sample the reviewer read (`review-385-sample.md` in the round's working files, drawn before the licence check's last cut), each found by its text: `drill-examples-sample.md` at `4009d43` was drawn again from the final file and numbers other rows. A4's Russian takes the sentence's full stop. B7's English, whose "or" the row already has, became "Well now, am I seeing right or am I mistaken?" on the reviewer's second read (Claude's read in a separate session, accepted by kyukhin 2026-11-30, its `checked_by`); its Russian stays.
   - **Corpus re-check**: every corpus row the sample did not read. A model in a fresh context applies the replacement rule (above) and checks the translations again. Each row gets one verdict, with a reason for each but `keep`:
     - `keep`;
     - `fix`: new English and Russian; the Greek never changes;
     - `back`: the row does not ship.

     Which rows it reads. `ell-corpus.tsv` has 2,659 rows, and the sample read 96. The 12 batches left out every row whose text matched a sampled text, so they read 2,559. That also left out 5 rows that share their sentence with a sampled row of another cell, although the sample did not read them for their own cell: αποφεύγω|subjunctiveContinuous.active|2sg, βάφω|futureContinuous.active|1pl, ζεσταίνομαι|present.passive|1pl, κρυώνω|imperfect.active|1sg and καταλήγω|futureContinuous.active|2sg. An extra batch checks those 5.

     Task lines. The batches sent 121 rows back for being textbook task lines. Rule 5 now says a task line is a place to look, not a reason to send a row back (kyukhin, 2026-11-29). Those 121 are judged again under that wording, and each keeps its verdict only by rules 1 to 4.

     Result, as built: keep 1,720, fix 34, back 810 of the 2,564 rows read (the 121 task lines judged again: keep 78, fix 3, back 40; the extra 5: keep 4, back 1). The backs by the rule their reason names: rule 1 262, rule 2 39, rule 3 20, rule 4 1, rule 5 24, the list sense ("A passive in its own everyday sense", first point) 51; 413 reasons name no rule. The 262 include K15, συμπληρώνω's present εσύ (3000002198), whose reason named the list sense wrongly and named no rule; the reviewer moved it to rule 1 (the look at the backs, point 5), so the 413 do not count it. With the sample's 9 rows back, 819 of the 2,659 rows leave (30.8%, against the 10 to 18% the first sample predicted).
   - **Re-read re-check** (every re-read row the sample did not read: 1,507 rows in 7 batches), one more strict check by a model that did not write them, against what the review found:
     1. the row against its old skip reason: a row that reuses the frame its skip rejected is no fix;
     2. crutches: a dog as the subject to make a passive or a feeling work, «πάντα» carrying the sentence, «όσο περισσότερο» without «τόσο», a future nothing motivates, a thought left incomplete, a place or habit that does not fit the act, words no such speaker would say;
     3. sense, by the passive rule above;
     4. a first reading that misleads;
     5. natural English and Russian.

     Verdicts: `ok`; `fix`, a natural sentence for the same cell, by the generator's rules, through `gate.py`'s form gate; or `skip`, with a reason that says what Greek says instead. A row that is only flagged by a text search is `ok` when natural: no quota. Result: ok 1,029, fix 463 (437 with new Greek, which the fresh check reads; 26 of the translations only), skip 15.
   - **The strict pass** (kyukhin, 2026-11-29). The re-read re-check fixed only about 7% of its rows for quality, against the quarter the reviewer found weak. So a separate model read every row it left `ok` (1,029, in 5 batches) by its points 1 to 5, strictly: `ok`; `fix`, the translations only; or `fail`, which sends the cell back to its skip line with the reason, never new Greek. Result: ok 940, fix 28, fail 61 (by point: 1 9, 2 35, 3 13, 4 4).
   - **A fresh check of new Greek** (kyukhin, 2026-11-29; Open question 32). A separate pass in a fresh context checks every row whose Greek the round rewrote, with its translations, as #371's review rows were. That includes the reviewer's C sentences and the re-read re-check's fixes. The check also sees the cell's old skip reason. A fix of the translations alone needs none.
     - A rewrite that fails is not rewritten a third time.
     - A rewrite made for a quality fault sends its cell back to its skip line, with the check's reason.
     - A rewrite made only because the row nearly copied another row of the verb goes back to its original row, the one at the round's base (kyukhin, 2026-11-26: never skip a cell for a repeat).
     - A rewrite for a quality fault, or the reviewer's, whose only fault in the check is a near copy (point 6) ships as rewritten, by the same rule.

     Result, as built: 444 checked (369 rewrites for a near copy, 68 for a quality fault, the reviewer's 7 C rows): 319 ok (301 as they are, 18 with translations fixed, or for the reviewer's rows written), 107 back to the original row, 8 back to the skip (C6 among them), and 10 that failed only as near copies ship as rewritten. One of those 10 is C7, whose Greek the reviewer wrote with no translations, and a check that fails a row gives none: the reviewer wrote them on 2026-11-30 ("At our meetings we'll all be expressing our opinions freely.", «На наших собраниях мы все будем свободно высказывать своё мнение.»; Claude's read in a separate session, accepted by kyukhin, its `checked_by`), and its original row does not stay.
   - **What changes in the data**:
     - a corpus `back` leaves `ell-corpus.tsv`, and its id is not reused. A document no row cites any more leaves the documents file. Its cell shows its generated row again, or, for a cell a writer skipped, falls back to its skip line;
     - a corpus `fix` takes its new `eng` and `rus`, a new `texts_sha256`, and the re-check's model and date in `checked_by`;
     - a re-read `fix` keeps its id and takes the new text and translations: its writer's id and date in `model`, the fresh check's in `checked_by`, and a new `texts_sha256`;
     - a re-read `skip` leaves `ell.tsv`, and its cell's skip line comes back with the new reason and the re-check in `checked_by`; so does a strict-pass `fail`, and a fresh-check `fail` of a quality rewrite;
     - a translation fix of the strict pass or the re-read re-check takes its new `eng` and `rus`, the pass's model and date in `checked_by`, and a new `texts_sha256`;
     - a kept row does not change;
     - a #385 row that a twin cell shows (#390) needs an aspect verdict. The reads of 2026-11-29 on #385's pack (the aspect read of 48 pairs, and #390's overlap read) are recorded as master records them, each only for the texts the read saw: 45 lines, 44 `ok` and the `no` on κουνώ's continuous imperative εσύ corpus row («Κούνα και συ τα χέρια σου.»), whose cell then shows its row 2000014429 with master's verdict. In a twin cell a corpus row written for the cell takes the place the twin rule gives the cell's own row, before its generated row (Choice 1's order among the rows written for the cell).
   - The rebuild runs every gate. A rewritten row's new pairs get the pair check (`--pairs`), until none is left unchecked. As built (2026-11-30), the first rebuild listed two pairs, read by the reviewer the same day (Claude's read in a separate session, accepted by kyukhin; `checked_by` claude-opus-5-5 2026-11-30, the hash of what each pair ships with): αγαπάω|subjunctiveContinuous.active|3pl took the rewritten row 2000022591 («Δεν είναι ανάγκη να μεταμορφώνεσαι για να σε αγαπάνε.», written for μεταμορφώνομαι), `no`: the subject of αγαπάνε is an unnamed "they", and μεταμορφώνεσαι is above an A1 verb's words, so the cell keeps 2000002016; μεταφέρω|subjunctiveContinuous.active|2sg, a twin cell, shows its rewritten row 2000022592 («Είναι ωραίο να μεταφέρεις στα παιδιά τις ιστορίες της γιαγιάς.»), whose aspect read had seen the old text, `ok` (aspect: a lasting habit). The rebuild then passes every gate.
   - Counts after the round, as built (2026-11-30, with the second sample's five changes): 1,839 corpus rows (1,838 ship; κουνώ's has a `no`), 1,448 re-read rows, 4,958 skip lines (4,852 skipped cells of the B1/B1 scope without a sentence). Sentences written by people (Tatoeba, Wiktionary and corpus) are 20.0% of the scope's 26,917 cells with a sentence (Tatoeba 3,239, Wiktionary 319, corpus 1,831); on master `9473f5e`, before #385, the same share is 14.0% (Tatoeba and Wiktionary, 3,558 of 25,426 cells), and it was 23.2% in #385's first pack. Drill rows 9,363,456 bytes installed and 1,773,472 to download. More in History.
5. **The second sample** (kyukhin, 2026-11-28 and 2026-11-29; Open question 31), from the re-checked data, before the merge. It is drawn by risk, not at random:
   - 20 corpus rows: 8 from transcripts (the two CLARIN:EL conversation corpora), 6 from old literature (Πηνελόπη Δέλτα's works, where the sample's archaic rows came from; the tool names the works), and 6 of five words or fewer from any source. Each group is drawn from the rows the groups before it did not take;
   - 30 re-read rows: 20 that the re-check left ok and 10 that it rewrote.

   Why not at random: a set with the first sample's defect rate (7 of 50) still passes 19 of 20 about one time in five.
   - **The bar** stays: kyukhin's ok when at least 19 of the 20 corpus rows and 28 of the 30 re-read rows are ok. "Ok" means the reader would leave the row as it is, so a weak row counts against the bar. A wrong form or meaning fails it.
   - **Beside it**, the sample shows the re-check's verdict counts with the first sample's prediction: 10 to 18% of the corpus rows back, and 20 to 30% of the re-read rows fixed or skipped. A count far outside that range means the re-check was too lenient or too strict, and the round is looked at again before the sample is read.
   - Below the bar, the pattern found is swept across every row it can touch (#371's "Sweeps"), and a new sample is drawn.
   - **The look at the backs** (kyukhin, 2026-11-30). The corpus rows went back at 30.8%, far above the prediction, so before the draw a reviewer read 20 of the 810 backs, drawn at random (seed 20261130), each with its reason and what its cell shows instead (Claude's read in a separate session, accepted by kyukhin). All 20 are right, so the strictness stands and the sample is drawn. The prediction was off, not the rule: it came from the first sample, read more loosely than the rule then asked. The backs fall where rule 5 says to look hardest, as shares of the rows the re-check read: transcripts 40% (293 of 733), literature 35% (230 of 662), school textbooks 28% (179 of 642), textbooks for learners 20% (108 of 527). One back's reason was wrong: συμπληρώνω τα εικοσιένα is the list sense "complete", and the row («Τότε συμπληρώνεις τα εικοσιένα σου;») stays back by rule 1, since «Τότε» points at a date the reader never sees.
   - **The second sample, as read** (kyukhin, 2026-11-30; Claude's read in a separate session, accepted by kyukhin). Corpus rows: 19 of 20, at the bar, accepted with no further sample. Re-read rows: 26 of 30, below the bar; no row in either part had a wrong form or meaning. In the continuous να the re-read rows were 13 of 13, and its 621 re-read rows are accepted; in the continuous future, 13 of 17. Five changes, each with `checked_by` "Claude's read in a separate session, accepted by kyukhin 2026-11-30": corpus row 3000000184 (ανεβαίνω's aorist εμείς, «Όχι, στο τραπέζι δεν ανεβήκαμε.», a reply whose point is outside the sentence) goes back, and its cell shows its generated row; the re-read rows 2000022254 (δροσίζω's continuous future εγώ), 2000022976 (σπάζω's, εσύ), 2000022934 (σκίζω's, εσείς) and 2000023144 (τοποθετώ's passive, εμείς) leave `ell.tsv`, and their skip lines return with the reviewer's reasons. The last two were rewritten in this round, so they are not rewritten a third time.
   - **Before the merge: #395** (kyukhin, 2026-11-30: PR #387 waits for it). A checker pass over the 827 re-read rows in the continuous future, with two outcomes only: keep, or restore the skip (no new Greek). Its brief names the failures the second sample showed: the frame the skip ruled out, a sentence that exists only to fill the cell; not how Greeks say it, a first- or second-person passive where Greek uses the active, a verb in another verb's place. Expected: 10 to 30% of the 827 skipped; a count far outside is looked at before the sample is drawn. Then a sample of 20 of these rows, read by the reviewer; the bar is 18 of 20 fine and none wrong. As done: point 6.
     - The same read takes 6 corpus rows of Πηνελόπη Δέλτα's «Στα μυστικά του βάλτου» (kyukhin, 2026-11-30), drawn at random from the rows that ship, as the 20 are (point 6): the second sample's old-literature group missed the book (Tools). A row the reviewer would not leave as it is goes back to its generated row.
6. **The continuous-future pass** (#395; kyukhin, 2026-11-30), before the merge. The re-read rows in the continuous future were 827. The second sample read 17 of them: 13 fine, and 4 whose skip lines came back (point 5). A model in a fresh context, which wrote none of them, read the other 810 in 6 batches, with two outcomes only: `keep`, or `skip`, which restores the cell's skip line; it writes no Greek. Its brief named the two failures the second sample showed:
   1. the sentence exists only to fill the cell, above all in the frame its old skip reason ruled out (δροσίζω, σπάζω);
   2. not how Greeks say it: a verb in another verb's place, or a first- or second-person passive where Greek uses the active or an indefinite "they" (σκίζω, τοποθετώ).

   Result: keep 726, skip 84 (10.4%), at the low end of the reviewer's estimate of 10% to 30%: 83 from the pass and one from kyukhin's sample of 2026-12-03 (20 kept rows and 6 corpus rows, seed 20261202), which passed with 19 fine, 1 weak and none wrong; the weak row's skip returned (στύβω · futureContinuous.active · 3pl: one occasion with no duration or habit, where Greek says θα στύψουν), and the 6 corpus rows stay. By the words of the 83 reasons: the frame the skip ruled out, or a sentence built to fill the cell, 43; not how Greeks say it 33; a one-off act or a state that nothing makes ongoing 7.
   - **What changes in the data**: a `skip` leaves `ell.tsv`, and its cell's skip line comes back with the checker's reason and `checked_by` claude-opus-5-5 2026-12-02 (the sample's row: its line as it was, claude-opus-5-5 2026-11-26). No line of `ell-readings.tsv` names these rows. A kept row does not change, also where the checker noted a loose translation (17 notes: the pass judged the Greek).
   - **Counts after it**, as built (2026-12-04): 1,839 corpus rows (1,838 ship), 1,364 re-read rows (739 in the continuous future), 5,042 skip lines (4,936 skipped cells of the B1/B1 scope without a sentence). Sentences written by people are 20.1% of the scope's 26,833 cells with a sentence (Tatoeba 3,239, Wiktionary 319, corpus 1,831). Drill rows 9,330,688 bytes installed and 1,767,808 to download, in `ell-2311de5b741c`. Every gate passes, open 0.
   - **The sample**, for the reviewer: 20 of the 727 kept rows, drawn at random (`random.Random(20261202).sample`, the rows in id order; the second sample's 13 are not among them), and 6 of the 86 rows of «Στα μυστικά του βάλτου» that ship, drawn the same way, leaving out the one the second sample read. `--sample` cannot draw them, since none of its groups is one tense or one book (`--by-risk` takes old literature from all of Πηνελόπη Δέλτα's works), so a script outside the repository draws them and shows each row as `--sample` does. The bar: 18 of the 20 fine and none wrong; a corpus row the reviewer would not leave as it is goes back to its generated row.
7. **The passive skips read again** (#388, after the merge of #385): "Passive skips read again (#388)", below. It uses the passive rule of point 4 on the skip lines that rest on the list gloss.

**The generated rows a corpus row replaces** stay in `ell.tsv`, unchanged. They stop shipping where no other cell uses them. As built: 2,597 of the 2,614 cells that showed a generated sentence showed their own row; 2,592 of those rows leave the pack, and 5 still serve another cell through an `ok` verdict (the other 17 cells showed a row written for another cell, which stays where it serves).
- They are checked data and the fallback. When a corpus row goes, its cell gets its generated row back at the next build with no new generation; a cell a writer had skipped gets its skip line back (Skipped cells). A corpus row can go when:
  - its document's licence changes;
  - a takedown request comes;
  - `NC_ALLOWED` goes off;
  - a sample rejects it.
- The report counts them: "superseded by a corpus row". `ell.tsv` stays 7.9 MB.

**Attribution.**
- **Where it shows** (kyukhin, 2026-11-28: the provenance must not crowd the sentence; the choice and its reasons are in Decisions).
  - The provenance is the byline, in small secondary type under the sentence and its translation. That is where every example's byline already sits: `ExampleSentenceView`'s third line, `.caption`, `.secondary`.
  - The sentence stays `.body` at the top, its translation `.body` and secondary under it, and the provenance last.
  - It wraps and is never truncated; `.caption` scales with Dynamic Type. In the drill it scrolls with the panel (0132: at most half the run's height), so the sentence stays first and in view.
  - The example stays one VoiceOver element, read as sentence, translation, provenance (`accessibilityLabel`, below). No ⓘ and no popover: `ExampleSentenceView` and the panel's layout do not change.
- **Byline** (kyukhin's rule of 2026-11-22: every example names its source):

  | Sentence | Byline (en) | VoiceOver (en) |
  |---|---|---|
  | Corpus, as the document has it | Πηνελόπη Δέλτα, «Τρελαντώνης» · openbook.gr · public domain · translation: LibreDict, generated | From Πηνελόπη Δέλτα, «Τρελαντώνης», openbook.gr, public domain; translation generated by LibreDict |
  | Corpus, adapted | Babiniotis archive · CLARIN:EL · CC BY-NC 4.0 · adapted · translation: LibreDict, generated | From Babiniotis archive, CLARIN:EL, CC BY-NC 4.0, adapted; translation generated by LibreDict |

  - The licence is named as Credits' Licenses section names it (`CreditLicense.name`, untranslated); "public domain" is translated.
  - Work, collection and licence are each isolated in FSI…PDI; the Arabic values start with U+200F (#119). VoiceOver reads a Greek work in the Greek voice (`spoken(_:lang:)`).
  - An `author` field that does not parse into its four fields (never, per the gates) shows as it is, with the translation note.
- **The change note** (CC BY 4.0 §3(a)(1)(B): "indicate if You modified the Licensed Material"; kyukhin, 2026-11-28, Open question 27):
  - "adapted" marks the 850 rows whose punctuation, capitals, quotation marks, a look-alike letter or a speaker tag LibreDict changed;
  - every row also says its translation is LibreDict's, the adaptation all of them have;
  - the data file keeps `original`, and Credits links to it, so each row's change can be seen (§3(a)(2): in any reasonable manner).
- **Credits**:
  - one new line, `credits.dataSources.corpus` (Strings), crediting `corpus-ell-drill`;
  - `CreditLine.license` becomes `licenses: [String]`, since this line names several. The other lines keep one;
  - the Licenses section gains CC BY 4.0, CC BY-NC 4.0 and CC BY-NC-SA 4.0, and the other versions the licence check found: CC BY-NC 3.0 and CC BY-NC-SA 3.0 (CC BY 3.0 and CC BY-SA 3.0 are there already);
  - `CreditsTests` checks that each licence the line names is recorded in the `data_source` row, and that the Licenses section lists exactly the licences the lines name.
- **Licences of what LibreDict adds.** A row's edits and translations are shared under its document's licence, at the version the document states: a CC BY-NC 3.0 document's rows under CC BY-NC 3.0, a CC BY-NC 4.0 document's under CC BY-NC 4.0, and likewise for BY, BY-SA and BY-NC-SA. The build and the byline do exactly that: the byline and the `data_source` row name the document's licence and version, and the translation note says only "LibreDict, generated"; nothing records a 4.0 licence for a 3.0 document. A public-domain row's are under CC BY-SA 4.0, as LibreDict's own data.
  - ShareAlike covers the row and its translations, not the rest of the pack. The pack is a collection, as the CC BY-SA Wiktionary rows already sit beside other data.
  - The packs come from GitHub Releases as plain SQLite files, outside the App Store's DRM, as the CC BY-SA rows already do. So no technological measure restricts them (CC 4.0 §2(a)(5)(C)).
- **NonCommercial**: 2,230 of the 2,659 rows. They ship while LibreDict is free, with no ads and no purchases (kyukhin, 2026-11-27).
  - `NC_ALLOWED` in `build_examples.py` records it. A change to the app's business model turns it off first. Each of those cells falls back to its generated row, or, for the 45 cells a writer skipped (all NonCommercial), to its skip line, so no cell opens (Checks, 9; kyukhin, 2026-11-28). As built with `NC_ALLOWED` off: 2,185 cells show their generated rows again, the 45 are skipped, and the coverage gate passes with 0 open cells.
  - The release notes of the `packs-YYYYMMDD` release that carries the pack (0237, "Release") say that `ell` holds NonCommercial rows.
  - Credits names BabyLM-ell as the route, as kaikki.org is named for Wiktionary.

**Size** (measured as the build measures: `dbstat` on a VACUUMed file of the rows alone; xz preset 6; real spans, and `author` fields built from BabyLM's metadata):

| Drill rows | Cell rows | Installed | Download |
|---|---|---|---|
| Today (`ell-b5b2b8b8ff22`) | 25,832 | 8,540,160 | 1,605,700 |
| With the 2,664 corpus rows | 25,877 | 8,794,112 (+0.25 MB) | 1,687,820 (+0.08 MB) |
| With the 1,537 re-read rows | 27,369 | 9,170,944 (+0.63 MB) | 1,708,768 (+0.10 MB) |
| **With both (#385's pack)** | 27,414 | 9,420,800 (+0.88 MB) | 1,792,188 (+0.19 MB) |
| As built (`ell-b2cfa5e98728`, 2026-11-28: 2,659 corpus rows and the 1,537 re-read rows) | 27,417 | 9,453,568 (+0.91 MB) | 1,793,760 (+0.19 MB) |
| After the review round (`ell-23ce0e1c3717`, 2026-11-30: 1,839 corpus rows and 1,448 re-read rows, on master with #390's rows) | 27,325 | 9,363,456 (+0.82 MB) | 1,773,472 (+0.17 MB) |
| After #395 (`ell-2311de5b741c`, 2026-12-04: 1,839 corpus rows and 1,364 re-read rows) | 27,241 | 9,330,688 (+0.79 MB) | 1,767,808 (+0.16 MB) |
| Both, if every document of the run were cleared (4,778 corpus rows; estimated from the corpus-only measures) | | about 9.8 MB | about 1.86 MB |

- The corpus rows grow the drill rows although each replaces a generated one:
  - a corpus row's Greek, English and Russian take 227 bytes against the replaced row's 207;
  - the `author` field takes about 0.18 MB;
  - the replaced generated sentences leave the pack.
- A re-read row takes 252 bytes of text, about 410 installed.
- The budget stays 11 MB (`DRILL_BUDGET`), with 1.58 MB to spare. The `ell` pack grows from 69.2 to about 70.1 MB installed and from 13.5 to about 13.7 MB to download. The App Store download does not change.
- As built (2026-11-28): drill rows 9,453,568 bytes installed (1.55 MB to spare); `ell-b2cfa5e98728`, 70,090,752 bytes installed and 13,689,712 to download (+917,504 and +181,332 against `ell-b5b2b8b8ff22`; 0237).
- As built after the review round and the second sample (2026-11-30): drill rows 9,363,456 bytes installed (1.64 MB to spare) and 1,773,472 to download; `ell-23ce0e1c3717`, 69,996,544 bytes installed and 13,676,712 to download (+806,912 and +168,636 against master's `ell-e0a7b841386a`; 0237).
- As built after #395 and the sample (2026-12-04): drill rows 9,330,688 bytes installed (1.67 MB to spare) and 1,767,808 to download; `ell-2311de5b741c`, 69,967,872 bytes installed and 13,666,620 to download (+778,240 and +158,544 against master's `ell-e0a7b841386a`; −28,672 and −10,092 against `ell-23ce0e1c3717`).

**Report.** `examples-qa.md`'s "Drill cells" gains:
- a corpus column in every coverage table;
- the corpus rows by collection and licence, shipped and not, with the reason: licence, stale, skipped, form, words or Greek;
- the adapted rows;
- the waiting pairs: other cells a corpus row holds without a verdict;
- the generated rows superseded by a corpus row;
- the documents by licence.

**Tools** (`drill_examples.py`):
- `--add-corpus <file>` appends corpus rows with their ids and texts hashes (a hash for every row, whatever its `check`, since the corpus gate wants one). It refuses a row whose document is not in the documents file, or a record with more fields than the header. Ids come after the highest ever given, kept in `ell-corpus-last-id.txt`, so a row taken out never frees its id; one import runs at a time, and the corpus file is replaced only after the new one is written.
- `--sample 30 --base <rev> --corpus 50` writes `drill-examples-sample.md`. First 50 corpus rows, drawn with a seed from `ell-corpus.tsv`'s sha256; for each it shows `original` (where it differs), `text`, the byline and both translations. It then lists the corpus rows of the cells `<rev>`'s `ell-skipped.tsv` lists, the 45 (kyukhin, 2026-11-28, Open questions 28 and 29). Then, as #371's `--sample 30 --base <rev>`, 30 of the 1,537 re-read rows, those not in `<rev>`'s `ell.tsv`, each with its cell's tense line and the skip reason it replaces. (`--corpus M` rather than the draft's `--source corpus`, since `--source` names the built file whose forms the sample highlights; as built, 2026-11-28.)
  - **The second sample** (kyukhin, 2026-11-28 and 2026-11-29; approved by kyukhin on 2026-11-30): `--sample 30 --base 9473f5e --corpus 20 --no-skipped --by-risk --round-base <rev>` on the re-checked data, seeded by its files' sha256 as before. `<rev>` is the PR's commit before the review round. Each row is shown as in the first sample. Three new switches:
    - `--by-risk` draws the groups of "How the data was made", 5. Corpus rows are grouped by collection, work and word count. Re-read rows are grouped against `<rev>`: rows whose texts did not change are left ok; rows whose texts changed, other than the reviewer's (`model`), are rewritten;
    - `--round-base <rev>` also gives the header its verdict counts against `<rev>`: the corpus rows gone back and fixed, and the re-read rows rewritten and skipped, each as a share and beside the first sample's prediction. The sample's point fixes are counted too;
    - `--no-skipped` leaves out the list of the skipped cells' corpus rows. The first sample read all of them, and the round only dropped two of them and fixed three rows' translations.

    As built (2026-11-30): `--base` names master's commit the PR is rebased on (`9473f5e`), not `1c3fd58`: #390's 57 rows joined master after `1c3fd58`, and `--base 1c3fd58` would draw them as rows #385 adds; master's skip file is `1c3fd58`'s. A transcript is a row whose document's `work` is one of the two conversation corpora; old literature is a document whose `work` names Πηνελόπη Δέλτα as its author, under any licence, and the header names the works (as drawn on 2026-11-30 it took the public-domain documents instead, so it missed her «Στα μυστικά του βάλτου», CC BY-SA 4.0, where the first sample's A29, A33 and A43 came from; fixed after QA, and that book's rows go into #395's sample, below); five words or fewer counts words as the 15-word gate does. Each file's groups are drawn by one generator seeded by the file's sha256, in the order above, and `--by-risk` takes exactly `--corpus 20` and `--sample 30`. The header splits the re-read rows' changes into the Greek rewritten, the translations alone and skipped; the corpus rows the first sample sent back are counted among the re-check's, since the data cannot tell them apart. Drawn on 2026-11-30 with `--round-base 4009d43`, PR #387's head before the round (its rebase onto master holds the same data): corpus rows back 30.8%, re-read rows rewritten or skipped 30.5% (329 with new Greek, 55 with new translations, 85 skipped).
- `--pairs` is unchanged. It lists the re-read rows' new pairs, if any. A later round can feed it the corpus rows' waiting pairs (kyukhin, 2026-11-28: not in #385).

**Pipeline and order**:
1. The licence check of the 63 works and of the 7 free-ebooks.gr books (kyukhin, 2026-11-28).
2. The two data files, from the run's rows of cleared documents, ids in cell-key order; the README.
3. Recount against master. Add the 1,537 re-read rows to `ell.tsv` (`--add`). Remove the 1,537 skip lines of the re-read rows; the 45 cells a corpus row fills keep theirs as the fallback.
4. Rebuild and run the gates. Check the re-read rows' new pairs, if any (`--pairs`, #371's Pipeline 7), until none is left unchecked.
5. The report and the sample. Then the `ell` cut, whose release waits for kyukhin's ok on the sample (0237).
6. The review round (kyukhin, 2026-11-28; "How the data was made", 4): the point fixes, the two re-checks, the fresh check of new Greek, the rebuild and its gates, the report.
7. The second sample, from the re-checked data. The merge and the `ell` release wait for kyukhin's ok on it.

**App** (pure where it can be, as #365's bylines; no new Swift file, no Xcode step, no format change; `INFOPLIST_KEY_CFBundleDisplayName` stays `LibreDict`):
- `Models.swift`:
  - `ExampleSource.corpus` (`corpusBase` 3,000,000,000; generated stays below it);
  - `CorpusCredit` (`work`, `collection`, `licence`, `adapted`), parsed from `author`, nil when the field does not parse;
  - `ExampleText.sourceOfTranslation` gives `.generated` for a corpus sentence;
  - `byline` and `accessibilityLabel` compose the corpus rows, the licence name from `Credits.licenses`, and public domain from its key;
  - `CreditLine.licenses`; the new `CreditLicense`s; the `corpus` line in `Credits.dataSources`.
- `Localizable.xcstrings`: six keys (Strings).
- 0132's answer panel shows what `ExampleSentenceView` is given, and neither that view nor the panel changes (the provenance's place, above). So the drill code does not change.

**Code map** (#385):

| Path | Change |
|---|---|
| `Scripts/build_examples.py` | Corpus rows: reading, the corpus gate (Checks 1 to 9), `NC_ALLOWED`, `source_of` with four sources, the choice's verdict rule for another cell, the `author` field, the `data_source` row, the report's corpus parts; `--self-check` cases |
| `Scripts/drill_examples.py` | `--add-corpus`; `--sample --corpus M`; the re-read rows in `--sample --base`; `--no-skipped`, `--by-risk` and `--round-base` for the second sample (the review round) |
| `Scripts/data/drill-examples/ell-corpus.tsv`, `ell-corpus-documents.tsv`, `README.md` | New; after the review round, without its `back` rows (and the documents only they cited), with its `fix` rows' translations |
| `Scripts/data/drill-examples/ell.tsv`, `ell-skipped.tsv`, `ell-readings.tsv` | The 1,537 re-read rows; their 1,537 skip lines go (the 45 corpus cells keep theirs); verdicts of the re-read rows' new pairs, if any. After the review round: the re-read rows' fixes in place, their `skip` rows gone with their skip lines back, and the verdicts of any new pairs |
| `Scripts/fixtures/tatoeba-sample/drill-examples/` | The corpus cases of the self-check |
| `Scripts/packs.json` | `corpus-ell-drill` under `ell` |
| `Scripts/reports/examples-qa.md`, `drill-examples-sample.md` | The report; the sample, redrawn as the second sample |
| `Packs/ell-*.sqlite.xz`, the bundle's `catalog_pack` row | Rebuilt `ell`, a new version and its pin; cut again after the review round |
| `DictApp/DictApp/Models/Models.swift` | `ExampleSource.corpus`, `CorpusCredit`, the corpus bylines, `CreditLine.licenses`, the licences and the Credits line |
| `DictApp/DictApp/Resources/Localizable.xcstrings` | Six keys |
| `DictApp/DictAppTests/DictAppTests.swift` | `DrillExampleDataTests`, `ExampleTextTests` and `CreditsTests` cases (Test plan) |
| `DictApp/DictAppUITests/TestCases/ConjugationDrillFlowTests.swift`, `ExampleSentencesTests.swift`, `TestHelpers/AccessibilityIdentifiers.swift` | The corpus byline in the panel; the Credits line (`credits_corpus`) |
| `CHANGELOG.md` | One line under Unreleased for #385 |
| `docs/specs/0134-example-sentences.md`, `0132-conjugation-drill.md`, `0237-downloads.md`, `0000-overview.md` | The counts as built; 0132's byline line gains the corpus source; the `ell` pack's sizes; Credits in the overview |

**Size of the work**: M, about 3 stream-days, and 0.75 more for the review round (the form the example shows went to #389):
- the licence check, 0.5;
- the data files, the re-read rows and their pairs, gates, tools and report, 1;
- the app bylines, Credits, strings and their tests, 1;
- the sample (kyukhin reads 125 rows), the pack and QA, 0.5;
- the review round: the point fixes, the two re-checks (19 batches, then the extra batch of 5 and the 121 task lines again), the fresh check, their merge, the gates, the report and the cut, 0.75;
- the second sample (kyukhin reads 50 rows), with no extra stream time.

One data stream and one UI stream run in parallel; the UI part starts on a fixture pack. The UI PR merges first: until the pack exists it reads nothing new. The data PR carries the catalog pin. On master for 2.1.0.

**Out of scope**: corpus sentences as word examples (Definition screen, learning); the waiting pairs' round; the ticket's other sources (Common Voice, MASSIVE, Pame!, each with its own licence check); Spanish and Arabic translations; the skip lines that cite a sense outside the gloss, read again in #388 (A passive in its own everyday sense); the table orders that list an everyday form second (άκουγε before άκου), #388's first fixes (Variant forms). For a later round: the match keeps accents exactly (Match rule 1), so «Διάβασέ το» can never serve an imperative cell; if that changes, 0132's `shownForm` must follow the same rule. Also for a later round (kyukhin, 2026-11-30): cutting a speech tag such as «είπε η μητέρα» could win back some of the 810 corpus backs, each cut an edit that needs its own check.

### Passive skips read again (#388, approved by kyukhin on 2026-12-09, with the reviewer's edits)

2.1.0, on master. The rule is kyukhin's of 2026-11-28, approved on 2026-11-30 ("A passive in its own everyday sense", above). The pipeline is #385's re-read and #395's pass, with their gates. The table order of the issue is 0136's "The everyday form first (#388)". Its drill rows are here ("The table-order cells", below). Measured on 2026-12-08 on master `51f11e9` and the Greek pack `ell-e1bbbc5e07b3`.

**What the issue's search finds.**
- `ell-skipped.tsv` has 5,042 lines. The issue's search ("sense", "gloss" or "meaning" in the reason, any case) finds 495 of them. On 2026-11-28 it found 493.
- 383 of the 495 are passive cells: 361 of a verb with both voices, 22 of a verb with passive forms only. 111 are active cells. 1 is stale.
- The search misses lines. A reason can name another sense with other words: "means", "slang", "idiom", "figurative", "outside the list's". A wider search with 17 such words finds 830 lines, 660 of them passive.
- The rule is for passives only (kyukhin, 2026-11-28: it widens the sense rule of #365 and #371 "for passives only"). So the 111 active lines stay as they are (Open question 38).

**The candidates.** Every skip line of a passive cell that the drill asks: 3,595 lines. Three groups stay out:
1. 22 lines of cells that show a corpus sentence. Each such line is the fallback of its corpus row (kyukhin, 2026-11-28), and the cell already shows a person's sentence.
2. 87 lines of cells whose re-read row (#385) left `ell.tsv` in the review round or in #395. That row failed a check of its quality. kyukhin's rules for those rounds give such a cell its skip and no new Greek (Open question 32, and #395's two outcomes).
3. The 4 lines of αναζητάω's passive cells that the table order changes. "The table-order cells" reads them.

That leaves 3,482 candidate lines of 368 verbs. The issue's search finds 377 of them, and the wider search finds 651.

**The selection.** A pass in the round's working files, outside the repository, with no code change:
1. A classifier reads every candidate line with its cell and the list gloss. It returns `sense` or `other` for each line.
   - `sense`: the reason names a sense of the passive outside the gloss, or says that the passive has no use in the gloss's sense. The classifier names that sense, or writes "gloss only".
   - `other`: the reason rests on something else. Examples: no personal use at all, the active with the same meaning, a homograph, the register, the content rule.
2. The selection takes a line when the classifier returns `sense`, or when the wider search finds it.
3. The check of the selection:
   - False positives: the writer returns `not-sense` for a selected line that does not rest on the gloss. That line does not change. History counts them.
   - False negatives: a reviewer reads 50 unselected candidate lines, drawn with a fixed seed (Claude's read in a separate session). When a line cites a sense, its wording goes into the classifier's brief. The classifier then reads all unselected lines again. Zero findings in the 50 lines bound the miss rate only to about 6%. So the check does not prove that the selection finds every line. As built, the 50 lines held 3 misses, and a precision pass read the second read's lines (History, 2026-12-10).
   - The round's working files list each line that only the classifier or only the search selects.

**The estimate.** These figures come from Claude's read of samples in this spec's session. They are not a measure.
- Of 30 lines that the issue's search finds, 2 are false positives: the reason says that Greeks use the active with the same meaning.
- All 30 lines that only the wider search finds cite a sense.
- Of 40 lines that neither search finds, 3 cite a sense, about 7%. That gives about 200 of the 2,831 such lines.
- So the selection holds about 650 to 900 lines.
- In the 30 lines of the issue's search, about 12 name a sense in real everyday use. The others are slang, content or no use. So about 250 to 350 cells can get a row before the checks, and about 200 to 350 after them.

**The re-read** (#385's re-read, batches s1 to s6, with the passive rule):
- Batches of about 300 selected cells, whole verbs in each batch, so the new rows of one verb use one sense. About 3 batches. As built, 11 batches of 76 to 100 cells (History, 2026-12-10).
- Each batch also gives the writer the verb's passive rows that ship.
- The old rule "one verb, one sense" (`GENERATE.md`) changes. After #388 a verb can have two passive senses. A thing is the subject in the list's sense (old rows), and a person in its own sense (new rows).
- In each batch a writer, then a checker. Each works in a fresh model context. A checker never wrote the rows that it reads.
- Model: Claude Opus (`claude-opus-5-5`), as in #385 and #395. `model` and `checked_by` record the model id and the date.
- The briefs of #385's re-read (`GENERATE.md`, `CHECK.md`, `SKIPS.md`) and of #395 (`CHECK-CF.md`) live in the rounds' working files, outside the repository. The briefs below add to them.

The writer's brief:
1. Read `GENERATE.md`, `CHECK.md` and `SKIPS.md` of #385's re-read, and `CHECK-CF.md` of #395. They apply, except where this brief differs.
2. Read the fields of each input cell. They are the cell, its first form, the tense line, the list gloss, the old reason and the classifier's sense. Read also the verb's passive rows that ship.
3. Write a row when the passive has a real everyday use in this person and tense.
4. The sense of the row can be outside the gloss.
5. If a row of the verb already shows the passive in a sense outside the gloss, use that sense. If not, use the everyday sense that Greek speakers use most.
6. Keep the skip when the only use is slang. Slang is a word of youth or group speech. Slang is also a vulgar, sexual or drug sense, or the sense of a bodily function (Open question 40).
7. Keep the skip when a Greek adult hears the slang or sexual sense of the form first, even if another sense exists.
8. A colloquial sense that adults use in everyday talk is not slang. Write a row for it.
9. Keep the skip when the use is offensive, sexual or violent (the content rule, rule 7).
10. Keep the skip when the passive has no real use in this person and tense.
11. Do not use the frame that the old reason rules out. This does not apply when the old reason rests on the gloss only.
12. Do not write a frame only to fill the cell. Keep the skip for a first- or second-person passive where Greek uses the active or an indefinite "they".
13. Give a continuous form a reason to be continuous: a habit, a process over time or a repeated act.
14. Write the English and the Russian in the sense that the Greek has.
15. For a kept skip, write a reason that names what Greek says instead. Keep the old reason when it does that.
16. Return `not-sense` for a line whose reason does not rest on the gloss. Change nothing for that line.
17. Run the form gate on each row before you return the batch.

The writer returns `out-<b>.tsv` and `notes-<b>.tsv`:
- `out-<b>.tsv` has one row for each cell that gets a sentence: `cell`, `text`, `eng`, `rus` and `sense`.
- `notes-<b>.tsv` has `cell`, then `skip: <reason>` or `not-sense`.
- Each input cell is in exactly one of the two files.

The checker's brief:
1. Read the writer's brief and `CHECK.md`.
2. Read every row and every kept skip of the batch.
3. Give each row one verdict: `ok`, `fix` with the fixed fields, or `reject` with a reason.
4. Reject a row with slang, with a wrong form, or with a sense that its translation does not show.
5. Keep the skip when a Greek adult hears the slang or sexual sense of the form first, even if another sense exists. Reject such a row.
6. Reject a row with one of #395's two failures. They are a frame built to fill the cell, and a sentence that Greeks do not say.
7. Reject a continuous row that reads as one finished act.
8. Give each kept skip one verdict: `ok`, or `write` when a natural sentence exists.
9. For a row in a twin cell (#390), also give the aspect verdict: `ok` with the reason `aspect`, or `no`.

The checker returns `check-<b>.tsv`: `cell`, `verdict`, the fixed fields and `reason`.

**One fix round.** A fresh writer writes a row for each `write` cell. A fresh checker then reads each `fix` row and each new row. A row that fails this check goes, and its cell keeps its skip line. The round writes no further row for that cell (kyukhin, 2026-11-29, Open question 32: no third rewrite).

**The second checker pass** (the issue's third task, as #395's pass). A model in a fresh context, which wrote none of the rows, reads every row that the checks passed. It writes no Greek. It returns `keep`, or `skip`, which brings back the cell's skip line with the pass's reason.

Its brief:
1. Read #395's brief, `CHECK-CF.md`. It applies, except where this brief differs.
2. Read every row with its old skip reason and the list gloss.
3. Skip a row that exists only to fill the cell. Above all, skip a row that uses the frame that its old reason ruled out.
4. Skip a row that Greeks do not say. Example 1: a verb in another verb's place. Example 2: a first- or second-person passive where Greek uses the active or an indefinite "they".
5. Skip a row whose sense is slang or offensive.
6. Keep the skip when a Greek adult hears the slang or sexual sense of the form first, even if another sense exists. Return `skip` for such a row.
7. Skip a row whose translation does not show the sense of the Greek.
8. Skip a continuous row that shows one act and no habit or duration.
9. Do not skip a row for a clumsy translation alone. Write a note in `reason` and keep the row.
10. For each `skip`, write one sentence that says what Greek says instead.

It returns `n`, `id`, `cell`, `verdict` and `reason`, as #395's `check-<b>.tsv`. The expected share of `skip` is 10% to 30%, as for #395. The round looks again at a count far outside that range before the sample. 2,469 of the 3,602 passive skip lines are in the continuous future and the continuous subjunctive, the hardest cells. If the share of `skip` is above 30%, the round draws no sample. It reports to kyukhin instead.

**What changes in the data.**
- `ell.tsv`: each row that passes every check gets an id after the highest (`--add`). Its `source` is `generated`, its `page` is empty, its `model` is the writer's id and date, its `check` is `ok`, its `checked_by` is the last checker's id and date, and `--add` gives its `texts_sha256`.
- `ell-skipped.tsv`: the line of each cell with a new row goes. Each selected line that stays gets the writer's reason, or keeps its old one. As built, a line whose row failed a check gets the checker's reason (History, 2026-12-11). It gets the `checked_by` of the checker that read it, with the date. A `not-sense` line does not change.
- `ell-readings.tsv`: the verdicts of the new pairs (`--pairs`) and the aspect lines of twin cells.
- The build, its gates and the tools do not change.

**The gates** (the build fails, as for #385 and #395):
1. The form gate (Checks, 1). Each row holds its cell by the match rule, with at most 15 words, in NFC, with both translations, `check` ok and its `texts_sha256`.
2. The pair gate. A new row that holds another cell makes a new pair, which needs an `ok` verdict. `--pairs` lists these pairs, and a pair check reads them until none is left.
3. The aspect gate (#390). A twin cell that shows a new row needs an `ok` aspect line.
4. The coverage gate on B1/B1: open 0. No skipped cell has a row, except its own corpus row.
5. `DRILL_BUDGET`, 11 MB.

**The sample** for kyukhin, as #395's:
- 20 of the new rows. `drill_examples.py --sample 20 --base <rev> --source <full file>` draws them, with no code change. `<rev>` is the master commit before #388's rows. The seed is the sha256 of `ell.tsv`, so nobody picks the sample. Each row shows its cell's tense line and the skip line that it replaces. Each row also shows the list gloss and the writer's `sense`. `ell.tsv` holds neither, so a script outside the repository adds them from the round's working files.
- Beside them, 10 kept skips of the selection. A script outside the repository draws them with `random.Random(seed)`, as #395's script did. The file's header states the seed.
- A list with one line per verb of the new rows: the lemma, the gloss, the chosen sense and the number of new rows. The reviewer reads it in full.
- The bar: at least 18 of the 20 rows fine, and none wrong. "Fine" means that the reader leaves the row as it is. "Wrong" means a wrong form, a wrong meaning, slang, or a sense that the translation hides. The bar is #395's, because the rows come from the same pipeline.
- The unit of error is the verb, not the row. A slang or wrong sense, in the sample or in the verb list, sends all new rows of that verb back to skips.
- The 10 kept skips do not count against the bar. A wrong skip leaves its cell as it is today. History notes each skip that the reader would fill.
- Below the bar, a sweep checks the pattern across every new row (#371, "Sweeps"). Then a new sample is drawn.
- kyukhin reads the sample, or accepts a reviewer's read, as for #395. His ok goes into History. The merge and the `ell` release follow it.

**The table-order cells** (0136, "The everyday form first (#388)"). 76 drill cells get a new first form:
- 12 cells already show the new form, so the drill asks it today (#389). Only the table changes.
- 41 cells show no sentence. 37 of them are B2 cells of κλέβω and απογοητεύω, which ask the new form at "Tenses up to" B2. 4 are αναζητάω's continuous future and continuous subjunctive passive αυτός and αυτοί.
- 23 cells show the old first form, and the drill asks that form (#389). 2 are κλέβω's aorist passive αυτός and αυτοί, from Tatoeba, with κλέφτηκε for "was stolen" of a thing. 21 show generated rows of the B1/B1 scope: ελπίζω 5, παρακαλώ 7 and ερευνάω 9.
- κλέβω's αυτός takes another Tatoeba sentence (as built), «Τ' αμάξι μας κλάπηκε.» (12057991), which shows the new first form. Choice 2 puts it first, and the Tatoeba check passed the pair (`claude-opus-5-5` 2026-12-09, in a fresh context). αυτοί keeps its sentence: no Tatoeba sentence shows κλάπηκαν.

**The 21 rows** (Open question 37). Each sentence changes one word, the verb's form, so it shows the cell's new first form. Its translations stay. The texts are the reviewer's, word for word (Claude's read in a separate session, accepted by kyukhin on 2026-12-09):

| id | Cell | New text |
|---|---|---|
| 2000003027 | `ελπίζω\|aorist.active\|1sg` | Για μια στιγμή ήλπισα ότι θα έρθεις. |
| 2000003028 | `ελπίζω\|aorist.active\|2sg` | Για μια στιγμή κι εσύ ήλπισες ότι θα κερδίσουμε, έτσι; |
| 2000003029 | `ελπίζω\|aorist.active\|3sg` | Για μια στιγμή η Σοφία ήλπισε ότι ήταν ο Νίκος. |
| 2000014198 | `ελπίζω\|imperfect.active\|2sg` | Ήλπιζες ακόμα ότι θα σε πάρει τηλέφωνο; |
| 2000014201 | `ελπίζω\|imperfect.active\|3pl` | Οι γονείς του ήλπιζαν ότι θα γυρίσει στο χωριό. |
| 2000000166 | `παρακαλώ\|present.active\|3pl` | Οι σερβιτόροι παρακαλούν τους πελάτες να περιμένουν λίγο. |
| 2000017104 | `παρακαλώ\|subjunctiveContinuous.active\|3pl` | Τα παιδιά συνεχίζουν να με παρακαλούν για παγωτό. |
| 2000022691 | `παρακαλώ\|futureContinuous.active\|1pl` | Από τώρα θα παρακαλούμε τους επισκέπτες να μη φωτογραφίζουν. |
| 2000022693 | `παρακαλώ\|futureContinuous.active\|3pl` | Τα παιδιά θα σε παρακαλούν όλη μέρα για θάλασσα. |
| 2000022696 | `παρακαλώ\|subjunctiveContinuous.active\|1pl` | Κουραστήκαμε να παρακαλούμε τον γείτονα να κλείνει τη μουσική. |
| 2000017098 | `παρακαλώ\|futureContinuous.active\|1sg` | Δεν θα σε παρακαλώ κάθε φορά να πλύνεις τα πιάτα! |
| 2000017100 | `παρακαλώ\|subjunctiveContinuous.active\|1sg` | Δεν μου αρέσει να παρακαλώ κανέναν για βοήθεια. |
| 2000020557 | `ερευνάω\|futureContinuous.active\|3sg` | Η Άννα θα ερευνά τα παραδοσιακά τραγούδια της Κρήτης. |
| 2000020560 | `ερευνάω\|futureContinuous.active\|3pl` | Οι επιστήμονες θα ερευνούν τα ψάρια του Αιγαίου. |
| 2000020563 | `ερευνάω\|subjunctiveContinuous.active\|3sg` | Η εταιρεία συνεχίζει να ερευνά νέα υλικά. |
| 2000020565 | `ερευνάω\|subjunctiveContinuous.active\|3pl` | Οι γιατροί δεν σταματούν να ερευνούν νέες θεραπείες. |
| 2000020555 | `ερευνάω\|futureContinuous.active\|1sg` | Τα επόμενα χρόνια θα ερευνώ τα πουλιά του νησιού. |
| 2000020561 | `ερευνάω\|subjunctiveContinuous.active\|1sg` | Έχω αρχίσει να ερευνώ την ιστορία της οικογένειάς μου. |
| 2000006569 | `ερευνάω\|present.active\|1pl` | Στο εργαστήριο ερευνούμε νέα φάρμακα. |
| 2000020558 | `ερευνάω\|futureContinuous.active\|1pl` | Στο πρόγραμμα θα ερευνούμε πώς μαθαίνουν τα παιδιά γλώσσες. |
| 2000021750 | `ερευνάω\|subjunctiveContinuous.active\|1pl` | Στο εργαστήριο συνεχίζουμε να ερευνούμε τα φυτά του νησιού. |

- Each row keeps its id, `cell`, `source`, `eng` and `rus`. It also keeps `model`, because its writer wrote the sentence.
- Its `text` becomes the text above, and its `checked_by` becomes "Claude's read in a separate session, accepted by kyukhin 2026-12-09". Its `texts_sha256` is the hash of the new text and the old translations.
- No writer or checker reads these rows. The form gate checks that each row holds its cell.
- The rows keep their cells, so the choice gives each cell its row again. PR A adds no row to `ell.tsv`.

**The four αναζητάω skips** stay skips, and no writer or checker reads them. Their reason is the reviewer's: `the passive lives in the present formula of notices (αναζητείται υπάλληλος); θα αναζητείται is not everyday speech, Greeks say θα ψάχνουν`. Each line puts in its own particle, θα or να, in both places, and its own form, αναζητείται or αναζητούνται. Their `checked_by` is "Claude's read in a separate session, accepted by kyukhin 2026-12-09".

Choice 2 can also give a cell another sentence that the build found. The pair gate lists each new pair, and the Tatoeba check reads it. As built, the pair gate listed one pair, κλέβω's aorist passive αυτός with 12057991, above.

**Two glosses** (0130, "Two more verb glosses (#388)"). PR A's pack cut changes two glosses of Greek A1:
- παρακαλώ: `to please` becomes `to ask, to beg; please`. The drill shows `to please`, while all sentences of παρακαλώ mean "ask" (A1, rank 150).
- σχεδιάζω: `to plan` becomes `to plan; to draw, to design`.

**Size of the data.** #385 measured a re-read row at about 410 bytes installed. #371 measured a generated row at 68 bytes to download.
- About 200 to 350 new rows add about 0.1 to 0.15 MB installed and about 0.02 MB to download.
- The drill rows go from 9.33 MB to about 9.45 MB, within the 11 MB budget.
- `ell.tsv` grows by about 0.1 MB.
- As built (2026-12-11): 237 rows add 90,112 bytes installed, and the download changes by −4 bytes (0237). The drill rows take 9.43 MB.

**The pack** (0237, "Release"):
- Each PR cuts `ell` once. Only `ell` and its catalog row change. The format stays 4.
- The release is `packs-20261222`, a placeholder that kyukhin can change before he publishes it.
- PR #402 (open) cuts `ell` with the placeholder `packs-20261225`. The second PR to merge cuts `ell` again on top of the other (0129: one rebuilt file per data PR).
- Today `ell-e1bbbc5e07b3` takes 69,967,872 bytes installed and 13,674,036 to download. #388 adds about 0.1 MB installed and 0.02 MB to download.
- The PR adds the line with the sizes as built to 0237's History.

**Two PRs, in parallel.**
- PR A, the table order: the 44 `first` rows of 0136, and the 21 rows and 4 skip lines of "The table-order cells". It also changes two glosses (0130). Then the rebuild, the tests and the `ell` cut.
- PR B, the re-read: the selection, the batches, the fix round, the second pass, the rebuild, the sample and the `ell` cut.
- Both start on 2026-12-09. PR A adds no row, so `--add` gives B's rows the same ids either way. B's data step still waits for A's merge, so that B's rebuild has A's order and texts.

Steps of PR A:
1. Add the 44 `first` rows to `forms-fixes.tsv`. Rebuild.
2. Change the 21 rows and the 4 skip lines as "The table-order cells" gives them. Change the two glosses in `ky-ell-a1.csv` and its pin (0130).
3. Run `--pairs` and the pair check until no pair is left. Rebuild, run the gates, write the reports, run the tests. Cut `ell`.

Steps of PR B:
1. Run the classifier on the 3,482 candidate lines. Get the reviewer's read of 50 unselected lines.
2. Run the writer and the checker on each batch. Run the fix round.
3. Run the second checker pass. If it skips more than 30% of the rows, stop and report.
4. After A merges, add the rows (`--add`) and change the skip lines. Rebuild, run `--pairs` until no pair is left, run the gates, write the reports.
5. Draw the sample and the verb list. After kyukhin's ok, cut `ell` for its release.

**Code map** (#388):

| Path | Change | PR |
|---|---|---|
| `Scripts/data/forms-fixes.tsv`, `Scripts/reports/forms-qa.md` | 44 `first` rows (0136) | A |
| `Scripts/data/wordlists/ky-ell-a1.csv`, `Scripts/inputs.json`, `Scripts/reports/wordlists-qa.md` | The glosses of παρακαλώ and σχεδιάζω, and the file's pin (0130) | A |
| `Scripts/data/drill-examples/ell.tsv`, `ell-skipped.tsv`, `ell-readings.tsv` | A: the 21 rows changed in place, the 4 skip lines and the verdict of one new pair. B: the new rows, the skip lines and the verdicts of new pairs | A, B |
| `Scripts/reports/examples-qa.md`, `drill-examples-sample.md` | Rebuilt. The sample in B | A, B |
| `Packs/ell-*.sqlite.xz`, the bundle's `catalog_pack` row | Rebuilt `ell`, a new version and its pin | A, B |
| `DictApp/DictAppTests/DictAppTests.swift` | `WordFormsLookupTests.testEverydayFormFirst`, `DrillExampleDataTests.testTableOrderCellsShowTheFirstForm`, `WordListDataTests.testTwoMoreVerbGlosses` | A |
| `DictApp/DictAppUITests/TestCases/InflectionTableTests.swift` | `testEverydayFormFirst` | A |
| `CHANGELOG.md` | One line under Unreleased for each PR, starting with #388 | A, B |
| `docs/specs/0134-example-sentences.md`, `0136-word-forms.md`, `0130-word-lists.md`, `0237-downloads.md` | The counts as built, History, the `ell` pack's sizes | A, B |

No build or tool code changes. No app code, string, identifier, dependency or Xcode step. The UI test file is in the synchronized folder. `INFOPLIST_KEY_CFBundleDisplayName` stays `LibreDict`.

**Size of the work.**
- PR A: S, about 0.75 stream-day. The rows and the rebuild take 0.25. The 21 rows, the 4 skip lines and the two glosses take 0.25. The tests and QA take 0.25.
- PR B: M, about 2.5 stream-days. The selection takes 0.25. The writers and checkers with the fix round take 1.0. The second pass takes 0.25. The data step and the rebuild take 0.5. The sample and the tests take 0.25, and QA takes 0.25.
- The read of the sample's 30 lines and of the verb list comes on top.

**Out of scope** (#388): the 111 active lines that cite a sense (Open question 38). The return of corpus row 3000002254, in 2.2.0 (Open question 39). The B2 tenses, which come in 2.2. Spanish and Arabic translations.

### Identifiers

| Element | Identifier |
|---|---|
| Section, its title | `examples_section`, `examples_title` |
| Example `n` (1…5, display order): container, sentence, translation, byline | `example_<n>`, `example_sentence_<n>`, `example_translation_<n>`, `example_byline_<n>` |
| More / Fewer | `examples_more_button` |
| Learning: the sheet, its word, its Continue | `example_sheet`, `example_sheet_word`, `example_sheet_continue`; its examples use `example_<n>` and the ids above (n 1…3) |
| Learning: the feedback bar's Example button | `exercise_example_button` |
| Credits line | `credits_tatoeba` |
| The drill's answer panel (#364): the example | `drill_example` (0132) |
| Credits line of the generated drill examples (#365) | `credits_drill_examples` |
| Credits line of the corpus sentences (#385) | `credits_corpus` |

Numbered identifiers avoid the `firstMatch`-in-another-cell gotcha (#143).

### Strings

Seven keys. The implementing agent checks these texts and enters them in the catalog; composed Arabic strings start with U+200F, and usernames inside them are wrapped in FSI…PDI (#119):

| Key | en | ru | es | ar | el |
|---|---|---|---|---|---|
| `examples.title` | Examples | Примеры | Ejemplos | أمثلة | Παραδείγματα |
| `examples.more` | More examples | Ещё примеры | Más ejemplos | مزيد من الأمثلة | Περισσότερα παραδείγματα |
| `examples.fewer` | Fewer examples | Меньше примеров | Menos ejemplos | أمثلة أقل | Λιγότερα παραδείγματα |
| `examples.byline` | %@ · Tatoeba | %@ · Tatoeba | %@ · Tatoeba | %@ · Tatoeba | %@ · Tatoeba |
| `examples.a11y.byline` | From Tatoeba: %@ | Из Tatoeba: %@ | De Tatoeba: %@ | من Tatoeba: %@ | Από το Tatoeba: %@ |
| `examples.button` | Example | Пример | Ejemplo | مثال | Παράδειγμα |
| `credits.dataSources.tatoeba` | Example sentences: Tatoeba (tatoeba.org), CC BY 2.0 FR. Each example names its authors. | Примеры предложений: Tatoeba (tatoeba.org), CC BY 2.0 FR. У каждого примера указаны его авторы. | Frases de ejemplo: Tatoeba (tatoeba.org), CC BY 2.0 FR. Cada ejemplo indica sus autores. | جمل الأمثلة: Tatoeba (tatoeba.org)، CC BY 2.0 FR. يذكر كل مثال أسماء مؤلفيه. | Παραδείγματα προτάσεων: Tatoeba (tatoeba.org), CC BY 2.0 FR. Κάθε παράδειγμα αναφέρει τους συγγραφείς του. |

- In `examples.byline` the authors are joined with ", "; in `examples.a11y.byline` with the locale's "and" (`ListFormatter`).
- The sheet's Continue and result line reuse E4's keys (#159). Sentences, translations and usernames are never translated.
- `testEveryCatalogKeyIsTranslatedInEveryShippedLanguage` covers the keys. 0237's Languages row and remove alert keep their text; the packs' sizes grow by themselves through the catalog.

#365 adds seven keys and changes one (the implementing agent checks the texts, Arabic values start with U+200F):

| Key | en | ru | es | ar | el |
|---|---|---|---|---|---|
| `examples.byline.wiktionary` | Wiktionary | Викисловарь | Wikcionario | ويكاموس | Βικιλεξικό |
| `examples.byline.wiktionaryGenerated` | Wiktionary · translation: LibreDict, generated | Викисловарь · перевод: LibreDict, сгенерирован | Wikcionario · traducción: LibreDict, generada | ويكاموس · الترجمة: LibreDict، مولَّدة | Βικιλεξικό · μετάφραση: LibreDict, παραγόμενη |
| `examples.byline.generated` | LibreDict, generated | LibreDict, сгенерировано | LibreDict, generado | LibreDict، مولَّد | LibreDict, παραγόμενο |
| `examples.a11y.byline.wiktionary` | From Wiktionary | Из Викисловаря | De Wikcionario | من ويكاموس | Από το Βικιλεξικό |
| `examples.a11y.byline.wiktionaryGenerated` | From Wiktionary; translation generated by LibreDict | Из Викисловаря; перевод сгенерирован LibreDict | De Wikcionario; traducción generada por LibreDict | من ويكاموس؛ الترجمة مولَّدة بواسطة LibreDict | Από το Βικιλεξικό· μετάφραση από το LibreDict, παραγόμενη |
| `examples.a11y.byline.generated` | Generated by LibreDict | Сгенерировано LibreDict | Generado por LibreDict | مولَّد بواسطة LibreDict | Παράχθηκε από το LibreDict |
| `credits.dataSources.drillExamples` | Generated conjugation examples: written with an AI model for LibreDict and checked (CC BY-SA 4.0). Each is marked “LibreDict, generated”. | Сгенерированные примеры спряжения: написаны с помощью ИИ-модели для LibreDict и проверены (CC BY-SA 4.0). Каждый помечен «LibreDict, сгенерировано». | Ejemplos de conjugación generados: escritos con un modelo de IA para LibreDict y revisados (CC BY-SA 4.0). Cada uno lleva «LibreDict, generado». | أمثلة التصريف المولَّدة: كُتبت بنموذج ذكاء اصطناعي لـ LibreDict ورُوجعت (CC BY-SA 4.0). يحمل كل منها «LibreDict، مولَّد». | Παραγόμενα παραδείγματα κλίσης: γράφτηκαν με μοντέλο ΤΝ για το LibreDict και ελέγχθηκαν (CC BY-SA 4.0). Το καθένα σημειώνεται «LibreDict, παραγόμενο». |
| `credits.dataSources.wiktionary` (changed) | Word forms and usage examples: Wiktionary contributors, via kaikki.org (CC BY-SA 4.0) | Словоформы и примеры употребления: … | Formas de las palabras y ejemplos de uso: … | صيغ الكلمات وأمثلة الاستخدام: … | Κλιτοί τύποι και παραδείγματα χρήσης: … |

"LibreDict" and the Wiktionary names are not translated beyond Credits' own wording. #364 adds no key: Tatoeba's byline is as today.

#385 adds six keys (the implementing agent checks the texts; Arabic values start with U+200F). In the bylines, `%1$@` is the work, `%2$@` the collection and `%3$@` the licence's name, each isolated FSI…PDI:

| Key | en | ru | es | ar | el |
|---|---|---|---|---|---|
| `examples.byline.corpus %@ %@ %@` | %1$@ · %2$@ · %3$@ · translation: LibreDict, generated | %1$@ · %2$@ · %3$@ · перевод: LibreDict, сгенерирован | %1$@ · %2$@ · %3$@ · traducción: LibreDict, generada | %1$@ · %2$@ · %3$@ · الترجمة: LibreDict، مولَّدة | %1$@ · %2$@ · %3$@ · μετάφραση: LibreDict, παραγόμενη |
| `examples.byline.corpusAdapted %@ %@ %@` | %1$@ · %2$@ · %3$@ · adapted · translation: LibreDict, generated | … · адаптировано · перевод: LibreDict, сгенерирован | … · adaptado · traducción: LibreDict, generada | … · مُعدَّل · الترجمة: LibreDict، مولَّدة | … · προσαρμοσμένο · μετάφραση: LibreDict, παραγόμενη |
| `examples.a11y.byline.corpus %@ %@ %@` | From %1$@, %2$@, %3$@; translation generated by LibreDict | Источник: %1$@, %2$@, %3$@; перевод сгенерирован LibreDict | De %1$@, %2$@, %3$@; traducción generada por LibreDict | من %1$@، %2$@، %3$@؛ الترجمة مولَّدة بواسطة LibreDict | Από: %1$@, %2$@, %3$@· μετάφραση από το LibreDict, παραγόμενη |
| `examples.a11y.byline.corpusAdapted %@ %@ %@` | From %1$@, %2$@, %3$@, adapted; translation generated by LibreDict | Источник: %1$@, %2$@, %3$@, адаптировано; перевод сгенерирован LibreDict | De %1$@, %2$@, %3$@, adaptado; traducción generada por LibreDict | من %1$@، %2$@، %3$@، مُعدَّل؛ الترجمة مولَّدة بواسطة LibreDict | Από: %1$@, %2$@, %3$@, προσαρμοσμένο· μετάφραση από το LibreDict, παραγόμενη |
| `examples.licence.publicDomain` | public domain | общественное достояние | dominio público | ملكية عامة | κοινό κτήμα |
| `credits.dataSources.corpus` | Conjugation examples from Greek texts, via BabyLM-ell: books from openbook.gr, textbook and conversation corpora from CLARIN:EL, Global Storybooks and Vikidia. Each example names its source and licence; “adapted” means LibreDict changed punctuation, capitals or a speaker tag, never a word. Translations generated by LibreDict. The documents and their links: github.com/kyukhin/dict-app (Scripts/data/drill-examples). | Примеры спряжения из греческих текстов, через BabyLM-ell: книги с openbook.gr, корпуса учебников и разговоров из CLARIN:EL, Global Storybooks и Vikidia. У каждого примера указаны источник и лицензия; «адаптировано» значит, что LibreDict изменил пунктуацию, заглавные буквы или метку говорящего, но не слова. Переводы сгенерированы LibreDict. Документы и ссылки на них: github.com/kyukhin/dict-app (Scripts/data/drill-examples). | Ejemplos de conjugación de textos griegos, a través de BabyLM-ell: libros de openbook.gr, corpus de libros de texto y de conversaciones de CLARIN:EL, Global Storybooks y Vikidia. Cada ejemplo indica su fuente y su licencia; «adaptado» significa que LibreDict cambió la puntuación, las mayúsculas o una etiqueta de hablante, nunca una palabra. Traducciones generadas por LibreDict. Los documentos y sus enlaces: github.com/kyukhin/dict-app (Scripts/data/drill-examples). | أمثلة التصريف من نصوص يونانية، عبر BabyLM-ell: كتب من openbook.gr، ومدوّنات كتب مدرسية ومحادثات من CLARIN:EL، وGlobal Storybooks وVikidia. يذكر كل مثال مصدره وترخيصه؛ و«مُعدَّل» تعني أن LibreDict غيّر علامات الترقيم أو الأحرف الكبيرة أو وسم المتحدث، ولم يغيّر أي كلمة. الترجمات مولَّدة بواسطة LibreDict. الوثائق وروابطها: github.com/kyukhin/dict-app (Scripts/data/drill-examples). | Παραδείγματα κλίσης από ελληνικά κείμενα, μέσω BabyLM-ell: βιβλία από το openbook.gr, σώματα κειμένων σχολικών βιβλίων και συνομιλιών από το CLARIN:EL, Global Storybooks και Vikidia. Κάθε παράδειγμα αναφέρει την πηγή και την άδειά του· «προσαρμοσμένο» σημαίνει ότι το LibreDict άλλαξε τη στίξη, κεφαλαία ή ένδειξη ομιλητή, ποτέ λέξη. Μεταφράσεις από το LibreDict, παραγόμενες. Τα έγγραφα και οι σύνδεσμοί τους: github.com/kyukhin/dict-app (Scripts/data/drill-examples). |

The work, the collection, BabyLM-ell, CLARIN:EL and the licences' names are never translated. If the licence check clears free-ebooks.gr books, the Credits line names free-ebooks.gr too, in all five languages. paidika-paramythia.gr is left out (kyukhin, 2026-11-28).

### Code map

| Path | Change | Ticket |
|---|---|---|
| `Scripts/build_examples.py` | New step in `STEPS`: `SCHEMA` and an empty `build()` (#240); the pipeline, `--refresh` and `--self-check` (#177) | #240, #177 |
| `Scripts/data/tatoeba-20261031/*.tsv.xz` (LFS), `Scripts/fixtures/tatoeba-sample/`, `Scripts/reports/examples-qa.md`; `.gitattributes` | New | #177 |
| `Scripts/packs.json`, `Scripts/build_dictionaries.py` | The row filters; the step in `STEPS`, within format 4 | #240 |
| `Scripts/inputs.json` | The export and subset pins | #177 |
| `DictApp/DictApp/Resources/dictionaries.sqlite`, `empty-pack.sqlite` | The empty tables, in format 4 | #240 |
| `Packs/ell-*.sqlite.xz`, `Packs/eng-lists-*.sqlite.xz` | Rebuilt with the Greek and the English rows; new pack versions, same format | #177 |
| `Models/Models.swift` | `ExampleSentence`, `ExampleTranslation`, `ExampleText`, `DictionarySchemas.examplesSchema(for:)` | #178 |
| `Services/DatabaseService.swift` | `examples(for:limit:)` | #178 |
| `ViewModels/DefinitionViewModel.swift`, `Views/DefinitionView.swift` | `examples`, `ExamplesSection`, `ExampleSentenceView` | #178 |
| `ViewModels/LearnViewModel.swift`, `Views/ExerciseView.swift` | The examples of a run's words, `ExampleSheet`, the bar's Example button | #178 |
| `Views/CreditsView.swift`, `Resources/Localizable.xcstrings` | The Tatoeba line; seven keys | #178 |
| `DictAppTests/DictAppTests.swift` | The unit classes below; `TestDictionary.make` gains `examples:` | #177, #178 |
| `DictAppUITests/TestCases/ExampleSentencesTests.swift`, `PageObjects/DefinitionPage.swift`, `TestHelpers/AccessibilityIdentifiers.swift`, `TestData.swift` | New suite and helpers (synchronized folder, no Xcode step) | #178 |
| `docs/specs/0000-overview.md`, `0129-dictionary-file.md`, `0237-downloads.md`, `0131-learning.md` | Definition screen and Credits; the example tables and their owner; the Greek and English lists packs' sizes and contents; the example sheet in a run | #240, #177, #178 |

Drill examples (#364, #365; approved by kyukhin on 2026-11-22):

| Path | Change | Ticket |
|---|---|---|
| `Scripts/drill_cells.py` | New: the drill's cells, a port of 0132's rules | #364 |
| `Scripts/build_examples.py` | The match rule, the choice, the cell rows, the report section and the gates (#364); the Wiktionary rows, the data files, their gate and the two `data_source` rows (#365); `--self-check` cases for both | #364, #365 |
| `Scripts/fixtures/tatoeba-sample/` | The match cases (Test plan) (#364); `drill-examples/` (the three data files) and `kaikki-examples.jsonl` (entries of the pinned subset) for the data cases, and αγάπησε in `lexicon.tsv` (#365) | #364, #365 |
| `Scripts/drill_examples.py`, `Scripts/data/drill-examples/ell.tsv`, `ell-readings.tsv`, `ell-skipped.tsv`, `Scripts/reports/drill-examples-sample.md` | New | #365 |
| `Scripts/packs.json` | The two `data_source` ids under `ell` | #365 |
| `Packs/ell-*.sqlite.xz`, the bundle's `catalog_pack` row | Rebuilt `ell`, a new version and its pin; no other asset | #364, #365 |
| `Models/Models.swift` | `ExampleSource`, the source bylines and VoiceOver labels; the Credits line | #365 |
| `Resources/Localizable.xcstrings`, `Views/CreditsView.swift` | The keys above | #365 |
| `DictAppTests/DictAppTests.swift` | `DrillExampleDataTests`; `ExampleDataTests.testEveryExampleIsComplete` amended; `ExampleTextTests` for the bylines | #364, #365 |
| The app side of #364 | In 0132's code map | #364 |
| `docs/specs/0000-overview.md`, `0237-downloads.md` | The drill panel; the Greek pack's size | #364, #365 |

Examples in the learned language (#417, approved by kyukhin on 2026-12-06):

| Path | Change | Ticket |
|---|---|---|
| `Models/Models.swift` | `ExampleText.exampleLanguage`, `translation(for:uiLanguage:other:)`; `ExampleLinks` (`translationWords`, `words(in:)`, `tokens`, `pick`); `Models/Learning.swift`: `Gloss.isHeader` and `isExample` no longer private, for `translationWords` | #417 |
| `Services/DatabaseService.swift` | `translationDefinitions(of:from:to:sourceOrder:)`, `examples(for keys:limit:)`, `headwordForms(of:lang:among:)` | #417 |
| `ViewModels/DefinitionViewModel.swift`, `Views/DefinitionView.swift` | `loadExamples(uiLanguage:)`, `examples: [ShownExample]`; `ExamplesSection` takes them; `ExampleSentenceView`'s fonts as static constants, the translation `.subheadline` | #417 |
| `DictAppTests/DictAppTests.swift` | `ExampleLinksTests`, `HeadwordFormsTests`; `ExampleTextTests` and `DefinitionViewModelExampleTests` amended | #417 |
| `DictAppUITests/TestCases/ExampleSentencesTests.swift`, `TestData.swift`, `ArabicLocalizationTests.swift`, `GreekLocalizationTests.swift` | Three tests; wait and pull; two suites amended (Test plan) | #417 |
| `docs/specs/0134-example-sentences.md`; `0132-conjugation-drill.md` (Open question 35) | This part; a History line | #417 |

#417 adds no string, no identifier and no data.

No new Swift file and no Xcode step. No network code, entitlement, Info.plist key or dependency; the display name stays "LibreDict" (`INFOPLIST_KEY_CFBundleDisplayName`).

### Tickets, order and sizes

Sizes are pipeline days: development, QA on the four simulators, review and the daily merge. Streams as of 2026-11-04: two UI, two data.

| Ticket | Scope | Needs | Size | Stream |
|---|---|---|---|---|
| #240 (0237 T1), the E7 part | `build_examples.py` with `SCHEMA` and an empty `build()` in `STEPS`; the three tables in format 4; the `packs.json` filters | — | +0.25 | Data |
| #177 Pipeline | `build_examples.py` (filters, keys, choice, gates, report, `--refresh`, `--self-check`) for Greek (2) and English (1); both subsets and the pins; rebuilt `ell` and `eng-lists` assets; `--verify` | Approval; #240; E3 #153 (the English key set) and #152, or a rebase after them (one rebuilt file per data PR, 0129) | L, 3 | Data, whichever is free |
| #178 Definition and learning | Model, read, Definition section, More, byline, VoiceOver, Arabic, Credits, the strings in five languages, `ExampleSentencesTests` on the matrix with a Greek and an English word (1.75); the learning sheet, the bar's Example button and their tests (1.0); the via translation (0.25) | #177 for the data (unit tests start on made-up rows); E3 #151 (`wordKey(for:)`; if absent, add exactly it, as 0131 allows #157); 0237 T2 #241 (`-installPacks`). The learning part: E4 #157 (`LearningPairs.via`), #159 and #161 | L, 3 | UI |

- 6 stream-days, plus 0.25 inside #240. Against the first draft's 4.25: English +1.25 (kyukhin, 2026-11-04) and the sheet in place of a line in the feedback bar +0.5.
- #177 starts when #240 and E3's #153 have merged and blocks nothing else; #178 follows it, its learning part after E4's #161.
- Nothing is cut if the release runs late; the date moves instead (kyukhin, 2026-11-04). The first draft's minimal version is no longer a plan.

Drill examples (#364, #365; approved by kyukhin on 2026-11-22). Both land on master and are cherry-picked into release/2.0 (backport-2.0). Each rebuilds `ell` once, and its `packs-YYYYMMDD` release follows kyukhin's yes.

| Ticket | Scope | Needs | Size | Stream |
|---|---|---|---|---|
| #364 Drill examples from Tatoeba | Data (1.5): `drill_cells.py`, the match rule, the choice, the cell rows, the report, the gates, `--self-check`, the rebuilt `ell`. App (1.0): the panel, the read, `-drillPlan` and the tests in 0132 | Approval of this spec and 0132's part | M, 2.5 | One data and one UI stream in parallel; the UI part starts on a fixture pack |
| #365 Fill the cells Tatoeba lacks | Wiktionary rows (0.5); the data files and `drill_examples.py` (0.5); generation and the second pass for the 2.0 scope (1.0 for about 5,000 rows); the bylines, Credits and strings in five languages (0.5); the sample, then the rebuilt `ell` | #364 merged; kyukhin's sample review | M, 2.5 | Data |
| #371 B1 drill examples (approved 2026-11-25) | The B1/B1 scope: the 13 pairs of the 2.0 scope, the Tatoeba side, Wiktionary, the pilot by risk, at most about 19,700 generated rows with the second pass, the pair check, verdicts tied to the text, the sample, the three verbs of 0133, the rebuilt `ell` ("B1 drill examples") | #362, #378 and #363 merged (done); kyukhin's pilot read (which sets the budget) and sample review | L, about 6 | Data |
| #385 Corpus sentences (approved 2026-11-28) | The licence check; `ell-corpus.tsv` and its documents file; the corpus gate, the choice's verdict rule, `NC_ALLOWED`; the 1,537 re-read rows and their pairs; the bylines, Credits and six strings; the sample; the rebuilt `ell` ("Corpus sentences"). The review round (approved 2026-11-30): the point fixes, the two re-checks, the fresh check, the second sample (the form the example shows is #389's) | #371 merged (done); kyukhin's answers to Open questions 25 to 30 (given 2026-11-28); his sample review (answered 2026-11-28); his answers to Open questions 31 and 32 and 0132's 17 (given 2026-11-29); his approval of the review round; his ok on the second sample | M, about 3, and 0.75 for the review round | One data and one UI stream |

Examples in the learned language (#417, approved by kyukhin on 2026-12-06):

#417 lands on master for 2.1 (milestone v2.1.0). It rebuilds no pack, and no data ticket comes before it.

| Ticket | Scope | Needs | Size | Stream |
|---|---|---|---|---|
| #417 Definition examples in the learned language | The pure logic (0.5); the three reads (0.25); the view model and the view (0.25); the unit tests (0.5); the UI tests on the matrix (0.5) | kyukhin's approval of this part | M, 2 | UI |

The passive skips read again (#388, approved by kyukhin on 2026-12-09, with the reviewer's edits). #388 lands on master for 2.1 (milestone v2.1.0, due 2026-12-18) in two PRs. They run in parallel on two data streams ("Two PRs, in parallel"). PR B's cutoff is 2026-12-16 (Open question 36). The last PR to merge carries `Closes #388`.

| Ticket | Scope | Needs | Size | Stream |
|---|---|---|---|---|
| #388, PR A: the everyday form first | The 44 `first` rows of 0136. The 21 rows and the 4 skip lines of "The table-order cells". The glosses of παρακαλώ and σχεδιάζω (0130). The pair check of new pairs. The unit and UI tests, the rebuilt `ell` | kyukhin's approval (2026-12-09) | S, about 0.75 | Data |
| #388, PR B: the passive skips read again | The selection and 3 batches with writer and checker. The fix round and the second checker pass. The data step, the rebuild, the pairs and the reports. The sample and the rebuilt `ell` | kyukhin's approval (2026-12-09). PR A merged before B's data step. The ok on the sample and the verb list. The cutoff 2026-12-16 | M, about 2.5 | Data |

## Test plan

Unit classes go in `DictAppTests.swift`; async tests are `@MainActor` (#229). Data tests read the committed Greek and English lists packs through 0237's `PackFixtures`; read tests use `TestDictionary.make(rows:metadata:examples:)` attached as the `ell` or `eng_lists` pack through 0237's `DictionaryFiles` seam. UI suites run on the four-simulator matrix, one suite per `xcodebuild` run with the app uninstalled before it, with `-skipWelcome -installPacks ell,eng-lists -packFixtures <path>` (0237) unless a test says otherwise.

| Acceptance criterion | Test |
|---|---|
| #134, #177: at least 85% of the top-500 Greek verbs show 3+ examples (all 500 counted, kyukhin 2026-11-04) | Build gate (fails below 85% of the 500; measured 85.8%), figures and misses in `examples-qa.md`. Unit `ExampleDataTests.testFrequentVerbsHaveThreeExamples` (γράφω, είμαι, έχω, κάνω, θέλω, ξέρω, λέω, πάω: 3+ each in the Greek pack) |
| #134, #177, #178: each example has a translation, the highlighted form and its author | Build gates. Unit `ExampleDataTests.testEveryExampleIsComplete` (in both packs: every Greek sentence has an English translation, every English one a translation into rus, spa, arb or ell, every text an author, every span inside its text), `ExampleTextTests.testHighlightCoversTheForm` (bold and tinted exactly on the span; a span past the end gives the plain text), `testBylineNamesBothAuthors` (one name when they are equal or no translation shows). UI `ExampleSentencesTests.testGreekWordShowsExamples` (γράφω: `examples_section`, 3 examples, each with a sentence, a translation and a byline ending "Tatoeba"; More shows 5 and reads "Fewer examples") |
| #178: More is hidden with 3 or fewer examples | UI `ExampleSentencesTests.testThreeExamplesShowNoMoreButton` (λύπη has exactly 3: no More button) |
| #134, #178: a Russian translation with the Russian UI when Tatoeba has one | Unit `ExampleTextTests.testTranslationFollowsTheUILanguage` (ru present → ru; absent → eng; es; ar → arb; Greek UI and a Greek sentence → eng; an English sentence with the English UI → none, with the Greek UI → ell or none). UI `ExampleSentencesTests.testRussianUIShowsRussianTranslation` (`-AppleLanguages (ru)`: γράφω's first translation is Cyrillic; with the English UI it is Latin) |
| #134, #177: offensive sentences filtered by Tatoeba's tags | Build gate (re-scan of the output: no stored sentence or translation has a blocking tag). `--self-check` (the tagged sentence and the tagged translation are absent) |
| #134, #177: added size ≤ 10 MB | Build gate (measured 9.31 MB); table sizes in `examples-qa.md`. QA: both assets' and files' sizes, and App Size in TestFlight (unchanged), recorded in History |
| kyukhin 2026-11-04: English examples ship, in the English lists pack only | Unit `ExampleDataTests.testEnglishListWordsHaveExamples` (go, house, write, good: 3+ each in `eng-lists`; went, going, gone highlighted for go), `testExamplesGoWithTheirLanguage` (Greek rows only in `ell`, English rows only in `eng-lists`, none in the bundle, the stub or the other packs). UI `ExampleSentencesTests.testEnglishWordShowsExamples` (house from WordNet with `-installPacks eng-lists`: the section; `-AppleLanguages (es)`: a Spanish translation), `testEnglishWordWithoutTheListsPackShowsNone` (`-installPacks ell` only: house shows no section) |
| kyukhin 2026-11-04: the tables land in format 4 with #240 | Unit `ExampleDataTests.testEveryFileHasTheExampleTables` (bundle, stub and every committed asset: the three tables, empty in the bundle and the stub), with 0237's `PackFileTests.testEveryFileHasTheFormat` (format 4). Review: #177 changes no table shape and no `user_version` |
| #177: reproducible from the pinned snapshot | `inputs.committed()` checks every subset file; `build_examples.py --self-check` builds twice with equal hashes; `build_dictionaries.py --verify` and `cut_packs.py --verify` give the committed files |
| #134, #178: Tatoeba (CC BY 2.0 FR) credited | Unit `ExampleDataTests.testTatoebaDataSourceRow` (in the Greek and the English lists packs, CC BY 2.0 FR; no `dict_metadata` row). UI `ExampleSentencesTests.testCreditsListTatoeba` (`credits_tatoeba` through `settings_credits_link`) |
| kyukhin 2026-11-04 (pairs): in learning, an example's translation is in the via, direct only | Unit `ExampleTextTests.testLearningTranslationFollowsTheVia` (a Greek sentence via English: English; an English sentence via Spanish: Spanish, and none when Tatoeba has no Spanish one, never the Greek or Russian one; via Greek: Greek; via English: none; a Greek sentence in Greek via Russian, the limited pair: Russian when it has a direct one, else English), `testLearningPrefersExamplesWithTheVia` (5 examples, 2 with Spanish: those 2 first, then 1 more in build order), `ExerciseRunViewModelTests.testExampleUsesTheLanguagesVia` (English via Spanish: the Spanish translation; Greek via Russian: Russian where Tatoeba has it, English otherwise, the Russian ones first) |
| #178: the new-word card shows an example when one exists (kyukhin 2026-11-04: a sheet after the first answer, an Example button on every other bar, nothing for a word without examples) | Unit `ExerciseRunViewModelTests.testNewWordOpensTheExampleSheet` (the first answer to an `isNew` question of a word with examples sets `showsExampleSheet` with 1–3 examples; a later question of the same word does not), `testExampleButtonOnEveryBar` (a review, a trainer and a mistakes question of a word with examples offer it, and it opens the same examples; a word without examples: no sheet, no button), `testSheetContinueMovesOn` (Continue on the sheet goes to the next question, as the bar's does; a swipe down returns to the bar, whose Continue then moves on), `testExamplesReadOncePerWord` (two questions of one word, one read). UI `SessionFlowTests.testNewWordShowsTheExampleSheet` (`-learningFixture myWords5 -learningAnswerHints`: the first question has `exercise_new_badge`; after the answer `example_sheet` shows `example_sheet_word` and 1–3 `example_<n>` with English translations; `example_sheet_continue` shows the next question; all five fixture words have 5 examples, measured), `ExerciseFlowTests.testExampleButtonOpensTheSheet` (`-learningFixture due`: the bar's `exercise_example_button` opens `example_sheet`) |
| #178: localized UI; Arabic right to left | The catalog test. UI `ArabicLocalizationTests.testExamplesRightToLeft` (Arabic title; the byline starts with U+200F; the section's leading edge is on the right), `GreekLocalizationTests.testExamplesInGreek` (Greek title; the translation is English) |
| #178: iPhone and iPad, iOS 17.5 and 27.2 | `ExampleSentencesTests`, `SessionFlowTests` and the extended suites on the matrix; `ExampleSentencesTests.testExamplesFitAtTheLargestTextSize` (every line inside the window, More reachable), `SessionFlowTests.testExampleSheetAtTheLargestTextSize` (the sheet at full height on iPhone, `example_sheet_continue` hittable); `ArabicLocalizationTests.testExampleSheetRightToLeft` |
| Words without examples, packs not installed, other languages | Unit `ExampleReadTests.testWordWithoutExamplesReadsNone`, `testMissingPackReadsNone` (the stub attached), `testOtherLanguagesReadNothing` (`spa`, `und`: no SQL), `testExamplesComeInOrder` (`ord`, the limit, translations joined), `DefinitionViewModelExampleTests.testEntryUsesItsWordKey` (γράφω from El–En · FD and El–En · WN load the same rows). UI `ExampleSentencesTests.testWordWithoutExamplesShowsNoSection` (Αμβέρσα, which has none in the prototype) |
| 0129, 0237: reads go through the retry, no network | Unit `DictionaryReopenTests.testExampleReadRecoversAfterTheFileIsInvalidated`; 0237's `NetworkAuditTests` stays green |

QA records in History: the gate figures, the Greek and English lists assets' and files' sizes, `examples(for:)` time on the iPhone 15 Pro simulator (iOS 17.5, median of 3; expected under 5 ms) and the matrix results.

Drill examples (#364, #365; approved by kyukhin on 2026-11-22). Data tests read the committed Greek pack through `PackFixtures`. The panel's tests are in 0132's test plan.

| Acceptance criterion | Test |
|---|---|
| #364: unit tests for the cell match (compound tenses, clitics) | `build_examples.py --self-check`, on drill cases added to `Scripts/fixtures/tatoeba-sample/`:<br>- θα γράψω; Θα σου το γράψω (clitics, a capital); να μην το γράψεις (μην after να); το έχω γράψει (perfect);<br>- θα έχω γράψει: the future perfect only, never the perfect; έχει γράψει and έχει ήδη γράψει: never έχω's present αυτός, έχει ένα γράμμα is; θα έγραφα: never the imperfect; να γράφω: never the present;<br>- ν' αγαπάς, ν'αγαπάει, θ' αγαπούσα, θ' αγαπήσεις (an elided ν' or θ' blocks the present and the imperfect, and is no να or θα: no subjunctive, no future); μη μου μιλάς, ας μιλάνε (no present after a prohibitive or ας);<br>- Δε μ' αγαπάς (an elided clitic); έχω ήδη γράψει (an adverb: no match); γραψε without its accent (no match);<br>- Κάνε … (κάνω imperative εσύ, both aspects, no verdict needed); μίλησε without a reading verdict (no row) and with one (a row);<br>- a span from θα to the verb, clitics included; two forms of one cell (the first wins); a Tatoeba and a Wiktionary sentence for one cell (Tatoeba wins).<br>It builds twice with equal table hashes. Unit `DrillExampleDataTests.testSpansHoldTheCellsForm` checks the shipped spans on their own: every cell row's span, lowercased NFC, is one of the cell's forms with only clitics, and μη(ν) after να, between its words. `testCellKeysAreDrillCells`: every cell key (one with a `\|`) in `example_word` is a cell of the app's pool (`drillVerbs` over the three lists, `questions(verb:level: .b2)`), one row each with `ord` 1 |
| #364: κάνω, imperative εσύ, has a sentence with κάνε | Unit `DrillExampleDataTests.testKanoImperativeHasKane`: the `κάνω\|imperativeSimple.active\|2sg` row's span reads Κάνε, with an English translation and a Tatoeba author. The panel is in 0132 |
| #364: the build reports covered cells per tense; only the `ell` pack and its catalog pin change | `examples-qa.md`, "Drill cells" (per tense and voice). Review: the PR changes `Packs/ell-*.sqlite.xz` and the bundle's `catalog_pack` row, and no other asset; `cut_packs.py --verify`. Unit `ExampleDataTests.testExamplesGoWithTheirLanguage` (cell rows only in `ell`) and 0237's `PackFileTests.testEveryFileHasTheFormat` (still format 4). The gate "word examples do not change" |
| #364, #177: every example is complete | Unit `ExampleDataTests.testEveryExampleIsComplete`, amended: a cell row has `ord` 1, and its span may cover several words (from the form's first word to the verb). A generated sentence has eng and rus; a Wiktionary one has Wiktionary's eng and a generated rus; neither has spa or arb |
| #365: every drill cell of the Greek A1 and A2 verbs has a sentence (tenses up to A2, kyukhin 2026-11-22), or is listed as a cell with no natural one (kyukhin 2026-11-22) | Build gate. Unit `DrillExampleDataTests.testEveryCellInScopeHasASentence`: the app's own pool from the committed pack, every cell of the A1 and A2 lists' verbs in scope (`questions(verb:level: .a2)`) has a row or is in `ell-skipped.tsv`, and every skipped cell is in scope. This also catches drift in `drill_cells.py`. `--self-check`: a skipped cell is done, any other open cell fails the gate, cells above the scope do not count |
| #365: every sentence names its source; generated ones say so | Unit `ExampleTextTests.testBylineNamesTheSource`: the four rows of the byline table in five languages; Arabic starts with U+200F; the VoiceOver labels. `DrillExampleDataTests.testEverySentenceHasASource`: every sentence id is in one of the three ranges. A generated sentence has eng and rus only, author "LibreDict"; a Wiktionary sentence has the English from the pin and a generated Russian, author "Wiktionary". `CreditsTests` (both new `data_source` rows credited); `DrillExampleDataTests.testDrillDataSourceRows` (both rows in the Greek pack only, CC BY-SA 4.0). UI `ConjugationDrillFlowTests.testGeneratedExampleSaysSo` (0132). `--self-check`: a Wiktionary sentence by Wiktionary with the pin's English and a Russian by LibreDict; a generated one by LibreDict with eng and rus only; the three id ranges |
| #365: the licences allow shipping; nothing from learning sites | Review of the sources above and of `Scripts/drill_examples.py`: the generator gets no web content. The `data_source` rows and the Credits lines name CC BY-SA 4.0 |
| #365: the form gate, the second pass, kyukhin's ok on the sample | Build gate (Checks, 1); the `check` column is `ok` on every row. `--self-check` on `Scripts/fixtures/tatoeba-sample/drill-examples/`: the form gate catches each kind of bad row, verdict and skip; Tatoeba comes before a generated row; a row counts for its own cell of another reading (γράφετε, έκανα, αγάπησε) and never for the other; the readings file's `ok` and `no`; a row first for its own cell; stale lines reported and never used; the pin takes no quotation, and a text met twice keeps its first page; the two `data_source` rows; two builds with equal hashes; `Scripts/reports/drill-examples-sample.md` in the PR. kyukhin's ok is recorded in History, and the `ell` release follows it. The Tatoeba check (Checks, 4): its `no` verdicts are applied, `DrillExampleDataTests.testReadingVerdictsDecide` |
| Size | Build gate (drill rows ≤ 3.5 MB installed, kyukhin 2026-11-22). QA records the `ell` asset's and file's sizes in History |

B1 drill examples (#371; approved by kyukhin on 2026-11-25):

| Acceptance criterion | Test |
|---|---|
| #371: every drill cell of the verbs up to B1, at tenses up to B1, has a sentence, except the cells listed in `ell-skipped.tsv` | Build gate on the B1/B1 scope: open 0, and no skipped cell has a row but its own corpus row (the 45 cells keep their skip lines). Unit `DrillExampleDataTests.testEveryCellInScopeHasASentence`, raised to B1/B1: the app's pool over the three lists, every cell that `questions(verb:level: .b1)` lists has a row or is in `ell-skipped.tsv` (more than 31,000 cells); every skipped cell is in the scope or a stale imperative of #362. `--self-check`: a B1 verb's B1-tense cell without a sentence fails the gate; a B2-tense cell does not count |
| #371: the Tatoeba sentences of these cells pass the Tatoeba check (kyukhin 2026-11-25: every verdict recorded and tied to the text) | Build gate: every cell row's pair is its data row's own cell (`check` ok) or has an `ok` verdict, each whose `texts_sha256` matches the Greek, English and Russian the pair ships with; the report lists unchecked pairs and stale verdicts (0 to ship). `--self-check`: an unchecked Tatoeba pair fails; a data row serving another cell without a verdict fails; an `ok` verdict passes; an `ok` whose hash no longer matches (a Tatoeba sentence's text fixed in place, or its English changed) is stale and fails; a checked data row whose text is edited in `ell.tsv`, and separately one whose Russian is, has a stale own `check` and its pair fails (CodeRabbit on #384). Unit `DrillExampleDataTests.testEveryShippedPairWasChecked` (every cell row of the pack against `ell.tsv` and `ell-readings.tsv`, the hash of its text, English and Russian included). `testReadingVerdictsDecide` stays. The gate proves a verdict exists; the samples judge it |
| kyukhin 2026-11-25: the 13 pairs of the 2.0 scope are checked now | The pair gate above covers them; the PR's History line names each pair's verdict |
| #371: kyukhin's ok on the sample | `Scripts/reports/drill-examples-sample.md` in the data PR: 50 of the rows #371 adds (`--sample 50 --base <rev>`; review: every sampled id is new), seeded by the data file's sha256. His ok in History; the `ell` release follows it |
| kyukhin 2026-11-25: the pilot by risk, his read of 50 pilot rows and of the skip list | The pilot's strata and its 50 rows in the PR's description or a review file; his ok, the pilot's skip rate, bytes per row and frame variety in History before the rest is generated |
| #371: the continuous forms read as ongoing or repeated, the imperfect not as one finished act, both cells of a same-spelling verb in their own aspect, a homograph in the cell's reading, a B1 verb in its list sense, real use and register | The second pass on every new row and on every pair of rules 6 and 7 (Checks, 2, with "What is new"); the 183 Tatoeba pairs checked again; the reading verdicts on the waiting cells; the pilot's review; the sample |
| kyukhin 2026-11-25: words by level (A1 verbs at B1 tenses: A1 and A2) | The report's "List words in the generated rows", at the new levels (reported, not gated, as #365) |
| #371: the size budget (kyukhin 2026-11-25: set after the pilot) | Build gate: the drill rows within the budget set at the pilot review, installed. QA records the drill rows' bytes and the `ell` asset's and file's sizes in 0237's History |
| kyukhin 2026-11-25: three verbs move to P1 of "Irregular aorists" | Unit `GrammarContentTests.testIrregularAoristsListsTheApprovedVerbs` with 87 verbs, the three after στέκομαι; the link gate; `reviewed.tsv` unchanged (0133) |
| #371: nothing else changes | The gate "the word examples do not change"; `cut_packs.py --verify` (only `ell` and its catalog row change); `PackFileTests.testEveryFileHasTheFormat` (format 4) |

Simple and continuous cells spelt alike (#390; approved by kyukhin on 2026-11-29):

| Acceptance criterion | Test |
|---|---|
| #390: no continuous cell of πηγαίνω holds a πάω form; the eight pairs are `no` and the cells show checked sentences with πηγαίνω | 0136's tests for the table. Unit `DrillExampleDataTests.testPigainoContinuousCellsShowPigaino` (the pack): each of πηγαίνω's 12 continuous future and subjunctive cell rows has a span ending in a πηγαίν- form; `testSpansHoldTheCellsForm` (spans against the app's cell forms, which no longer hold θα πάω); `testReadingVerdictsDecide` (no cell row is a pair with a `no` verdict, the eight included) |
| #389's data task (kyukhin 2026-11-29): υπογράφω's aorist εσύ shows υπέγραψες | Unit `DrillExampleDataTests.testYpografoAoristShowsYpegrapses` (the pack): the `υπογράφω\|aorist.active\|2sg` row is a generated sentence whose span reads υπέγραψες |
| kyukhin 2026-11-29: every cell spelt like its twin shows a sentence with an aspect verdict | Build gate (the aspect gate): every shipped pair of such a cell has an `ok` line with the reason `aspect` and a current `texts_sha256`; the report lists the pairs without one (0 to ship). `--self-check`: a twin cell whose pair has only an `ok` of another reason, or only its row's own `check`, fails; an `aspect` `ok` passes; one whose hash no longer matches is stale and fails; a cell not spelt like its twin needs none. Unit `DrillExampleDataTests.testTwinCellsHaveAspectVerdicts` (the pack against `ell-readings.tsv`, the twins from the app's own cells) |
| kyukhin 2026-11-29: in a twin cell, a checked row written for it comes before Tatoeba | `--self-check` on made-up cells: in a twin cell, a row written for it that shows the first form beats a Tatoeba sentence; one that shows another form does not beat a Tatoeba sentence with the first form; outside twin cells Tatoeba comes first as before. Unit `DrillExampleDataTests.testTwinCellsShowTheirOwnRows` (the pack): κάνω's continuous future εγώ and μετράω's simple imperative εσύ show generated rows (μέτρησε), σταματάω's and ξυπνάω's simple imperative εσύ still show Tatoeba's σταμάτα and ξύπνα. The PR lists the 33 cells the rule changes |
| #390: the PR lists every overlap with its verdict; each is fixed or kept with a reason | `examples-qa.md`, "Cells spelt like their twin": the 321 pairs of twin cells (232 continuous and simple, 89 imperfect and aorist) with their kind and each sentence's aspect verdict; `forms-qa.md`, the 14 aspect flags with their rows (0136); the History line. `--self-check`: the section lists a made-up one-word verb's cells, a shared imperative and an imperfect spelt as the aorist with their kinds |
| #390: every replaced sentence is checked | Build gates: the form gate on the 57 new rows (`check` ok, 17 of them after the fresh pass) and the pair gate; `DrillExampleDataTests.testEveryShippedPairWasChecked`; `testEveryCellInScopeHasASentence` (B1/B1, open 0) |
| #389 with #390: ακούω's continuous imperative εσύ | #389's UI test, as PR #391 makes it hold for the new sentence (it shows άκου) |
| #390: forms-qa and examples-qa rebuilt; tests pass | Both reports in the PR; `cut_packs.py --verify` (only `ell` and its catalog row change); `PackFileTests.testEveryFileHasTheFormat` (format 4); the unit suite and `InflectionTableTests` on the four-simulator matrix |
| #390 on release/2.0 | The cherry-pick PR: 2.0's form gate (no `texts_sha256`), its coverage gate (the A1 and A2 verbs, tenses up to A2: the 13 cells filled, open 0), the twin rule's `--self-check` cases, the same unit tests where 2.0 has their classes, and the list of changed cell rows against `ell-9ddc96d088d1` with a verdict for each new pair |

Corpus sentences (#385; approved by kyukhin on 2026-11-28). Data tests read the committed Greek pack through `PackFixtures` and the data files under `Scripts/data/drill-examples/`, as `testEveryShippedPairWasChecked` does:

| Acceptance criterion | Test |
|---|---|
| #385: every shipped corpus sentence credits its source, licence and author or document | Build gates 6 and 8: every corpus row's document has a work, a collection and a checked licence, and the `author` field is built from them. Unit `DrillExampleDataTests.testCorpusSentencesNameTheirDocument`: every sentence of the pack with an id from 3·10^9 up is a row of `ell-corpus.tsv` with the same text; its `author` parses into work, collection, licence and change, which equal its document's; its licence is `pd` or in `Credits.licenses`; its English and Russian are by "LibreDict". `ExampleTextTests.testCorpusBylineNamesTheDocumentAndLicence`: both rows of the byline table in five languages, "public domain" translated and CC names not, Arabic starting with U+200F, the isolates, the VoiceOver labels with a Greek work in the Greek voice, and a malformed field shown as it is. `ExampleTextTests.testSourceByID`: the four ranges and their bounds (1,999,999,999 Wiktionary, 2,999,999,999 generated, 3,000,000,001 corpus). `CreditsTests`: `corpus-ell-drill` among the data sets; its line names each licence its `data_source` row records; the Licenses section lists exactly the licences the lines name (`licenses`). UI `ConjugationDrillFlowTests.testCorpusExampleNamesItsSource`: `-drillPlan` on a shipped corpus cell, έρχομαι's imperfect passive εμείς ("Όταν ερχόμασταν, κάναμε πολλές ώρες.", Babiniotis archive, adapted), or another adapted CLARIN:EL row the PR names. `drill_example`'s label holds the work, "CLARIN:EL", the licence, "adapted" and "translation generated by LibreDict". `ExampleSentencesTests.testCreditsListTheCorpus`: `credits_corpus` through `settings_credits_link` |
| #385: every shipped pair passed the pair check, and its translations a separate check, bound by `texts_sha256` | The pair gate, unchanged: a corpus row's own `check` (pass 2's `ok`, with `checked_by`) bound by the hash of its text, English and Russian; any other cell only with an `ok` verdict. `--self-check`: a corpus row whose text, English or Russian was edited after its check is stale, and its cell falls back to its generated row; a corpus row that holds another cell without a verdict waits, and with one it serves. Unit `DrillExampleDataTests.testEveryShippedPairWasChecked`, extended to `ell-corpus.tsv`. Review: the run's records (pass 1 and pass 2 per batch) give each row's `model` and `checked_by` |
| #385: no ND or unlicensed text in the pack | Build gate 6: the licence allowlist; a statement naming ND or only a permission to copy fails; no `checked_by` fails; `pd` without a basis fails; NonCommercial only with `NC_ALLOWED`. `--self-check`: a document whose `licence` says `cc_by_nc_4_0` but whose statement says BY-NC-ND fails (BabyLM's mislabel); so does one with "Ελεύθερη αναπαραγωγή", and one with no `checked_by`; `NC_ALLOWED` off drops the NC rows and their cells fall back; `pd` passes with a life that ended by `PD_DIED_BY` (1800–1890, 1874–1955) and fails after it (1874–1959). Unit `DrillExampleDataTests.testCorpusLicencesAllowShipping`: every document a shipped row cites has an allowed licence, a statement without ND and a `checked_by`, and a `pd` basis by the build's cutoff (`testPublicDomainBasisUsesTheBuildsCutoff`, CodeRabbit on #387). Review: the documents file, every statement of the 63 works read in the licence check, and the not-shipped table in the report |
| #385: drill rows within the 11 MB budget | Build gate `DRILL_BUDGET`, unchanged (measured 9.42 MB with the 2,664 corpus rows and the 1,537 re-read rows). QA records the drill rows' bytes and the `ell` asset's and file's sizes in 0237's History |
| kyukhin 2026-11-28: the provenance does not crowd the sentence; VoiceOver reads it, Dynamic Type scales it | Unit `ExampleTextTests.testCorpusBylineNamesTheDocumentAndLicence` (above): the VoiceOver label reads the sentence, then the translation, then the provenance. UI `ConjugationDrillFlowTests.testDrillExampleAtTheLargestTextSize`, extended to the corpus cell of the row above (`-UIPreferredContentSizeCategoryName UICTContentSizeCategoryAccessibilityXXXL`): the bar scrolls to `drill_example`, its label starts with the sentence and ends with the provenance, and Continue stays hittable. Review: `ExampleSentenceView` is unchanged (the provenance is its `.caption`, `.secondary` third line, never truncated); screenshots of the panel at the default and the largest size, iPhone and iPad, in the PR |
| kyukhin 2026-11-28: the 1,537 re-read rows land as generated rows | The data files' form gate (Checks, 1): each holds its cell, at most 15 words, both translations, `check` ok with its `texts_sha256`. The pair gate: any new pair of a re-read row with another cell has its verdict (at most 32 pairs in 10 cells, measured). The coverage gate on B1/B1: open 0, with 4,761 cells skipped instead of 6,343; no skipped cell has a row but its own corpus row (the 45 cells keep their skip lines). Unit `DrillExampleDataTests.testEveryCellInScopeHasASentence` and `testEveryShippedPairWasChecked`, unchanged, on the new pack |
| kyukhin 2026-11-27: a corpus sentence's words are never changed | Build gate 4. `--self-check`: each allowed edit passes (a speaker tag, a dash, an exercise label, µ, a Latin O, the first capital, quotation marks, `'Ναι' είπε.` → `«Ναι» είπε.`, a final mark, a comma, να' ναι and να 'ναι either way); a changed letter, a moved accent, a dropped or added word, ότι → ό,τι, 'πείσαν without its apostrophe and a clause before a colon (`Δεν μιλάω: γράφετε.` → `Γράφετε.`) each fail (CodeRabbit on #387) |
| #385: corpus sentences rank above generated ones and below Tatoeba and Wiktionary; nothing else changes | `--self-check`: a cell with a checked Tatoeba sentence, its own corpus row and its own generated row shows the Tatoeba sentence; without Tatoeba, the corpus row; a corpus row for another cell takes no cell without a verdict; with one, the report counts it as shipped, and the `corpus-ell-drill` row credits only the licences of rows stored (CodeRabbit on #387). The gate "the word examples do not change". The report: the cells that change are exactly the corpus rows' cells. `cut_packs.py --verify` (only `ell` and its catalog row change); `PackFileTests.testEveryFileHasTheFormat` (format 4) |
| #385: the form holds, and the Greek is a learner's | Build gates 2, 3 and 5 (the match rule, at most 15 words, the final ν). `--self-check`: "κι ας αργήσανε" holds no aorist; a 16-word row and «δε μπορώ» fail |
| kyukhin 2026-11-28: a corpus row wins over a skip, and an excluded corpus row never leaves its cell empty (on the review of #387) | The gate "no skipped cell has a row", amended: none but its own corpus row; the 45 cells keep their skip lines. Gate 9 (Checks): built without the corpus rows, no cell of the scope that shows one is open; a build with `NC_ALLOWED` off passes with 0 open cells. `--self-check`: a skipped cell takes its own corpus row and no other sentence; with `NC_ALLOWED` off, the row stale or no corpus row, it falls back to its skip line and no cell opens; gate 9 names a corpus row whose cell has no generated row and no skip line. Unit `DrillExampleDataTests.testEveryCellInScopeHasASentence`: a skipped cell shows only its own corpus row. The 45 rows are listed in `drill-examples-sample.md` for kyukhin (Open question 28) |
| kyukhin 2026-11-28: his sample (Open question 29) | `drill-examples-sample.md` in the data PR: 50 corpus rows (`--sample 30 --base 1c3fd58 --corpus 50`, seeded by `ell-corpus.tsv`'s sha256, each with its original, text, byline and translations), the 45 corpus rows of skipped cells, and 30 of the 1,537 re-read rows (`--sample 30 --base <rev>`, seeded by `ell.tsv`'s sha256, each with the skip reason it replaces). Review: every sampled id is new. His ok in History; the `ell` release follows it |
| kyukhin 2026-11-28: no pair round for the corpus rows' other cells (Open question 30) | The report lists the waiting pairs (858 in 540 cells, measured). `--self-check`: a corpus row that holds another cell without a verdict takes no cell |
| kyukhin 2026-11-28 (the review round): a corpus row replaces a generated sentence only when self-contained and at least as good for a learner (the replacement rule) | Review: the corpus re-check gives a verdict to every corpus row the sample did not read (`keep`, `fix` or `back`, with a reason): the 2,559 rows of the 12 batches and the 5 rows of the extra batch. The 121 task-line backs are judged again under rule 5's wording. History records the counts and the backs by rule; the sample's seven A rows go back and B18 and B43 are dropped. Every corpus row of `ell-corpus.tsv` at the round's base has a verdict from the sample or the re-check. Build: every gate on the new files; gate 9 and the coverage gate, open 0 (a `back` row's cell shows its generated row or its skip line). Unit `DrillExampleDataTests.testEveryShippedPairWasChecked` (a fixed row's new hash) and `testCorpusSentencesNameTheirDocument` (every document cited, every corpus sentence in `ell-corpus.tsv`), on the new pack. The second sample judges the rule's result |
| kyukhin 2026-11-28 (the review round): every re-read row is checked once more, against its old skip reason and for the crutches | Review: the re-read re-check gives a verdict to every re-read row the sample did not read (`ok`, `fix` or `skip`), with counts in History; every fix passes `gate.py --draft`. The fresh pass checks every row whose Greek the round rewrote, the reviewer's C sentences included, with the old skip reason in view (Open question 32). A failed rewrite goes back to the skip line (a quality fault) or to its original row (a near repeat), never to a third rewrite: History counts each. Build: the form gate (each fix holds its cell); the coverage gate on B1/B1, open 0 (a `skip` row's line is back); the pair gate, with `--pairs` for a rewritten row's new pairs. Unit `testEveryCellInScopeHasASentence` and `testEveryShippedPairWasChecked`, unchanged, on the new pack |
| kyukhin 2026-11-28 (the review round): a passive in its own everyday sense is accepted, slang is not, for corpus and generated rows alike | Review: both re-check briefs state the rule, and the second sample reads the result. The skip lines that cite a sense outside the gloss stay as they are for #388; History records their count |
| kyukhin 2026-11-28 (the review round): the drill asks the form the example shows | Built by #389, tested in 0132's test plan ("The form the example shows (#389)"). |
| kyukhin 2026-11-28 (the review round): the sample's point fixes; both final-ν spellings stay | Review: the PR's History line gives each sampled row's outcome (A4, A7, A20, A29, A33, A34, A37, A43; B7, B16, B18, B25, B43; C3, C5, C6, C7, C11, C14, C15, C18, C22). A translation fixed as the reviewer wrote it has `checked_by` "Claude's read in a separate session, accepted by kyukhin 2026-11-28"; a C row the reviewer rewrote has that value in `model` and the fresh check's `checked_by`. Gate 5 and its `--self-check` are unchanged |
| kyukhin 2026-11-28 (the review round): a second sample before the merge | `drill-examples-sample.md` redrawn from the re-checked data with `--sample 30 --base 9473f5e --corpus 20 --no-skipped --by-risk --round-base <rev>` (`--base`: master's commit under the rebase, Tools), seeded by the files' sha256 after the round. Corpus rows: 8 from transcripts, 6 from old literature, 6 of five words or fewer. Re-read rows: 20 left ok, 10 rewritten. Each row is shown as in the first sample, with no list of the skipped cells' rows. The header gives the round's verdict counts beside the prediction (10 to 18% of corpus rows back, 20 to 30% of re-read rows fixed or skipped). Review: every sampled row is in the re-checked data and in its group. `--self-check`, on the fixture files: each group gets its count, and a group short of rows takes all it has. kyukhin's ok, by the bar of Open question 31 (19 of 20 and 28 of 30; a weak row counts against it), goes in History; the merge and the `ell` release follow it. The re-read rows read 26 of 30, below that bar, so the pattern was swept (#395); its sample (18 of 20 and none wrong, passed 2026-12-03, "How the data was made", 6) replaces the 28 of 30 for the re-read rows, and the corpus rows' 19 of 20 stands |

Examples in the learned language (#417, approved by kyukhin on 2026-12-06). Unit tests use made-up rows through `TestDictionary.make(rows:metadata:examples:)`, and the committed Greek and English lists packs through `PackFixtures`. UI suites run on the matrix as above.

| Acceptance criterion | Test |
|---|---|
| #417: with Greek learned and an English UI, wait shows Greek sentences, the Greek form highlighted, each with its English translation under it in a smaller font | Unit `DefinitionViewModelExampleTests.testEnglishHeadwordShowsTheLearnedLanguage` (the committed Greek pack, `learningLanguages` `["ell"]`, UI `eng`: wait from En–El · FD and from En–El · WN load the same 5 examples, all `ell`, in Behaviour's order, each span on a form of περιμένω, each translation English and holding wait or waited). `ExampleTextTests.testTranslationLineIsSmaller` (`ExampleSentenceView.sentenceFont` `.body`, `translationFont` `.subheadline`, `bylineFont` `.caption`). UI `ExampleSentencesTests.testEnglishWordShowsTheLearnedLanguage` (`-learningLanguages ell -installPacks ell`, English UI: wait from En–El · FD shows `examples_section`; `example_1`'s label reads "Περιμένετε ένα λεπτό. Wait a minute. From Tatoeba: glavkos and rpglover64" (an example is one VoiceOver element, so XCUITest sees no `example_sentence_1` or `example_translation_1`); 3 examples, each Greek with wait or waited in its English; More shows 5) |
| #417: a Greek headword shows Greek sentences with translations in the UI language | UI `ExampleSentencesTests.testGreekWordShowsExamples` and `testRussianUIShowsRussianTranslation`, unchanged, also run with `-learningLanguages ell`; so does `GreekLocalizationTests.testExamplesInGreek`, since with nothing learned a Greek UI shows γράφω's English examples (Behaviour's table). Unit `DefinitionViewModelExampleTests.testGreekHeadwordKeepsItsExamples` (Greek learned, and nothing learned, English UI: γράφω loads its own examples, as `examples(for:)` reads them) |
| #417: the example language (the selected tab, another learned language, none learned) | Unit `ExampleTextTests.testExampleLanguage` (pure: every row of Behaviour's table; a translation language equal to the headword's; an import, `und` with no translation; Other, `und`, learned). `DefinitionViewModelExampleTests.testSelectedTabDecides` (Greek and English learned, both packs: Greek selected, wait loads Greek examples; English selected, wait loads its English examples with Greek translations). UI `ExampleSentencesTests.testNoLearnedLanguageShowsTheOtherSide` (nothing learned, English UI, `-installPacks ell`: wait shows Greek sentences) |
| #417: the translation line of a sentence in the UI language | Unit `ExampleTextTests.testTranslationFollowsTheUILanguage`, amended: today's cases, plus an English sentence with the English UI and `other` `ell`: Greek, else none; a Greek sentence with the Greek UI and `other` `eng`: English; a one-language source: as before |
| #417: an entry's translation words | Unit `ExampleLinksTests.testTranslationWords` (Behaviour's three entries; a part-of-speech header and an example line dropped; a multi-word item dropped; repeats once; NFC) and `testTokens` (the token rule, lowercased, NFC) |
| #417: only sentences whose translation holds the headword, the best translation word first | Unit `ExampleLinksTests.testPickKeepsTheHeadwordsSentences` (made-up rows: μένω's "Where does he live?" dropped, περιμένω's kept; the word with more kept examples first; a sentence under two words once; at most 5; no translation in the headword's language: dropped). `HeadwordFormsTests` (`DatabaseService.headwordForms` on a test dictionary: waited, waiting, waits → wait; went → go; waiter not; a Greek headword's forms, έγραψε → γράφω, exact, πότε not ποτέ; Spanish: the word only) |
| #417: no sentence in the learned language shows no section | Unit `DefinitionViewModelExampleTests.testNoLearnedSentenceShowsNone` (Greek learned, both packs installed: pull loads none, never its English examples). UI `ExampleSentencesTests.testEnglishWordWithoutGreekSentencesShowsNone` (`-learningLanguages ell -installPacks ell`: pull shows no `examples_section`) |
| #422: a failed reload never leaves examples in the old language | Unit `DefinitionViewModelExampleTests.testFailedReloadInAnotherLanguageClearsTheExamples`. The screen shows Greek examples of wait. A failed read in the same language keeps them. A failed read after the learner selects English clears them. The second test, `testPractiseTakesTheSamePath`, checks that a failed read after Yes in `answerPractise` leaves no English examples. The third test, `testPractiseReloadsWhenTheRefreshFails`, does the same when `refreshLearning` fails after Greek is learned (an unreadable `learn_word` row): the error shows, no drill starts, and no English examples stay. Both example reads await the seam: the DEBUG hook `setExampleReadHook` of `DatabaseService`. |
| #422: a late result never replaces a newer one | Unit `DefinitionViewModelExampleTests.testOlderLoadNeverReplacesANewerOne`. The first load is held at the seam while a second load shows English examples. The first load then ends, and the English examples stay |
| #417: no data change | Review: the PR changes no file under `Scripts/` or `Packs/` and no `.sqlite` file; 0237's `PackFileTests` stay green |
| #417: learning keeps its rule | `ExerciseRunViewModelTests.testExampleUsesTheLanguagesVia` and `SessionFlowTests.testNewWordShowsTheExampleSheet`, unchanged |
| #417: speed; VoiceOver, Dynamic Type, Arabic | QA records `loadExamples` for wait on the iPhone 15 Pro simulator (iOS 17.5, median of 3; expected under 10 ms); `DefinitionViewModelExampleTests.testLoadExamplesIsQuick` prints it and fails only over 200 ms, a regression such as a scan. `ExampleSentencesTests.testExamplesFitAtTheLargestTextSize` and `ArabicLocalizationTests.testExamplesRightToLeft`, each with wait added |

The passive skips read again (#388, approved by kyukhin on 2026-12-09, with the reviewer's edits). Data tests read the committed Greek pack through `PackFixtures` and the data files under `Scripts/data/drill-examples/`, as `testEveryShippedPairWasChecked` does.

| Acceptance criterion | Test |
|---|---|
| #388: a writer judges again every skip line that cites a sense outside the list gloss | Review: the round's working files list each candidate line with the classifier's verdict and the search's hit. Each selected line has the writer's verdict: a row, a kept skip or `not-sense`. History gives the counts and the false positives. The reviewer's 50 unselected lines show no line that cites a sense, which bounds the miss rate only to about 6%. Data: each selected cell has a row in `ell.tsv`, or a skip line with the `checked_by` of #388's checker, or an unchanged `not-sense` line |
| #388: a kept skip names what Greek says instead | Review: the checker gives each kept skip its verdict. The sample shows 10 kept skips, and History notes each one that the reader would fill |
| #388: no slang ships | Review: the writer's, the checker's and the second pass's briefs keep slang out. The sample's bar counts a row with slang as wrong |
| #388: the new rows hold their cells and pass every gate | Build gates: the form gate, the pair gate with `--pairs` until no pair is left, and the aspect gate. The coverage gate on B1/B1: open 0, and the line of each cell with a new row goes. `DRILL_BUDGET`. `--self-check`, unchanged. Unit `DrillExampleDataTests.testEveryCellInScopeHasASentence`, `testEveryShippedPairWasChecked`, `testSpansHoldTheCellsForm` and `testReadingVerdictsDecide`, unchanged, on the new pack |
| #388: a second checker pass, then a sample for kyukhin | Review: the second pass gives each row `keep` or `skip`, and History counts them beside the expected 10% to 30%. `drill-examples-sample.md` from `--sample 20 --base <rev> --source <full file>`, seeded by the sha256 of `ell.tsv`. The 10 kept skips, drawn outside the repository with the seed in the header. Each sample row shows its gloss and `sense`. The verb list has one line per verb, and the reviewer reads it in full. The bar: at least 18 of 20 fine and none wrong. A slang or wrong sense sends all new rows of its verb back to skips. Above 30% `skip` in the second pass, the round draws no sample and reports. kyukhin's ok goes into History, and the merge and the `ell` release follow it |
| #388 with 0136: the 21 table-order rows show the new first form | Unit `DrillExampleDataTests.testTableOrderCellsShowTheFirstForm` (the pack): each of the 21 cells shows its row, and the row's highlight ends on the cell's new first form. Review: the 21 texts equal the reviewer's, word for word, and their translations do not change. αναζητάω's 4 skip lines have the reviewer's reason |
| #388 with 0130: the glosses of παρακαλώ and σχεδιάζω | 0130's Test plan (`WordListDataTests.testTwoMoreVerbGlosses`) |
| #388: only `ell` changes | `cut_packs.py --verify`: only `ell` and its catalog row change. `PackFileTests.testEveryFileHasTheFormat` (format 4). The gate "the word examples do not change" |
| #388: the rule and the counts are in 0134 | This section, and History as built |

## Open questions

1. **English examples in 2.0.** Resolved 2026-11-04: yes, in the `eng-lists` pack, downloaded only when the user starts learning English (Decisions).
2. **Examples in learning.** Resolved 2026-11-04: an example popup (Decisions).
3. **Land the tables before 2.0, whatever happens to E7.** Resolved 2026-11-04: yes, with #240 (Decisions).
4. **Translations through English.** Resolved 2026-11-04: direct translations only (Decisions).
5. **The gate's margin.** Resolved 2026-11-04: all 500 verbs (Decisions).
6. **Where the section sits.** Resolved 2026-11-04: above the inflection table (Decisions).

Drill examples (#364, #365):

7. **Which tenses of the A1 and A2 verbs in 2.0?** Resolved 2026-11-22: the tenses up to A2 (7,334 cells, 4,666 to 5,062 sentences to generate); their B1 and B2 tenses come in 2.1, with the B1 verbs (Decisions).
8. **Homographs of another reading** (μίλησε, γράφετε, είναι). Resolved 2026-11-22: such a cell takes a found sentence only with a model-checked reading (Decisions).
9. **Size budget.** Resolved 2026-11-22: the 10 MB budget counts word examples only; the drill examples have their own 3.5 MB installed (Decisions).
10. **Where the rows live.** Resolved 2026-11-22: cell keys in `example_word`, sources by id range; the format stays 4 (Decisions).
11. **Bylines.** Resolved 2026-11-22: as the byline table has them (Decisions).
12. **The translations of added sentences.** Resolved 2026-11-22, against the recommendation to keep four: English and Russian only in 2.0, the drill's two vias; a Wiktionary sentence gets a generated Russian one only. Spanish and Arabic come when a pair needs them (Decisions).

B1 drill examples (#371):

13. **The size budget.** Resolved 2026-11-25: no number before the pilot; its measured skip rate and bytes per row set it (Decisions).
14. **The continuous form spelt as the simple one.** Resolved 2026-11-25: both cells checked in their own aspect, the simple cells' Tatoeba sentences included; a bare clause counts for neither (Decisions).
15. **Record every check's `ok`.** Resolved 2026-11-25: yes, each verdict tied to the sentence's text by a hash; the 13 pairs of the 2.0 scope checked now (Decisions).
16. **Check again the B1-tense Tatoeba pairs.** Resolved 2026-11-25: no blanket recheck; only the 50 future continuous pairs and the pairs of shared spellings, 183 in all (Decisions).
17. **Words for an A1 or A2 verb at a B1 tense.** Resolved 2026-11-25: A1 and A2 words for both; frame variety reported by the pilot (Decisions).
18. **kyukhin's read of the pilot.** Resolved 2026-11-25: yes, 50 rows from a pilot drawn by risk, and the skip list read too (Decisions).

Simple and continuous cells spelt alike (#390; 0136 has the table's questions, 15 to 17), resolved by kyukhin on 2026-11-29 with Claude's reviewer's read in a separate session (Decisions):

19. **The checker's verdicts.** Resolved 2026-11-29: accepted, with ακούω's and γελάω's continuous imperative εσύ rejected too and the reviewer's sentence for περιμένω's continuous future αυτοί; the imperfect cells spelt like their aorist read too (89, all right).
20. **Where the verdicts live.** Resolved 2026-11-29: the report section, and every aspect verdict recorded (`ok` too, reason `aspect`) with a build gate on the cells spelt like their twin.
21. **The 6 generated rows: a `no` for their cell, or rewritten in place?** Resolved 2026-11-29: `no` lines and new rows.
22. **The 31 cells that fall to another Tatoeba sentence.** Resolved 2026-11-29: no reading round; in a cell spelt like its twin, a checked row written for it comes before Tatoeba (with Choice 2 first, "The choice in a twin cell").
23. **The 27 overlap cells whose master sentence the checker did not read.** Resolved 2026-11-29: the reviewer read them, all right; recorded as aspect verdicts.
24. **2.0's other overlap cells.** Resolved 2026-11-29: carry master's 93 `no` lines, with no unread pair shipping on 2.0; the twin rule goes to 2.0 too; χωράω's two noun sentences only if 2.0's skip list can empty those cells; the in-scope cells as recommended (see "2.0", point 5, for μετράω).

Corpus sentences (#385):

25. **Documents whose licence BabyLM gives and the document does not** (paidika-paramythia.gr 893 rows, copy-only openbook.gr books 225, free-ebooks.gr 34). Resolved 2026-11-28 as recommended: paidika-paramythia.gr and the copy-only books are left out, and their cells keep their generated rows; the licence check reads the 7 free-ebooks.gr book pages, and a book ships if its page states an allowed licence (Decisions).
26. **The CLARIN:EL textbook corpora** (1,217 rows). Resolved 2026-11-28 as recommended: they ship on their records' licences, and a takedown request drops their rows (Decisions).
27. **The byline's length.** Resolved 2026-11-28: every sentence's provenance names its licence and "adapted" where LibreDict changed it, and it must not crowd the sentence. Of kyukhin's two places for it, small secondary type under the sentence and its translation, not a ⓘ that opens it (Decisions).
28. **Skipped cells with a corpus row** (45; 46 in the run). Resolved 2026-11-28 as recommended: the corpus row wins; the skip line stays as the cell's fallback, as kyukhin decided on CodeRabbit's review of #387 (Decisions, "Skipped cells").
29. **kyukhin's sample.** Resolved 2026-11-28: 50 corpus rows, the 45 corpus rows of skipped cells, and 30 of the 1,537 re-read rows that replace skips (Decisions).
30. **Corpus rows for other cells** (858 pairs in 540 cells). Resolved 2026-11-28 as recommended: they wait for a verdict, and #385 runs no pair round for them (Decisions).

The review round of #385 (approved by kyukhin on 2026-11-30):

31. **The bar for the second sample.** Resolved 2026-11-29. The bar stays 19 of 20 corpus rows and 28 of 30 re-read rows, where ok means the reader would leave the row as it is. The draw is by risk, not at random: 8 transcript rows, 6 old literature and 6 of five words or fewer; 20 re-read rows left ok and 10 rewritten. The sample also shows the round's verdict counts beside the first sample's prediction ("How the data was made", 5).
32. **A fresh check of the Greek the round rewrites.** Resolved 2026-11-29 as recommended: every rewritten Greek row is checked, the reviewer's C sentences included, and the checker also sees the old skip reason. A failed rewrite is not rewritten again: after a quality fault the cell goes back to its skip line, and after a near repeat the original row comes back ("How the data was made", 4).

Examples in the learned language (#417):

33. **Which Greek sentences for an English headword?** Resolved (kyukhin, 2026-12-06): B, as recommended. An English headword shows the examples of its translations, kept when their translation holds the headword. With B, 2,674 of the 6,948 English list words of En–El get an example, and 1,455 get three or more. #417 changes no data (Decisions).
34. **No sentence in the learned language: nothing, or the headword's own examples?** Resolved (kyukhin, 2026-12-06): nothing, as recommended. The screen shows no Examples section, as for a word without examples (Decisions).
35. **The smaller translation: everywhere, or on the Definition screen only?** Resolved (kyukhin, 2026-12-06): everywhere, as recommended. The shared view draws the Definition screen, learning's sheet and the drill's panel, so all three keep one look. 0132 gets a History line in #417's PR (Decisions).

The passive skips read again (#388, approved by kyukhin on 2026-12-09, with the reviewer's edits):

36. **The timing.** Resolved (kyukhin, 2026-12-09, the reviewer's answer): both PRs start on 2026-12-09, and PR B's cutoff is 2026-12-16. PR A goes into 2.1.0. PR B gets no separate 2.1.1 build. If it misses the cutoff, it goes into the next build, whichever that is (kyukhin's release choice).
37. **The generated rows that show the old first form.** Resolved (kyukhin, 2026-12-09): (a), by a one-word change in the same checked sentence. The translations stay. The reviewer's three extra cells add 7 rows, so 21 rows change ("The table-order cells").
38. **The 111 active lines that cite a sense.** Resolved (kyukhin, 2026-12-09): they stay out of #388. No ticket follows until #388's sample shows that rows in a passive's own sense read well.
39. **σχεδιάζω's gloss.** Resolved (kyukhin, 2026-12-09): the glosses of παρακαλώ and σχεδιάζω change in 2.1.0, in PR A's pack cut (0130). The return of corpus row 3000002254 waits for 2.2.0.
40. **Slang or everyday.** Resolved (kyukhin, 2026-12-09): as recommended, with two additions. A bodily function joins the slang list, as the data has ενεργούμαι. The writer and the checker get a new rule. "Keep the skip when a Greek adult hears the slang or sexual sense of the form first, even if another sense exists." Examples: ψωνίζομαι, εκδίδομαι.

## History

- 2026-11-04: First draft. Measured with a prototype of the pipeline on the Tatoeba export of 2026-10-31 (the 19 files above) and the dictionary file of master `e9997dd`: Greek candidates and drops per filter, keys with exact and folded matching, the top-500 verb gate under 12, 15, 20 and no word caps (423, 428, 429, 432), table and xz sizes for 3 and 5 examples, translation coverage per language, direct against indirect Russian, translation authors, the Wiktionary stoplist seed, the subset's size, and the English variants (CEFR-J and all lemmas, with all or Russian-only translations, and their pin).
- 2026-11-04: Learning is chosen as a language pair (kyukhin, 0131): in learning, an example's translation is in the via language, a direct Tatoeba translation or none (`ExampleText.learningTranslation(for:via:)`, `forLearning(_:via:)`, examples with a via translation first); the Definition screen keeps the UI-language rule. #178 +0.25.
- 2026-11-04: kyukhin's answers applied to the body: English examples for the 8,609 English list words in the English lists pack (measured 6.90 MB installed, 2.31 MB to download, an English subset of 24.8 MB, 22 export files pinned); examples in learning come in a sheet after the first answer to a new word, and through an Example button on every other feedback bar; the empty tables land in format 4 with #240; nothing is cut, and the minimal version goes. #177 L 3, #178 L 3, #240 +0.25.
- 2026-11-04: Approved by kyukhin.
- 2026-11-04: Greek via Russian is offered as a limited pair (kyukhin, 0131): in learning its examples show the direct Russian translation, else the English one (`learningTranslation(for:via:meanings:)`), Russian ones first. No size change.
- 2026-11-07: #177 as built: 428 of the top 500 Greek verbs have 3 or more examples (85.6%); 10,814 Greek and 28,997 English sentences; tables 9.29 MB (Greek 2.34, English 6.97). The `ell` pack grows by 0.68 MB to download, `eng-lists` by 2.33 MB. English keys are the 8,431 one-word terms of #153's lists, the Greek seed 185 lemmas.
- 2026-11-07: #177, Morphy over-generation (CodeRabbit, PR #249): a token keys no inferred lemma when two of its lemmas are list words (lives: live, life), and no suffix-guessed lemma when the token is itself a list word (evening ↛ even, hopes ↛ hop); WordNet's irregular forms stay (was → be). 6,651 English words keep 3 or more examples (−17).
- 2026-11-07: #177 filters as built: a Greek sentence drops when any linked English translation is stoplisted; stoplists also check the pieces of a word split at an apostrophe; tokens include combining marks (harakat, stress marks), so a prefix entry cannot be split off; a tag blocks when it starts with "@" (except audio and adoption tags) or is on the content-tag list. `inputs.json` pins the export's 22 files as one folder entry plus 8 file entries; the subset is 25.8 MB in LFS; `--refresh --export-dir --export-date` and `--standalone` are added. The stoplist awaits kyukhin's review.
- 2026-11-08: #178 as built: each example is one VoiceOver element, so UI tests read `example_<n>`'s label (the sentence, translation and byline have no reachable ids); the byline keys are `examples.byline %@` and `examples.a11y.byline %@`; usernames sit in bidi isolates in every language, not only Arabic; the sheet opens once per word per run. QA: 18 deliberate breaks each failed their target test; `ExampleReadTests.testDecomposedWordFindsItsExamples` (an NFD word) added; `examples(for:)` takes 0.11–0.18 ms in Release on iPhone 17, iOS 26.4 (target under 5 ms). Unit 949 pass; `ExampleSentencesTests` 8/8 on iPhone and iPad. E7 is implemented.
- 2026-11-08: No stoplist (kyukhin): `examples-stoplist.tsv`, its Wiktionary seed, its part of the output gate and `ExampleDataTests.testNoStoplistedWordInThePack` are gone; Tatoeba's tags are the only filter. As built: 429 of the top 500 Greek verbs have 3 or more examples (85.8%); 10,853 Greek and 29,040 English sentences; 6,662 English list words have 3 or more; tables 9.31 MB (Greek 2.34, English 6.98). The `ell` asset is 11,902,208 bytes (+31,528), `eng-lists` 2,826,948 (+5,336), both still under release `packs-20261107`.
- 2026-11-08: The measured figures follow the build's report (`examples-qa.md`, CodeRabbit, PR #278): 6,662 of the 8,431 English list words have 3 or more examples and 7,496 one; the example tables take 9.31 MB (English 6.98); 85.8% of the top-500 Greek verbs have 3 or more. The prototype's placement table keeps its own figures.
- 2026-11-09: #182 regression: `SessionFlowTests.testExampleSheetAtTheLargestTextSize` checks the full-height sheet on iPhone only; on iPad the sheet is a form sheet, as this spec says.
- 2026-11-17 (kyukhin, #339): a Greek list word's examples show its own form. A token that is a one-word term of the Greek lists keys that term, itself as a headword, and of its lemmas only the verbs (Pipeline step 4); a list word whose own form the per-form pass leaves out leads with its best own-form sentence (step 5: 58 words, 51 verbs such as λέω and μιλάω and 7 others such as όλος and πολύς). Against the keys without the rule, on the same candidates: 6,018 keys before, 6,015 now; 59 gain examples (αυτό, οι, στο, στη(ν) …), 62 lose them all (the letter Η, the archaic τίς, adjectives whose Tatoeba forms are list words of their own: σχετικός, ξαφνικός …), 258 change; ο keeps 5,831 of its 16,935 candidate sentences, αυτός 681 of 5,339. Every cornerstone word shows its own form, as many of its examples as: 5 of 5 for 45 words, ο, ένας, αυτός, δικός, ποιος, πόσος, εκείνος, κανένας and όλος 1 (their other forms come first), του 2, δεν 3 (δε), σε, τρεις, τέσσερις, τέσσερα 4, τρία 3; δεκατρείς 2 of 3, δεκατρία, δεκατέσσερις and δεκατέσσερα 2 of 2. Greek headwords with an example 5,402 (−37); top-500 nouns with 3 or more 422 (−12, reported); the verb gate keeps 429 of 500. Example tables 9.32 MB (Greek 2.36, English 6.98, unchanged); 10,993 Greek sentences, 17,297 word rows. `--self-check` gains the list words η, γράφω, πάω, στη(ν) and the own-form choice. The `ell` asset is `ell-b308efefbce4`, 11,908,908 bytes (release `packs-20261120`, 0237); `eng-lists` rows are unchanged (re-cut with SQLite 3.54.1, 0237).
- 2026-11-17 (kyukhin, #339, after QA): a Greek list word that is no verb shows its own forms first, other forms only fill up (Pipeline step 5); verbs keep one sentence per form, with a dropped own form leading. 849 keys change their examples (17 of the cornerstone words, 832 other list words); every cornerstone word now shows its own form in all its examples but πόσος (2 of 5) and δεκατρείς (2 of 3), where Tatoeba has no more. Example tables 9.36 MB; the verb gate keeps 429 of 500.
- 2026-11-17 (kyukhin, #346): the one-word Greek lists (0130) change the keys: the one-word terms of `ky-ell` are 4,525 (2,820 with an example, 1,946 with 3 or more, 1,463 with every example in their own form); 6,016 keys against 6,015 (προϊσταμένη gains one), 3 keys reorder (παίκτρια, τραγουδίστρια, ψεύτρα), and of the 64 new list terms 19 have examples. Against the keys without the rule: 60 gain, 62 lose them all, 1,032 change. Example tables 9.36 MB.
- 2026-11-22: Drill examples drafted for #364 and #365 (Draft, waiting for kyukhin's review), measured with a prototype on the `ell` pack of master `63e7bda`:
  - the drill has 57,000 cells (595 verbs);
  - Tatoeba covers 8% of them, 5% from sentences already in the pack, and Wiktionary's usage examples bring that to 9%;
  - the 2.0 scope, the A1 and A2 verbs at tenses up to A2, has 7,334 cells and 4,666 to 5,062 sentences to generate, for +2.6 MB installed and about +0.7 MB to download;
  - at every tense, 25,416 cells and about 22,000 to generate.

  The cell rows go into `example_word` under a cell key, so the format stays 4. Sources by id range; homographs; bylines by source; the data files and checks. Six open questions (7 to 12).
- 2026-11-22: Drill examples approved by kyukhin, with his answers to open questions 7 to 12 (Decisions): tenses up to A2 for the A1 and A2 verbs in 2.0; a model-checked reading for homographs of another reading; their own 3.5 MB budget; cell keys in `example_word`, format 4; the bylines as proposed; and, against the recommendation, English and Russian only for the sentences LibreDict adds (a Wiktionary sentence gets a generated Russian one only). No date moves: build 11 and the App Store submission stay on 2026-11-26. Sizes measured again with two translations: the 2.0 scope adds 1.9 MB installed and about 0.5 MB to download (was 2.6 and 0.7 with four); every tense of the A1 and A2 verbs 6.6 and 1.9; every cell 14.8 and 4.3; found sentences only 0.59 and 0.14. The data file shrinks to about 1.3 MB.
- 2026-11-22 (#364, after QA): rule 3 also blocks after an elided θ' or ν' (glued or before a space; `Οι τιμές εξακολουθούν ν' ανεβαίνουν` was a present), ας and a prohibitive μη(ν) (`Μην ανησυχείς`). An elided θ' or ν' is never the θα or να of a compound form (kyukhin: exactly the asked form), so `Θ' ακούσετε` is no sentence for θα ακούσετε. `--self-check` gains these cases.
- 2026-11-22 (#364, review): rule 4 takes έχω or είχα as an auxiliary when an aorist infinitive follows within 3 words, with only clitics or one other word between (έχει ήδη γράψει), not only right after it; the drill's read of a cell key is `examples(lang:word:limit:)` here too.
- 2026-11-22 (kyukhin, #365, after approval): four decisions written in (Decisions): cells with no natural sentence are listed in `ell-skipped.tsv` and count as done for the 2.0 gate; Wiktionary usage examples are filtered for content (196 of 597, with the counts in "Sources and licences"); each Wiktionary row keeps its entry (`page`), the attribution basis being the word forms' (0136); `ell-readings.tsv` keeps the second pass's `reason`.
- 2026-11-22 (#365, as built): `Scripts/data/drill-examples/` holds 351 Wiktionary rows (the second pass dropped 50 of the 401 left after the content filter) and 4,329 generated rows, all `ok`; 383 reading verdicts (210 ok, 173 no; a Wiktionary sentence by its row's id, and the 7 verdicts on dropped rows left out); 603 skipped cells, all in the 2.0 scope. The 2.0 scope's 7,334 cells: Tatoeba 2,284, Wiktionary 141, generated 4,306, skipped 603, open 0. All 351 Wiktionary rows and 4,305 generated rows ship; all 57,000 cells: 8,722 with a sentence. The drill rows take 2.06 MB installed (budget 3.5 MB); the word examples keep their hash (9.36 MB). Of #364's 3,768 cell rows, 5 take another Tatoeba sentence, which an `ok` verdict on the cell's first form now allows; υπογράφω's aorist αυτός takes a generated one, its Tatoeba sentence having a `no` verdict; γελάω's and πεινάω's imperative εσύ lose theirs (skipped cells; πεινάω's sentence also has a `no` verdict). Implementation details, no change of behaviour: a data row's `check` `ok` is its own cell's reading verdict, a verdict in `ell-readings.tsv` decides on top of it; a Wiktionary or generated row comes first for the cell it was written for; a data row's translations take its sentence's id; ids keep the gaps of dropped rows; `libredict-drill-ell`'s version is the latest date in the generated rows; `drill_examples.py --todo` takes `--scope A2/A2`, `--source` and `--out`. 11 present cells that the prep counted as covered by Tatoeba (Μην του το δίνεις, θέλουν ν' ακούν) fail #364's rule 3 and were generated too. `--self-check` gains the data cases (Test plan).
- 2026-11-22 (#365, after QA): a `no` verdict keeps its sentence out of its cell for every cell, not only one whose form is a homograph of another reading (3 of the 173 `no` verdicts were ignored: πεινάω's and φυσάω's imperative εσύ, υπογράφω's aorist αυτός); a cell in `ell-skipped.tsv` stays without an example even when a sentence holds it (3 cells took one, 2 of them wrongly), and the 2.0 gate also fails on a listed cell with a row. `--self-check` and `DrillExampleDataTests.testEveryCellInScopeHasASentence` cover both. The `ell` asset is `ell-353d52a673b0` (0237).
- 2026-11-23 (kyukhin, #365, sample review): kyukhin read the first sample of 50. Every form matched its cell; φέρνονται (a passive where a Greek says an active third person plural) and αστράψατε (a figurative aorist) were unnatural, and παρουσιαστήκαμε was mistranslated ("we introduced ourselves" for "we reported to"). The cause fixed (Checks, 3): the 828 generated rows of passive cells of active verbs and of -μαι verbs were checked again with those patterns; 163 changed in place, keeping their ids (his three among them), and 19 were removed and their cells skipped. A new sample of the new data file is in `drill-examples-sample.md`, for his review.
- 2026-11-23 (kyukhin, #365, Tatoeba check): every Tatoeba sentence the drill cells used was checked like a Wiktionary row, and a cell whose sentence failed took its next one until none was new (Checks, 4). 834 sentences failed, with 877 `no` verdicts (20 of them on cells whose `ok` verdict they replace): content 277, Greek 242, form 208, English 87, Russian 20. A simple-imperative cell takes no continuous imperative unless both are one word (Match rule 5). Drill rows from Tatoeba: 3,958 before, 3,617 after. The 2.0 cells left without a sentence got 114 generated rows; 3 were skipped. As built: `ell.tsv` 4,775 rows (351 Wiktionary, 4,424 generated; 351 and 4,417 ship); `ell-readings.tsv` 1,240 verdicts (190 ok, 1,050 no; 71 stale, on sentences the filters drop); `ell-skipped.tsv` 625 cells. The 2.0 scope's 7,334 cells: Tatoeba 2,141, Wiktionary 142, generated 4,426, skipped 625, open 0. All 57,000 cells: 8,509 with a sentence (Tatoeba 3,617, Wiktionary 369, generated 4,523). The drill rows take 2.07 MB installed (budget 3.5 MB); the word examples keep their hash (9.36 MB). The `ell` asset is `ell-df66bea2d079` (0237).
- 2026-11-23 (kyukhin, #365): kyukhin's ok on the second sample (`drill-examples-sample.md` as drawn above): no wrong row. On his word, two rows change, keeping their ids, with `checked_by` "kyukhin 2026-11-23": ξεναγό for οδηγό in one row (2000000930; ξεναγός is no list word), and one Russian translation made closer (2000000022). The sample is not drawn again.
- 2026-11-23 (kyukhin, #365, table fixes): 0136's table fixes change the forms of six verbs, so 13 skips go: θυμίζω's present εσύ, αυτός, εμείς, εσείς and αυτοί, συμμετέχω's aorist αυτός and imperative εσείς (their only reason was the typo), and μαλώνω's future and simple subjunctive εσύ, αυτός and εσείς (μαλώσεις, μαλώσει, μαλώσετε are standard, not misspelt); four skips keep their cell but lose the typo from their reason (μαλώνω's and νυστάζω's imperatives, υπάρχω's aorist εμείς and εσείς); 612 skips stay. μάλωσε and συμμετείχε are now homographs of another reading, so their found sentences wait for a verdict: μαλώνω's aorist αυτός and the 11 other open cells take 12 checked generated rows, and συμμετέχω's imperfect αυτός, above the 2.0 scope, loses its Tatoeba sentence. θυμίζω's present αυτός and αυτοί take Tatoeba sentences (7818625, 5538461), which then passed the Tatoeba check (Checks, 4). θυμίζω's word examples change: its two sentences spelt θυμήζει go and five spelt right come. As built: `ell.tsv` 4,787 rows (351 Wiktionary, 4,436 generated); the 2.0 scope's 7,334 cells: Tatoeba 2,142, Wiktionary 142, generated 4,438, skipped 612, open 0; all 57,000 cells: 8,521 with a sentence. The drill rows take 2.08 MB installed. The `ell` asset is `ell-0a5563e78fd8` (0237), with kyukhin's two edits.
- 2026-11-23 (#365, after QA): the Tatoeba check was keyed by the sentence, so a sentence checked for one cell was never checked for a cell that took it later: 29 pairs, 13 of them in the 2.0 scope (Πήγαινε μίλα … in μιλάω's simple imperative). Now every (cell, sentence) pair the drill uses is checked, a Greek, content, English or Russian failure applies to every cell the sentence serves, and the loop ran until no unchecked pair came up: 119 more `no` verdicts (1,359 in all: 190 ok, 1,169 no). 12 cells above the 2.0 scope lose their Tatoeba sentence, and 6 take another one (3 from Tatoeba, 2 generated, 1 from Wiktionary). The 2.0 scope's 7,334 cells: Tatoeba 2,140, Wiktionary 142, generated 4,440, skipped 612, open 0; all 57,000 cells: 8,509 with a sentence (Tatoeba 3,602, Wiktionary 370, generated 4,537). Drill rows 2.08 MB installed. The `ell` asset is `ell-9ddc96d088d1` (0237).
- 2026-11-23 (kyukhin, #362): Match rule 5's "one word" now covers the five -άω verbs whose short form 0136 puts first (σταμάτα, ξύπνα, παράτα, προχώρα, χαμογέλα); their 13 "form" `no` verdicts in simple-imperative cells go, and the cells' new sentences get the Tatoeba check. 0132's no-imperative list takes 309 cells out of the drill's 57,000 (65 of the 2.0 scope); the implementing PR records the new counts.
- 2026-11-23 (#362, as built): the five short-form cells lose 48 "form" `no` verdicts, not 13: the after-QA loop above had added 35 more while σταματάω and προχωράω took one Σταμάτα or Προχώρα sentence after another. Leaving cells: 309 of the no-imperative list and 4 that 0136's drops empty. Cells whose spelling was a homograph of an imperative that left (ανήκετε, ανάρρωσε, άξιζε) take their found sentence without a reading verdict. 19 (cell, Tatoeba sentence) pairs were new against `ell-9ddc96d088d1`, 3 of them in the 2.0 scope (θέλω's present εσείς, σταματάω's and ξυπνάω's simple imperative). The Tatoeba check (Checks, 4) failed 4 (content 2: ανήκω's and βρομάω's present εσείς; Greek 2: θέλω's γι΄αυτό, κοστίζω's δολλάρια), and θέλω's present εσείς then took another Tatoeba sentence, which passed: 16 new pairs ship. As built: `ell.tsv` 4,787 rows (2 stale, the two generated rows above; 351 and 4,426 ship); `ell-readings.tsv` 1,315 verdicts (190 ok, 1,125 no; 176 stale); `ell-skipped.tsv` 612 cells, 549 in the 2.0 scope, 63 stale. The 2.0 scope's 7,269 cells: Tatoeba 2,143, Wiktionary 142, generated 4,435, skipped 549, open 0; all 56,687 cells: 8,518 with a sentence (Tatoeba 3,617, Wiktionary 369, generated 4,532). Drill rows 2.08 MB installed. The `ell` asset is `ell-31c23f304940` (0237).
- 2026-11-24 (#378; Draft, its Open questions 5 to 9 answered by kyukhin the same day): 0136's "Three tables" changes the cells of επιμένω, προβάλλω and τεμπελιάζω, all B1 verbs. 7 cells join (επιμένω's aorist, προβάλλω's simple imperative εσύ) and προβάλλω's passive simple imperative εσύ leaves (προβάλου, rare): 56,687 → 56,693 cells. The asked form of 47 cells changes. No data-file row, verdict or skip is on a changed cell, so nothing goes stale. επιμένω's aorist αυτός can take a Tatoeba sentence with επέμεινε (5443068 or 5457560), which gets the Tatoeba check (Checks, 4) before the PR; the other new and changed cells stay open for #371. The 2.0 scope does not change (7,269 cells, open 0). The implementing PR records the counts.
- 2026-11-24 (#378, "More tables"; Draft, waiting for kyukhin's review): the draft extension adds 15 cells (56,693 → 56,708): περιμένω's aorist and simple imperative, απέχω's aorist, συλλέγω's simple imperative εσύ. 9 of them are in the 2.0 scope (7,269 → 7,278), so the gate's "open 0" needs them filled before the PR: περιμένω's 8 are homographs of another reading (its aorist is spelt as its imperfect), so each takes a Tatoeba sentence with an `ok` reading verdict and the Tatoeba check (candidates: 1 to 28 per cell), or a generated row or a skip; συλλέγω's σύλλεξε has no candidate. περιμένω's 5 imperfect rows become homograph cells too and keep their sentences only with an `ok` reading. No line goes stale.
- 2026-11-24 (kyukhin, #378): approved with "More tables". Its answers add περιμένω's dependent, spelt as the present: its continuous future and subjunctive join the drill (B1 tenses) and share their sentences with the simple ones (homographs of aspect only, Match rule 5), so the 2.0 scope keeps its 9 new cells. For περιμένω's aorist and imperfect, the reading pass follows Claude's reviewer (2026-11-24): a bounded stretch of time (Περίμενα δύο ώρες, μέχρι τις έξι) reads as the aorist, a background or habitual frame (Ενώ περίμενα…, Κάθε μέρα περίμενα…) as the imperfect, and a bare Τον περίμενα with no context serves neither.
- 2026-11-24 (#378, as built, before the reading pass, which the next line closes): 56,738 cells (56,693 after "Three tables"); the 2.0 scope 7,278, open 9: περιμένω's aorist (6) and simple imperative (2), συλλέγω's σύλλεξε (no candidate). Drill rows 8,518 → 8,527: 14 new Tatoeba pairs (επιμένω's aorist αυτός 5443068; περιμένω's perfect εγώ 2509011; its 12 continuous future and subjunctive cells, each with the sentence its simple cell has), and περιμένω's 5 imperfect rows leave until read. Candidates by the build's match rule: Tatoeba εγώ 22, εσύ 3, αυτός 27, εμείς 8, εσείς 3, αυτοί 1, imperative εσύ 27, εσείς 12, and generated rows of other cells with the same spelling. απέχω's 12907617 (απείχαν) has no English translation, so its aorist has no candidate and stays open (B1). No data-file line is stale.
- 2026-11-24 (#378, as built): the reading pass, by the rule above, and the Tatoeba check of the new pairs. `ell-readings.tsv` gains 15 verdicts (12 `ok`: περιμένω's aorist εγώ to εσείς, both simple imperatives, its imperfect εγώ to εσείς; 3 `no`: 7796633 Όλοι περίμεναν, bare, for the aorist and the imperfect αυτοί, and 2509011 for the perfect εγώ, which fails the Tatoeba check on its Greek): 1,330 verdicts (202 ok, 1,128 no; 176 stale). `ell.tsv` gains 2 generated rows, both checked `ok`: 2000004456 for περιμένω's aorist αυτοί and 2000004457 for συλλέγω's σύλλεξε (4,789 rows: 351 Wiktionary and 4,438 generated, 4,428 of them ship; 2 stale). The other new pairs pass: επιμένω's 5443068, and the 12 continuous future and subjunctive cells with their simple cell's sentence. Open outside the 2.0 scope: περιμένω's imperfect αυτοί and perfect εγώ, απέχω's aorist (#371). The 2.0 scope's 7,278 cells: Tatoeba 2,150, Wiktionary 142, generated 4,437, skipped 549, open 0; all 56,738 cells: 8,540 with a sentence (Tatoeba 3,637, Wiktionary 369, generated 4,534). Drill rows 8,518 → 8,540 (23 added, 1 removed, 1 changed: περιμένω's imperfect εγώ takes 3017158, as 1503112 reads as the aorist). Drill rows 2.08 MB installed. The `ell` asset is `ell-0b5108ee6753` (0237).
- 2026-11-25 (#371; Draft, waiting for kyukhin's review): "B1 drill examples" drafted, measured on master `cbe3c3c` and `ell-65984dc98d58`. The B1/B1 scope has 31,778 cells, 23,070 open (529 of them waiting for a reading verdict). Its 3,306 Tatoeba pairs have all had the Tatoeba check (618 at B1 tenses). 313 Wiktionary usage examples are new to it. The forecast is 18,500 to 19,700 generated rows and 8.6 to 9.0 MB of drill rows, against a proposed 10 MB budget. Found on the way: 124 cell rows use a data row written for another cell, unchecked for the cell they serve (13 in the 2.0 scope). Open questions 13 to 18.
- 2026-11-25: #371 approved by kyukhin, with his answers to Open questions 13 to 18 (Claude's read in a separate session, accepted by kyukhin; Decisions), except the size budget's number, which the pilot sets. Changes: verdicts recorded with a text hash and gated; the 13 unchecked pairs of the 2.0 scope checked first; both cells of the 69 same-spelling verbs (486 cells) checked in their own aspect; 183 Tatoeba pairs checked again instead of 618; words by level (A1 verbs at B1 tenses: A1 and A2); the pilot drawn by risk, with the skip list read; the continuous future and subjunctive skip generously. The imperfect and aorist spelt alike: 16 verbs and 90 open imperfect cells (the draft's 15 and 84 counted open cells by person). The 124 rows of rule 7 are all unchecked (the draft said 2 had verdicts). 0133's "Irregular aorists" gains three verbs in this PR.
- 2026-11-25 and 2026-11-26 (#371, the pilot; Pipeline 4): pilot 1 drew 477 open cells of 14 verbs by risk (seed 371): 430 rows and 47 skips (10%); the second pass passed 389 rows as written, fixed 33 and rejected 8 (απελπίζομαι's σ for ζ was a table error: 0136, "Pilot tables"). Its frame variety was too low: κάθε in 25% of the continuous rows, πάντα in 16%, so the briefs gained the rule of about 15% at most per frame word (rule 1). Pilot 2 drew 393 more cells from the risk strata alone (continuous imperatives, passive-only B1 verbs, the first and second persons of learned verbs, shared spellings): 310 rows and 83 skips (21%); the second pass: 282 ok, 27 fixed, 1 rejected, 4 skips judged wrong; frames όταν 13%, κάθε 7%. Both pilots after the second pass: 731 rows and 139 skips, 16% of the 870 cells. Bytes per row: the pilot's rows are 13% longer than #365's (223 against 197 bytes of plain text in Greek, English and Russian, measured on the 727 that ship), so about 390 bytes installed against 347; the drill rows were forecast at about 9.2 to 10.1 MB, hence the 11 MB budget (Decisions).
- 2026-11-26 (kyukhin, #371, the pilot review; Claude's read in a separate session, accepted by kyukhin): the 50 rows drawn for kyukhin from the pilot's strata and 15 of its skips, then every pilot row and skip. The pilot passes: 2 of the 50 were wrong (απασχολείτε, θα απελπίζομαι) and 2 weak; across all 731 rows about 15 were rewritten or skipped, and 13 skips were judged wrong (8 of them απλώνομαι's). Five table errors went to 0136's "Pilot tables". The error patterns went into both briefs, and a second round closed the pilot at 728 rows and 136 skips. kyukhin's ok on the pilot and its skip list, the 11 MB budget and the table fixes came before the bulk generation, which started the same day (stage 1, batch 4).
- 2026-11-27 (#371, as built): the generated data: 41 batches in three stages, plus fix and recovery batches; each row checked by a second Opus pass; 94.5% passed as written, 872 fixed, 20 rejected. `ell.tsv` 22,110 rows (351 Wiktionary, 21,759 generated: 17,321 new, 727 of them the pilot's; 21,749 ship, 2 stale); `ell-skipped.tsv` 6,440 cells (5,828 new, 25.3% of the 23,070 open cells; the three whose reason named a form of 0136's "Pilot tables" judged again on the new form); `ell-readings.tsv` 5,073 verdicts (3,726 ok, 1,347 no; 176 stale, none on a changed text). The coverage gate's scope is B1/B1 (`SCOPE`) and the pair gate is on (`PAIR_GATE`), both green. Pair rounds: 320 pairs checked (103 ok, 217 no), the last two on rows of the generated data written for another verb's cell (39: 35 ok, 4 no; 2: 1 ok, 1 no). κλίνω's simple imperative εσείς (open since its form became κλίνετε) and σταματάω's continuous imperative εσύ (which kept falling to other cells' sentences) each got a row of its own. The B1/B1 scope's 31,778 cells: Tatoeba 3,291, Wiktionary 319, generated 21,791, skipped 6,377, open 0; the 2.0 scope's 7,278: Tatoeba 2,150, Wiktionary 140, generated 4,439, skipped 549, open 0; all 56,738 cells: 25,807 with a sentence (Tatoeba 3,622, Wiktionary 364, generated 21,821). Drill rows 8.54 MB installed (budget 11 MB), 1.60 MB to download. The sample of 50 new rows (`--sample 50 --base 2e49c74`) is in `drill-examples-sample.md`, for kyukhin's review.
- 2026-11-27 (kyukhin, #371, the sample review; Claude's read in a separate session, accepted by kyukhin (2026-11-27)): of the 50 sampled rows 48 are ok and 2 are rewritten, keeping their ids (2000006416, ανησυχώ's να ανησυχήσουμε; 2000008495, απέχω's να απόσχεις); the 15 sampled skips are ok. The five table questions: παράγω's παραγάγετε and πετάω's πετάγονται `replace`; συνθέτω's passive becomes συντίθεμαι, the drill asking only its third persons; μελετάω's and προτιμάω's passive present αυτός and αυτοί ask μελετάται, μελετώνται, προτιμάται, προτιμώνται first; παρατάω's 18 passive skips stay (0136, "Pilot tables"). Two Russian translations are made closer (2000012629, 2000012920: «полдня» for "all afternoon"), and two skip reasons rewritten (παράγω's simple imperative εσείς, πλακώνω's continuous future passive εγώ). The six third-person cells of προτιμάω's passive and the six of συνθέτω's took generated rows, checked with the 4 edited rows by a fresh pass (9 ok, 7 fixed, 0 rejected). The sample is not drawn again: `drill-examples-sample.md` keeps what was read. A second review file went to kyukhin: the 20 rejected rows, 50 of the checker's fixes and 30 more skips of the continuous future and να. As built: `ell.tsv` 22,122 rows (21,771 generated: 17,333 new; 21,761 ship, 2 stale); `ell-skipped.tsv` 6,419 cells (5,809 new; 21 gone: the twelve cells that took rows, two of them προτιμάω's in the 2.0 scope, and συνθέτω's nine that left the drill); `ell-readings.tsv` unchanged (5,073). The B1/B1 scope's 31,769 cells: Tatoeba 3,291, Wiktionary 319, generated 21,803, skipped 6,356, open 0; the 2.0 scope's 7,278: Tatoeba 2,150, Wiktionary 140, generated 4,441, skipped 547, open 0; all 56,728 cells: 25,819 with a sentence (Tatoeba 3,622, Wiktionary 364, generated 21,833). No pair was left without a verdict. Drill rows 8.54 MB installed (budget 11 MB), 1.61 MB to download. CodeRabbit on #384: a data row's own `check` covers its pair only on its current text (`data_verdicts`), and the report's list-word share counts function words as allowed (Words). The `ell` asset is `ell-1ff2ee5bbb66` (0237).
- 2026-11-27 (#371, CodeRabbit on #384, on `9e52068`; the approach kyukhin's the same day): a verdict covered the Greek alone (Major), and a data row's own `check` passed for whatever text and translations the row held (Minor). Now both are bound to the Greek, English and Russian the pair ships with: `texts_sha256` in `ell-readings.tsv` (it replaces `text_sha256`) and in `ell.tsv` ("Verdicts tied to the text"); a stale one is reported and never used, and `--self-check` edits a checked row's text and, apart, its Russian, and each time its pair fails the gate. The hashes were recomputed from the current data (the migration above): none went stale, so no pair went back to the check. The report's list-word share also counts the forms of the row's own verb as allowed (Minor: ανακαινίσατε in ανακαινίζω's row); rows at 100%: 19,109 of 21,772 (17,476 before). μελετάω's passive present αυτοί, continuous future αυτός and continuous subjunctive αυτοί, skipped while they asked μελετιούνται or μελετιέται, took generated rows on μελετώνται and μελετάται, checked by a fresh pass (3 fixed). As built: `ell.tsv` 22,125 rows (21,774 generated: 17,336 new; 21,764 ship, 2 stale); `ell-skipped.tsv` 6,416 cells (5,807 new; 3 of #365's gone: μελετάω's present αυτοί and προτιμάω's present αυτός and αυτοί); `ell-readings.tsv` 5,073 verdicts. The B1/B1 scope's 31,769 cells: Tatoeba 3,291, Wiktionary 319, generated 21,806, skipped 6,353, open 0; the 2.0 scope's 7,278: Tatoeba 2,150, Wiktionary 140, generated 4,442, skipped 546, open 0; all 56,728 cells: 25,822 with a sentence (Tatoeba 3,622, Wiktionary 364, generated 21,836). No pair is without a verdict. Drill rows 8.54 MB installed (budget 11 MB), 1.60 MB to download. The `ell` asset is `ell-cffe13f0eb44` (0237).
- 2026-11-27 (#371, the 13 pairs of the 2.0 scope, rule 7; Claude's read in a separate session, accepted by kyukhin 2026-11-26): `ok` for έρχομαι's simple να passive εμείς, ανακατεύω's simple imperative εσείς, αρχίζω's present εμείς, γυρίζω's future εσύ, καθαρίζω's simple να εγώ, μαζεύω's aorist αυτοί, ξεχνάω's present εσύ, παρακαλώ's present εμείς, προσέχω's simple imperative εσείς, σβήνω's aorist αυτοί and τρέχω's simple να εσύ; `no` for κρίνω's simple να αυτός (the sentence reads as the continuous) and προτείνω's present εμείς (after αν, a dependent form). Both cells now show their own new rows.
- 2026-11-27 (kyukhin, #371, the second review; Claude's read in a separate session, accepted by kyukhin (2026-11-27)): the 20 rejected rows, 50 of the checker's fixes and 30 skips of the continuous future and να were read, and the data found shippable; 1 reject and 6 skips are overturned and 8 rows rewritten. The review named four patterns to read again across all rows, and a fresh pass read the 513 rows a text search found (520 lines, 7 rows under two patterns): 463 lines kept, 56 fixed (54 rows), 1 skipped. By pattern: a Russian aspect an earlier checker changed mechanically, 103 lines (10 fixed); μπορεί, μπορούν or μπορώ + the continuous να, 151 (17 fixed); σιγά σιγά or λίγο λίγο with the continuous future, 21 (11 fixed, 1 skipped); a first- or second-person passive with από + an agent, which Greek says with the active, 245 (18 fixed). A sense check of νοιάζομαι's 33 rows ("care about"; a one-off "look after" is φροντίζω or προσέχω): 16 ok, 17 fixed (12 rewritten in the caring sense, 4 for variety, 1 Russian). CodeRabbit on #384 (`8986bc0`, two Minor findings): αρέσω's continuous να εμείς was skipped for repeating a frame, which is no skip reason, and κοροϊδεύω's continuous imperative εσύ for having no natural order, while its neighbour's reason gives Κορόιδευε όσο θέλεις; both cells take rows. The review's rows and CodeRabbit's two, 17 checked by a fresh pass (13 ok, 4 fixed), went in last and win for a cell the pattern pass touched too (εξοπλίζω's continuous future εγώ, which it skipped, keeps the review's row): 7 rows rewritten in place, and 10 skipped cells take rows (κατοικώ's aorist αυτός and ασκώ's continuous future αυτός, rejected before; αρέσω's continuous να εσείς, διηγούμαι's continuous future passive εμείς, πικραίνω's and σερβίρω's continuous να passive εσείς, σχολιάζω's continuous να passive αυτός, χρεώνω's continuous future passive εμείς; CodeRabbit's two). In all 83 rows have a new text or translation (73 keep their ids, 10 are new), and 16 more carry the sense check's date; each has a new `texts_sha256`, no reading verdict named any of them, and each ships for its own cell alone. As built: `ell.tsv` 22,135 rows (21,784 generated: 17,346 new; 21,774 ship, 2 stale); `ell-skipped.tsv` 6,406 cells (5,797 new); `ell-readings.tsv` 5,073 verdicts. The B1/B1 scope's 31,769 cells: Tatoeba 3,291, Wiktionary 319, generated 21,816, skipped 6,343, open 0; the 2.0 scope's 7,278 as before; all 56,728 cells: 25,832 with a sentence (Tatoeba 3,622, Wiktionary 364, generated 21,846). No pair is without a verdict. Drill rows 8.54 MB installed (budget 11 MB), 1.61 MB to download. The `ell` asset is `ell-b5b2b8b8ff22` (0237).
- 2026-11-27 (#385; Draft, waiting for kyukhin's review): "Corpus sentences" drafted, measured on master `1c3fd58`, `ell-b5b2b8b8ff22` and the run of 2026-11-27 on BabyLM-ell `5a8f8df0fc19`.
  - The run judged 11,859 pairs in three rounds, with a separate pass on each `ok`, and filled 4,779 cells (4,712 that show a generated sentence, 67 skipped).
  - BabyLM's licence column is not the documents': 963 rows come from 77 books whose own licence is BY-NC-ND; the 893 paidika-paramythia.gr rows name living authors though BabyLM calls them public domain; 225 rows only allow copying.
  - 2,664 rows from documents with an allowed licence ship, 2,230 of them NonCommercial. The B1/B1 cells with a person's sentence go from 14.2% to 24.6%, and the drill rows from 8.54 to 8.81 MB installed (budget 11 MB) and from 1.61 to 1.68 MB to download.
  - Design: a fourth id range and a structured `author` field (format 4); a corpus row serves only its own cell without a verdict, so the pair gate passes unchanged; the generated rows it replaces stay as data; a byline with the work, collection, licence and "adapted"; one Credits line. Open questions 25 to 30.
- 2026-11-28: #385 approved by kyukhin, with his answers to Open questions 25 to 30, as recommended (Decisions).
  - Left out: paidika-paramythia.gr and the copy-only openbook.gr books. The licence check reads the 7 free-ebooks.gr book pages.
  - The CLARIN:EL corpora ship on their records' licences; a takedown request drops their rows.
  - A corpus row wins over a skip (45 cells, 46 in the run: αρέσω's continuous να εμείς has taken a generated row since, so 2,619 corpus rows replace generated ones).
  - No pair round for the corpus rows' other cells.
  - Design change (Open question 27): the provenance must not crowd the sentence. Of kyukhin's two options it stays small secondary type under the sentence and its translation, `ExampleSentenceView`'s byline line, rather than a ⓘ that opens it. It stays visible with no tap, keeps one VoiceOver element and one look for every source, avoids a second ⓘ beside the tense's, and scales with Dynamic Type. No layout change; a test at the largest text size.
  - kyukhin's sample: 50 corpus rows, the 45 corpus rows of skipped cells, and 30 of the 1,537 re-read rows.
  - The 1,537 generated rows of skipped cells that a re-read found natural (2,301 cells re-read; 1,628 rows written; a second pass passed 1,293, fixed 244, rejected 91) land in #385's PR as ordinary `ell.tsv` rows ("The re-read skips"). All are in the B1/B1 scope and hold their cells; at most 32 new pairs in 10 other cells get the pair check.
  - Measured with both: drill rows 9.42 MB installed (budget 11 MB) and 1.79 MB to download (from 8.54 and 1.61). The B1/B1 scope: Tatoeba 3,291, Wiktionary 319, corpus 2,657, generated 20,741, skipped 4,761, open 0. The share written by people in its 27,008 cells with a sentence goes from 14.2% to 23.2%. All cells: 27,414 with a sentence. `ell.tsv` 8.5 MB; `ell-skipped.tsv` 4,824 lines.
- 2026-11-28 (#385, as built):
  - The licence check read each document's statement where it is given: the 34 openbook.gr book pages, the 4 CLARIN:EL records (through the catalogue's API), the 23 Global Storybooks stories and their master index on GitHub, and Vikidia's licence (through its API; its pages are behind a bot check). The 7 free-ebooks.gr books, now on freebooks.gr, state no licence on their pages, and one openbook.gr book (4 rows) calls an unnamed Greek translation of the Brothers Grimm public domain: none of them ships. The versions found add CC BY-NC 3.0 and CC BY-NC-SA 3.0 (books of 2011 to 2013) to Credits' Licenses; CC BY 3.0 (Global Storybooks) and CC BY-SA 3.0 (Vikidia) are there already.
  - `ell-corpus.tsv`: 2,659 rows (2,230 NonCommercial, 850 adapted) from 1,316 documents of 62 works; `ell-corpus-documents.tsv` keeps each statement and address. Gate 4 leaves out one row whose original has an apostrophe for a comma. As built, its speaker tags are a name of one or two words before a colon, or Αφηγητής, and its look-alikes include ∆ and the digit 0 for Ο (Checks, 4).
  - The 1,537 re-read rows are `ell.tsv`'s 2,000,021,805 to 2,000,023,341. `ell-skipped.tsv` goes from 6,406 to 4,824 lines; the 764 other re-read cells keep their lines with the re-read's reason, 91 of them "rejected by the check" (the spec said "as they are").
  - `drill_examples.py --sample` takes `--corpus M` for the corpus part, and `--add-corpus` appends corpus rows; the sample is in `drill-examples-sample.md` (`--sample 30 --base 1c3fd58 --corpus 50`).
  - The re-read rows brought 4 new pairs in 4 cells beyond the B1/B1 scope, checked by a separate pass (`ell-readings.tsv`, checked_by "claude-opus-5-5 2026-11-28 (PM check)"): `ok` for γνωρίζω's simple να passive εμείς, λύνω's future passive αυτός and μετακομίζω's perfect εμείς; `no` for γνωρίζω's simple imperative passive εσείς («Όταν γνωριστείτε…» holds the dependent form), which stays without a sentence. No pair is without a verdict; open 0.
  - The B1/B1 scope's 31,769 cells: Tatoeba 3,291, Wiktionary 319, corpus 2,652, generated 20,746, skipped 4,761, open 0; people's sentences are 23.2% of its 27,008 cells with one (14.2% before). All cells: 27,417 with a sentence (Tatoeba 3,622, Wiktionary 364, corpus 2,659, generated 20,772). Waiting pairs: 858 in 540 cells that show a generated sentence or none (2,580 in 1,432 cells in all). The cells that change against the choice without corpus rows are exactly the corpus rows' 2,659 own cells; 2,592 generated rows leave the pack. The word examples keep their hash.
  - Drill rows 9,453,568 bytes installed (budget 11 MB), 1,793,760 to download. The `ell` asset is `ell-b2cfa5e98728` (0237; cut again after the review of #387, next line).
- 2026-11-28 (#385, the review of #387: kyukhin's two decisions and CodeRabbit's findings):
  - An excluded corpus row never leaves its cell empty. The 45 cells a corpus row fills get back their skip lines of `1c3fd58`, which count only while no sentence ships for the cell (`ell-skipped.tsv` 4,869 lines); gate 9 replaces the rule that removed them. With `NC_ALLOWED` off the build passes with 0 open cells: 2,185 cells show their generated rows again and the 45 are skipped (all 45 rows are NonCommercial). With no corpus row at all, no cell of the corpus rows is left without a sentence or a skip line.
  - The 23 Global Storybooks documents name their story first in `work`, the title read from the first line of each story at its `url` on 2026-11-28; 46 rows' bylines change.
  - Gate 4: a speaker tag's words are names (capitalised or in capitals), so a clause before a colon fails; two apostrophes used as quotation marks count as quotation marks, an elision apostrophe still as part of its word. All 2,659 rows pass as before.
  - The report counts a corpus row stored only for another cell as shipped; `corpus-ell-drill` credits only the licences of rows stored (unchanged as built); the unit test reads public domain by `PD_DIED_BY`; the code map says `--sample --corpus M`; 850 adapted rows, not 851.
  - The Greek pack is cut again: `ell-b2cfa5e98728`, 70,090,752 bytes installed and 13,689,712 to download; drill rows 9,453,568 installed (budget 11 MB), 1,793,760 to download. Only the 46 `author` fields differ from the cut before.
- 2026-11-28 (#385, the review round; Draft, waiting for kyukhin's review): a reviewer read kyukhin's sample (Claude's read in a separate session, accepted by kyukhin the same day). It passed A 43 of 50, B 44 of 46 and C 22 of 30, found no wrong form, and named six patterns. kyukhin's decisions (Decisions):
  - the drill asks the form the example shows (0132);
  - "The replacement rule": a corpus row replaces a generated one only when self-contained and at least as good, checked again by source;
  - "A passive in its own everyday sense", one rule for corpus and generated rows; the about 490 skip lines that cite a sense outside the gloss go to #388;
  - both final-ν spellings stay;
  - the review round in "How the data was made": the point fixes, a re-check of the 2,559 corpus rows and the 1,507 re-read rows the sample did not read, a fresh check of new Greek, then a second sample of 20 corpus rows and 30 re-read rows before the merge.

  Measured: 158 of the 27,417 cell rows show another form than their cell's first (corpus 85, Tatoeba 57, Wiktionary 11, generated 5), and every one resolves to exactly one form of its cell. The counts after the round are the PR's to fill in. Open questions 31 and 32, and 0132's 17.
- 2026-11-29 (#385, the review round; kyukhin's answers on the reviewer's read of the spec, Claude's read in a separate session, accepted by kyukhin; still Draft):
  - the shown form for every source, from the highlight; the distractors stay (0132). The 158 cells went to the reviewer as `shown-forms.tsv` (corpus 85, Tatoeba 57, Wiktionary 11, generated 5), and wrong table orders become #388's first fixes;
  - Open question 31: the second sample is drawn by risk. Corpus: 8 transcripts, 6 old literature, 6 of five words or fewer. Re-read: 20 left ok, 10 rewritten. The bar stays 19 of 20 and 28 of 30, a weak row counting against it. The verdict counts are shown beside the prediction. New switches `--by-risk` and `--round-base`;
  - Open question 32: a fresh check of every rewritten Greek row, C included, with the old skip reason. A failed rewrite goes back to the skip line, or to its original row when it was made only for a near repeat (kyukhin, 2026-11-26);
  - `--no-skipped` is confirmed;
  - text fixes:
    - the counts come from the files: 2,659 rows, 96 read by the sample, 2,559 by the batches, and 5 rows that share a sampled sentence, checked in an extra batch;
    - rule 5: a task line is a place to look, not a reason (example «Να αναπτύξετε ένα παράδειγμα.»), and the 121 task-line backs are judged again;
    - the reviewer's fixes carry `checked_by` "Claude's read in a separate session, accepted by kyukhin 2026-11-28", not "kyukhin 2026-11-28";
    - Out of scope gains the accent-exact match («Διάβασέ το»), which `shownForm` must follow if it changes.
- 2026-11-29 (#389, found in #385's review; approved by kyukhin the same day, Claude's read in a separate session accepted): the drill asks the form the cell's example shows, for every source, from the highlight; the pack and its format do not change. See 0132, "The form the example shows". Wrong table orders (άκουγε before άκου) are #388's.
- 2026-11-29 (#390, with #389's data task; Draft, waiting for kyukhin's review): "Simple and continuous cells spelt alike". On master 244 drill cells of 69 verbs share a spelling with their simple twin; a checker read every pair under the aspect rule (Claude's read in a separate session, 2026-11-29, on #385's pack, re-derived on master): the table is right but for πηγαίνω's 12 cells (0136), and 55 cells show a sentence of the wrong aspect or, for υπογράφω's aorist εσύ, υπόγραψες. Proposed: 49 Tatoeba `ok` lines become `no`, 6 generated rows take a `no` for their own cell, 55 new generated rows (14 of them after a fresh pass), the pair loop for the 31 cells that fall to another Tatoeba sentence, and a report section listing every such cell. The 2.0 backport (kyukhin, 2026-11-29) adapts the data files to 2.0's columns and keeps master's ids; 2.0 shows 93 more overlap cells with sentences master rejected. Open questions 19 to 24.
- 2026-11-29 (kyukhin, #390, Open questions 19 to 24 answered with Claude's reviewer's read in a separate session, which kyukhin accepted): twin cells defined (the other aspect of the same tense, the imperfect and the aorist included: 321 pairs of 642 cells after 0136's fix); ακούω's and γελάω's continuous imperative εσύ are rejected too (57 cells: 51 Tatoeba, 6 generated) and περιμένω's continuous future αυτοί takes the reviewer's sentence; the fresh pass passed all 17 of its rows (4 with translations added). Every aspect verdict is recorded with the reason `aspect` (about 565 pairs), and the aspect gate fails a twin cell whose sentence has none. In a twin cell a checked row written for it comes before Tatoeba, after Choice 2, so σταματάω's and ξυπνάω's asked short forms stay: all 57 cells show their new rows, 33 cells change against Tatoeba first, μετράω's simple imperative among them. On 2.0: 54 `no` lines and 54 rows, the twin rule, master's 93 `no` verdicts with a verdict for every new pair; χωράω's noun sentences stay for 2.1, as 2.0's test allows skips only inside its scope.
- 2026-11-29 (kyukhin, #390): approved, with Open questions 19 to 24 as recommended (the twin rule after Choice 2; χωράω's two 2.0 sentences stay for 2.1). As built (Claude's dev, same day): `ell.tsv` gains 57 generated rows (2000023342 to 2000023398: 40 as the writer wrote them, 17 after the fresh pass; 2000021805 to 2000023341 are #385's); `ell-readings.tsv` 5,073 → 5,579 lines: 58 `no` (51 Tatoeba `ok` lines turned `no`, 7 new lines: 6 for generated rows' own cells and κρίνω's continuous να εμείς showing the new row 2000023363, read `no` by Claude's checker in a separate context; υπογράφω's reads `form:`), 575 `ok` aspect lines (76 turned from earlier `ok` lines, 499 new, among them the 57 rows' own and μετράω's 2000001203). `build_examples.py` gains `twin_pairs`, the twin order of `cell_order`, `aspect_verdicts`, `unread_twin_pairs`, the gate, the report section (321 pairs of 642 cells, 72 verbs: a one-word verb 144, one imperative for both aspects 76, a present form under a `keep` row 12, an imperfect spelt as the aorist 89; 565 twin cells with a sentence) and 10 `--self-check` cases; `drill_examples.py --pairs` also lists the twin cells' pairs without an aspect verdict (column `needs`). The twin rule changes 33 cells against Tatoeba first (32 take their new row, μετράω's simple imperative εσύ its row 2000001203). No deviation from the spec.
- 2026-11-30 (#385, as built; the review round's data, by kyukhin's decisions of 2026-11-26 to 2026-11-30): rebased on master `9473f5e` (#389, #390). 0132 keeps master's "The form the example shows (#389)" and only #385's corpus byline; the re-read rows keep 2000021805 to 2000023341, #390's rows are 2000023342 to 2000023398. The round applied ("How the data was made", 4): `ell-corpus.tsv` 2,659 → 1,840 rows (819 back, 38 with new translations), its documents 1,316 → 1,009; the re-read rows 1,537 → 1,452 (329 with new Greek, 55 with new translations, 85 back to their skip lines); `ell-readings.tsv` 5,583 → 5,630 lines: 45 aspect lines for #385's rows in twin cells, and the two pairs the first rebuild listed, read by the reviewer, who also wrote C7's translations and B7's English and looked at 20 of the 810 corpus backs: all right, so the strictness stands ("How the data was made", 5). The second sample (`--round-base 4009d43`; Claude's read in a separate session, accepted by kyukhin): corpus rows 19 of 20, accepted with no further sample; re-read rows 26 of 30, below the bar (continuous να 13 of 13, its 621 rows accepted; continuous future 13 of 17). Its five changes leave 1,839 corpus rows and 1,448 re-read rows, `ell-skipped.tsv` 4,958 lines. Every gate passes, open 0. The Greek pack is cut again: `ell-23ce0e1c3717`, 69,996,544 bytes installed and 13,676,712 to download, release `packs-20261218` (0237); drill rows 9,363,456 installed and 1,773,472 to download (budget 11 MB). `drill_examples.py` gains `--by-risk`, `--round-base` and `--no-skipped` (Tools), with six `--self-check` cases; after QA, its old-literature group is Πηνελόπη Δέλτα's works under any licence, not the public-domain documents, which had missed «Στα μυστικά του βάλτου» (86 of its rows ship). #385's Open questions 19 to 26 become 25 to 32, after #390's 19 to 24; the report's count of cells that show another form is dropped; cutting speech tags goes to a later round (Out of scope). kyukhin holds PR #387 until #395: the pass over the 827 continuous-future re-read rows, keep or restore the skip, and a sample of 20 of them (bar 18 of 20, none wrong) with 6 corpus rows of «Στα μυστικά του βάλτου» drawn by the fixed `--by-risk`.
- 2026-12-02 (#395, as built; kyukhin's decision of 2026-11-30): the pass over the re-read rows in the continuous future ("How the data was made", 6). A model in a fresh context read 810 of the 827 (the second sample had read 17): keep 727, skip 83 (10.2%, the reviewer's estimate 10% to 30%). `ell.tsv` 23,640 → 23,557 rows, the re-read rows 1,448 → 1,365 (740 in the continuous future), `ell-skipped.tsv` 4,958 → 5,041 lines with the checker's reasons; no line of `ell-readings.tsv` named the 83 rows. Every gate and `--self-check` passes, open 0; cells with a sentence 27,325 → 27,242. The Greek pack is cut again: `ell-134454294081`, 69,967,872 bytes installed and 13,651,708 to download; drill rows 9,330,688 installed and 1,762,072 to download (budget 11 MB). The review round's "Draft" markers become "approved by kyukhin on 2026-11-30". The sample (20 of the 727 kept rows and 6 rows of «Στα μυστικά του βάλτου», at random with seed 20261202) is drawn by a script outside the repository, not by `--by-risk` as point 5 had it: no `--sample` group is one tense or one book.
- 2026-12-04 (#395, kyukhin's sample of 2026-12-03, accepted by kyukhin): 19 of the 20 kept rows fine, 1 weak, none wrong; the 6 corpus rows stay. The weak row's skip (2000023017, στύβω · futureContinuous.active · 3pl) returns word for word as it was: keep 726, skip 84 (10.4%) of the 810. `ell.tsv` 23,557 → 23,556 rows, the re-read rows 1,365 → 1,364 (739 in the continuous future), `ell-skipped.tsv` 5,041 → 5,042 lines; cells with a sentence 27,242 → 27,241. Every gate and `--self-check` pass, open 0. The Greek pack is cut again: `ell-2311de5b741c`, 69,967,872 bytes installed and 13,666,620 to download, replacing `ell-134454294081`; drill rows 9,330,688 installed and 1,767,808 to download (budget 11 MB).
- 2026-12-04 (kyukhin, #385): a CC licence stated without a version keeps the version by publication date, as built; CodeRabbit's finding on it was considered (Decisions).
- 2026-12-06 (#417, approved by kyukhin on 2026-12-06): on a Definition screen, the examples follow the learned language (kyukhin, 2026-12-05). kyukhin approved this part on 2026-12-06 and answered Open questions 33 to 35 as recommended. Greek sentences come from the examples of the headword's translations, with no data change. A word without a sentence in the learned language shows no Examples section. The translation is smaller everywhere. Behaviour and Design gain "Examples in the learned language":
  - The example language comes from the entry's two languages and the learned languages.
  - An English headword gets the examples of its Greek translations, kept when their English translation holds the headword. #417 changes no data (Open question 33).
  - A sentence in the UI language gets a translation in the entry's other language.
  - The screen shows no sentences of another language in place of missing ones (Open question 34).
  - The translation line is smaller (Open question 35).

  Decisions, the code map, a ticket row (M, 2), Test plan rows and Open questions 33 to 35 change too. Learning's sheet keeps the via, and 0131 does not change. The full build of 2026-12-02 gives these counts:
  - B: 2,674 / 1,455 of the 6,948 list words of En–El.
  - A: 2,094 / 504 of the 7,496 English words with examples.
  - wait: 5 Greek sentences of περιμένω.
- 2026-12-06 (#417, as built): the code follows Design, with these details. `translationDefinitions` reads a pair's dictionaries as 0131's `meanings` does, so an import that records both languages counts too. `headwordForms` reads the forms tables of every installed file and adds the link pages (`form_link`), as the build keys a token; English asks `morphy_lemma` only for the rule bases of the tokens that could give the word. `ExampleLinks.words(in:)` is the token rule as written, and `Gloss.isHeader` and `isExample` are no longer private. The UI test reads `example_1`'s label: an example is one VoiceOver element, so XCUITest sees no `example_sentence_1`. `GreekLocalizationTests.testExamplesInGreek` learns Greek, as a Greek UI with nothing learned shows γράφω's English examples. As built, wait with Greek learned shows Behaviour's 5 sentences, and pull shows none.
- 2026-12-06 (#417, CodeRabbit on PR #421): `translationWords` drops nested parentheses whole, innermost first, so σπίτι of "σπίτι (κτίριο (κατοικία) συνήθως)" stays. Learning a language from the Definition screen (Learn or Practise, then Yes) loads the examples again for the same UI language, so the screen does not keep examples in the old example language until it reopens.
- 2026-12-08 (#388, Draft, waiting for kyukhin's review): "Passive skips read again" in Behaviour and Design. Decisions, the tickets (PR A and PR B), the Test plan and Open questions 36 to 40 gain #388's parts. Measured on master `51f11e9` and `ell-e1bbbc5e07b3`:
  - The issue's search finds 495 of the 5,042 skip lines: 383 passive, 111 active, 1 stale.
  - A wider search finds 830 lines, 660 of them passive. The candidates are 3,482 passive lines of 368 verbs.
  - The selection is a classifier pass and the wider search, checked for false positives and false negatives.
  - The re-read follows #385's re-read with the passive rule. Then come a fix round and a second checker pass as #395's. The sample has 20 rows and 10 kept skips, with the bar 18 of 20 fine and none wrong.
  - The table order (0136) gives 69 drill cells a new first form. 14 generated rows that show the old form get new rows (Open question 37).
  - The release placeholder is `packs-20261222`. No build, tool or app code changes.
- 2026-12-09 (#388): kyukhin approved this part with the reviewer's edits (Claude's read in a separate session, accepted by kyukhin). The edits:
  - PR A: three more cells (44 `first` rows in 37 cells, `forms-fixes.tsv` 262 to 306, 76 drill cells with a new first form). 21 rows change one word, and the four αναζητάω skips get a new reason. The glosses of παρακαλώ and σχεδιάζω change (0130).
  - PR B: the writer's brief gains `CHECK-CF.md`, the frame point, the verb's own passive sense and the end of "one verb, one sense". The slang rule gains a bodily function and the rule "a Greek adult hears the slang or sexual sense first".
  - The sample shows each row's gloss and sense, with a verb list read in full. Above 30% `skip` in the second pass, no sample is drawn.
  - The check of missed lines: zero findings in 50 lines bound the miss rate only to about 6%. The selection does not claim to find every line.
  - kyukhin resolved Open questions 36 to 40.
- 2026-12-09 (#388, PR A, as built): the 21 rows of "The table-order cells" have the reviewer's texts, taken word for word from the answer by a script, which also checked that each text changes one word. Their translations and `model` do not change, and `--add` is not used: the rows keep their ids. The 4 αναζητάω skip lines have the reviewer's reason, with θα or να and αναζητείται or αναζητούνται. The first rebuild failed the pair gate on one pair: κλέβω's aorist passive αυτός with Tatoeba 12057991 «Τ' αμάξι μας κλάπηκε.», which Choice 2 puts before 7798618 «Το κινητό του κλέφτηκε.» now that κλάπηκε is the first form. The Tatoeba check (`claude-opus-5-5` in a fresh context) gave it `ok`. That is one deviation: the spec said both of κλέβω's Tatoeba cells keep their sentences. `ell-readings.tsv` 5,630 → 5,631 lines. The 'no' verdict on περιμένω's continuous να αυτοί with 2000000166 is stale now, as it was given on the old text, and it is never used: stale verdicts 2 → 3. The drill's data date (`libredict-drill-ell`'s version) becomes 2026-12-09. As built: 27,241 cell rows, the B1/B1 scope 31,769 cells (with a sentence 26,833, skipped 4,936, open 0), drill rows 9.33 MB installed, every gate passes, `--pairs` lists 0. Against `ell-e1bbbc5e07b3`, 22 cells change their sentence (21 texts and κλέβω's αυτός). The pack is `ell-9d7a57b084ef` (0237).
- 2026-12-10 (#388 PR B, the selection, as built): the wider search found 12 lines that say Greek uses the active with the same meaning (κερνάω). The classifier called them `other`, so the selection leaves them out, and no writer reads them for `not-sense`.
- 2026-12-10 (#388 PR B, the selection, as built): the reviewer's 50 lines held 3 that cite a sense. So the classifier read the 2,688 unselected lines again with their wordings. It called 662 lines `sense`, and a precision pass in a fresh context kept 100 of them. These 100 lines joined the selection, which now holds 894 lines.
- 2026-12-10 (#388 PR B, the re-read, as built): 894 lines of 136 verbs in 11 batches. Each batch holds 76 to 100 cells and whole verbs. Smaller batches than Design's 300 keep a batch in one model context. Batch 11 holds the 100 lines of the second read. Its rows file also holds the rows that earlier writers wrote for 9 of its verbs, so each verb keeps one sense.
  - The writers wrote 291 rows, kept 439 skips and returned 164 lines as `not-sense`. Of the 164, 69 come from the classifier alone and 61 from the second read. 23 come from both the search and the classifier, and 11 from the search alone. These are the selection's false positives, and their lines do not change.
  - The checkers gave the rows 277 `ok`, 10 `fix` and 4 `reject`, and the kept skips 418 `ok` and 21 `write`. In the fix round the 10 fixed rows, 20 new rows and 1 kept skip were all `ok`.
  - The second pass read 307 rows: 269 `keep` and 38 `skip` (12.4%, within 10% to 30%).
  - After the review of 2026-12-11, `ell.tsv` gains 237 rows of 42 verbs, with ids from 2000023399 to 2000023667. `ell-skipped.tsv` goes from 5,042 to 4,805 lines. 419 kept skips get the writer's reason, and 38 lines get the second pass's reason. 32 lines get the reviewer's reason, and 4 get the checker's reason for the reject of their row. Each line gets the `checked_by` of its last checker or of the reviewer. No new row is in a twin cell, so `ell-readings.tsv` gains no aspect line.
  - The data step ran after PR A's merge, on master `3e25ae1` and its tables. The ids and the outcomes are the same as in a dry run before the merge.
  - As built after the review: 27,478 cell rows. The B1/B1 scope has 31,769 cells: 27,070 with a sentence, 4,699 skipped, 0 open. The drill rows take 9.43 MB installed. Every gate passes, with 0 unchecked pairs and 0 unread twin pairs. `--pairs` lists 0 pairs, and both `--self-check`s pass. The stale verdicts stay at 3, as after PR A.
  - The sample has the sha256 of `ell.tsv` as its seed: `aaa1c373d0f2…`. The reviewer read it on 2026-12-11. The pack is `ell-bf75411c6306` (0237).
- 2026-12-10 (#388 PR B, the models, as built): the two classifier reads ran on `claude-sonnet-5-5`. The 50-line review, the precision pass, the writers, the checkers, the fix round and the second pass ran on `claude-opus-5-5`. Only the writers' and checkers' model ids go into `model` and `checked_by`.
- 2026-12-11 (#388 PR B, the sample, as read): the reviewer's answer is Claude's read in a separate session, accepted by kyukhin. As drawn, the sample fails the bar with 17 rows fine, 2 weak and 1 wrong. The reviewer read all 269 new rows and the list of 48 verbs, so no second sample follows. kyukhin gives the final ok.
  - 32 rows go back to skips with the reviewer's reasons, word for word. Whole verbs: παίρνω 10, φτιάχνω 6, ενεργώ 4, φυτεύω 3 and πίνω 1. Single rows: δοκιμάζω 5, προσέχω 2 and πετιέμαι 1.
  - Each of these lines has its cell's θα or να and its cell's form, as the αναζητάω skips have. An alternative with the same subject takes the cell's tense and person from the forms tables. The `checked_by` is "Claude's read in a separate session, accepted by kyukhin 2026-12-11", as for #395's second sample.
  - Row 2000023621 (τονίζω) gets the reviewer's text «Στα μαθήματα κολύμβησης θα τονίζονται πάντα οι κανόνες ασφάλειας.». Its translations stay, and the form, pair and aspect gates pass on it.
  - The result is 237 new rows of 42 verbs. δοκιμάζω keeps 4 rows (an athlete or an artist about their work), and προσέχω keeps 6 (health).
  - Slang passed under another label. For πίνω, φυτεύω and φτιάχνω the old reason said slang, but the writer called the sense colloquial, and both checks passed it. The rule for later rounds: "If the old reason calls the sense slang, keep the skip."
  - The rule "one sense per verb" was not kept. ρίχνω and στρώνω have three senses, and διαλύω and καταστρέφομαι have two. The reviewer accepts them, because the senses are close and each translation shows its sense.
  - The reviewer never met the personal passive παίρνομαι από κάτω. An idiom ships only when the reviewer knows it. ψάχνομαι and χαλιέμαι stay as adult colloquial speech, the closest to the line of Open question 40.
  - The reviewer did not check the Russian outside the 20 sample rows or the forms and gates. The reviewer also did not read the 164 `not-sense` lines or the 409 kept skips outside the sample.
  - `Scripts/reports/drill-examples-sample.md` keeps the 20 rows as drawn. It also holds what the reviewer read (CodeRabbit on #434). That is each row's gloss and sense, the 10 kept skips with the seed, and the list of verbs.
  - λύνω's 4 present passive lines rested on the gloss only. They get the first checker's reason for the reject of their row, word for word, and keep its `checked_by` (CodeRabbit on #434). The reason rests on rule 5, and it names no Greek for what Greek says instead.
  - As built: 27,478 cell rows and 9.43 MB of drill rows. Every gate passes, with 0 unchecked pairs and 0 unread twin pairs. The pack is `ell-bf75411c6306` (0237).
- 2026-12-20 (#422, CodeRabbit on PR #421): a failed examples reload clears the examples of the old language. An older load never replaces a newer one. Practise reloads after a failed refresh, as Learn does.
- 2026-12-27 (#443): Out of scope points to 0408 for a sentence spoken aloud (Dictation).
