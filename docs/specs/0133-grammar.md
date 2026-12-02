# Grammar reference

> Status: Implemented, with a revision for epic #292 (#295: the Grammar section on Greek's tab, with Conjugation; #297: the Grammar list), approved by kyukhin on 2026-11-10 and built (PRs #303, #304, #305); the rest approved by kyukhin on 2026-11-04; έρχομαι in the imperative topic (#362) approved by kyukhin on 2026-11-23; the longer Irregular aorists list (#363) approved by kyukhin on 2026-11-24; three passive-only verbs moved from P2 to P1 (#371) approved by kyukhin on 2026-11-25; the longer topics (#348) and the four cases (#354) of epic #345 approved by kyukhin on 2026-12-01; the four cases merged into Articles and gender (#354) approved by kyukhin on 2026-12-02, with Open questions 12–14 resolved · Epic: #133, #345 · Tickets: #171, #172, #173, #174; #295, #297; #362; #363; #371; #348, #354 · Updated: 2026-12-19

Read [0000-overview.md](0000-overview.md), [0129-dictionary-file.md](0129-dictionary-file.md) and [0136-word-forms.md](0136-word-forms.md) (the Greek paradigms, `ParadigmLayout`, `InflectionTable`) first. Then the specs this epic builds on, approved by kyukhin on 2026-11-04. 0237 and 0130 are on master; 0131 comes with PR #235 and 0132 with PR #247, which merge before this spec: [0237-downloads.md](0237-downloads.md) (#237: every language's data comes in its pack), [0130-word-lists.md](0130-word-lists.md) (E3: learned languages, the Greek lists, `entry(for:sourceOrder:)`), [0131-learning.md](0131-learning.md) (E4: the Learn home, "Learn %@?", the run views) and [0132-conjugation-drill.md](0132-conjugation-drill.md) (E5: `ConjugationTense`, the drill, Practise on Definition). No number in this spec is measured: the content does not exist yet. Sizes are estimates, checked by the build.

## Why

Learners of Greek meet the grammar on every screen: an aorist in the drill (E5), a table on the Definition screen (#144), an article in a list word (E3). The app shows forms but never says why έγραψα has an ε, or why σπίτι takes το. A short note per topic, at the moment the learner meets it, closes that gap: in English, and in Russian for Greek via Russian (0131). 2.0.0 shipped the 17 A1 topics of the ΚΕΓ syllabus. Epic #345, grammar in every learner's language, ships in 2.2.0 (kyukhin, 2026-12-01): first the topics get about 20% longer, mostly more examples (#348), and Articles and gender also teaches the four cases, in one A1 topic (#354; kyukhin, 2026-12-02); then Greek via Spanish and via Arabic (#349, #350), Greek A2–B1 (#175) and English grammar (#176), on the same format. Greek is the first language with grammar; the format, the build and the reader take the next one without rework (0000, Why).

## Behaviour

### Where grammar appears

| Place | What the user sees | Ticket |
|---|---|---|
| Learn tab | On a pair tab, a **Grammar** section after Trainers (0131, #295): a row "Topics · 17" when the tab's language has topics (Greek, with the Greek pack installed), which opens the Grammar screen, and for Greek E5's "Conjugation · A1" row (0132), moved here from Trainers. The section is hidden when the language has neither | #172, #295 |
| Definition | A **Grammar** section under the inflection table and E5's Practise button, one row per linked topic, for a headword of a Greek → English dictionary (El–En · FD, El–En · WN) | #174 |
| Conjugation drill | A **Rule** button in the feedback bar after each answer, when the question's tense has a topic. It opens that topic over the run | #174 |

### Grammar screen (#172)

- Title "Grammar".
- **The explanation language is the via language** of the language taught (0131, "Languages and pairs"; kyukhin, 2026-11-04): a topic shows its text in Greek's via, or in Greek's default via when Greek is not learned (a topic opened from Definition). 2.0 has two Greek pairs, Greek via English and the limited Greek via Russian (kyukhin, 2026-11-04), and every topic has an English and a Russian text. So Greek via English reads English, Greek via Russian reads Russian, and a Russian UI that has not chosen Greek yet reads Russian (its default pair), whatever else the screen is in.
- **A via language without texts** (a later pair whose via has no texts yet) shows the English texts, with a line on top: "Topics are explained in English." The rest of the screen (headings, buttons, Practise) is in the UI language, as always. A topic with a text in the via shows it without the line. The topic screen shows the same line above its title whenever its own text is the English fallback, however it opens, so a topic opened straight from Definition or the drill's Rule sheet, without the Grammar screen, says it too. In 2.0 the line never shows.
- **Levels** (#297, kyukhin 2026-11-10). While only one level has topics, as in 2.0 (A1):
  - no level header; a subtitle under the title gives the count and the level, "17 topics · A1" ("Α1" in a Greek UI, E3's level names). The count is the installed Greek pack's; #354 keeps it at 17, since The four cases is part of Articles (kyukhin, 2026-12-02);
  - the topics in their order (Content, below);
  - then, in a section of its own, one row "A2 · Coming soon" for the next level, in the secondary colour. It is text, not a button: a tap does nothing and VoiceOver reads "A2, Coming soon" without a button trait. After C2 there is no such row.
  With two or more levels (A2 in a later release) each level gets its header again, lowest first, the subtitle reads "40 topics", and the "Coming soon" row goes.
- Each row is the topic's title in the explanation language. A tap opens the topic.

### Topic screen (#172)

Top to bottom:

1. **Title** and level: "The aorist of regular verbs and the augment", "A1".
2. **Rule**: the explanation, at most 145 words (#348; 120 before), with Greek words in the text.
3. **Table**: one to three tables. Verb and noun tables are built from the word-form data, the same data as the Definition tables (#144): a grid of persons (or cases) by one to three model words, for one tense (Design, "Forms tables"). Tables of articles, pronouns, numbers and letters are written in the topic.
4. **Examples** (heading in the UI language): 5 to 7 Greek sentences (#348; 3 to 5 before), each with its translation in the explanation language (English or Russian in 2.0) under it.
5. **Watch out** (heading in the UI language): 1 or 2 typical mistakes. The Russian texts name the mistakes typical of Russian speakers (Content).
6. **Practise · Aorist**: for a topic about verb tenses, a button that starts the conjugation drill for those tenses (Practise, below).
7. **Words** (heading in the UI language): the topic's words, each with its short meaning in the pair's meanings language (0131: English for both Greek pairs). A tap opens the word's Definition: its entry in the first Greek dictionary of Dictionary Order, enabled ones first, as E3 opens list words.
8. **Related topics** (heading in the UI language): a tap opens the topic.

- The toolbar has the Reading Mode toggle, as Search and Definition do (#5): the screen stays awake while it is on.
- On iPad and in landscape the content column is at most 700 pt wide and centred. Text wraps at every Dynamic Type size; tables use the Definition tables' fallbacks (bands, then one block per column, #144), so the screen never scrolls sideways.
- **Arabic**: the screen mirrors (headings, buttons and link rows), but the topic's English or Russian content (title, rule, tables, examples, Watch out) is laid out left to right, as a text with Greek words.
- **VoiceOver**: headings are headers; Greek words and sentences are spoken with the Greek voice, inside the English text too; each table cell reads "column, row, form" as on the Definition screen; an example reads the Greek sentence, then its translation.

### Practise (#172)

- "Practise" on a topic runs E5's drill **for the topic's tenses** (kyukhin's #172 wording: "opens the conjugation drill for that tense"):
  - 15 questions, E5's session rules (due cards first, then new verb–tense pairs, weaker tenses more often, a wrong answer once more at the end), limited to the topic's tenses in each verb's main voice;
  - the verbs of the checked Greek lists, as the drill takes them; with no Greek list checked, Greek A1's verbs (Open question 1);
  - the tenses up to E5's "Tenses up to" level, raised to the first level that has one of the topic's tenses (every A1 topic's tense is A1, so 2.0 never raises it).
- Cards, the answer log, the daily goal and the summary are E5's. Nothing new is stored.
- When Greek is not a learned language (a topic opened from Definition), Practise first asks E4's "Learn Greek via English?" (Greek's default pair; "Learn Greek via Russian?" with its warning in a Russian UI). Yes adds the pair and starts the drill; No cancels it, as E5's Practise on Definition does (kyukhin, 2026-11-04, 0132).
- A topic opened from the drill's Rule button has no Practise.

### Links from the Definition screen (#174)

The Grammar section lists the topics that apply to the entry, in topic order:

| Entry | Topics |
|---|---|
| γράφω | Present tense: first conjugation · The aorist of regular verbs · The future with θα · να + the simple form · The imperative |
| αγαπάω, μπορώ | Present tense: second conjugation, then the same four |
| πηγαίνω | Present tense: first conjugation · Irregular aorists · the future, να and the imperative. πάω shows πηγαίνω's table (#144), so it gets the same, plus any topic that lists πάω |
| έχω | είμαι and έχω · the future · να (and the imperative only if its table has one; έχω has no aorist) |
| έρχομαι | Irregular aorists · The imperative (both list it; the imperative since #362). Verbs with passive forms only get no class topic in 2.0: the deponent topic is A2 (#175) |
| μαθαίνω, γίνομαι (#363) | μαθαίνω gets πηγαίνω's topics, so no regular aorist; γίνομαι gets Irregular aorists. The topic lists both since #363 ("Irregular aorists (#363)") |
| σπίτι, Αθήνα | Articles, gender and cases (Articles and gender with the four cases, #354) · Noun endings |
| καλός (adjective) | Adjective agreement |
| σε, εγώ, δεν | The topic that lists them (σε + article; personal pronouns; negation) |

The rules:
1. **By word.** A topic links every word it lists: the entry's headword, or the lemma of the table the entry shows (πάω → πηγαίνω).
2. **By class.** A topic can apply to a class of words, taken from the entry's table:
   - `verb`: a verb whose main voice is active;
   - `verb.conj1`: such a verb whose present εγώ ends in an unaccented -ω (γράφω, ακούω, λέω);
   - `verb.conj2`: one whose present εγώ ends in -άω or an accented -ώ (αγαπάω, μπορώ, οδηγώ);
   - `verb.passive`: a verb with passive forms only (έρχομαι). No 2.0 topic uses it;
   - `noun`: a noun or a proper noun; `adj`: an adjective.
   Without a table, an entry whose part of speech says noun or adjective (#144's label map) is `noun` or `adj`; a verb without a table has no class.
3. **Tenses.** A topic about tenses applies to a verb by class only when the verb's table has one of those tenses (E5's `ConjugationTense.forms`, with E5's θα / να fallback): έχω gets no aorist topic.
4. **A listed word wins its tenses.** When a topic lists the word, class topics about the same tenses are dropped: πηγαίνω gets Irregular aorists, not the regular one; έχω gets "είμαι and έχω", not the first conjugation; ζω (a monosyllable, so `verb.conj1` by the ending) is listed in the second conjugation's words and gets that one.
   Without a table, a word a topic lists gets no class from its part of speech: FreeDict calls εγώ, θα and σου nouns, so they get only the topic that lists them.
5. The rows are in level order, then topic order. A tap pushes the topic in the same tab.

### Rule in the drill (#174)

- After each answer, the feedback bar shows **Rule** next to Continue when the question has a topic: the topic of the question's tense that the rules above give for the drilled verb, in the voice asked. Aorist of γράφω → the regular aorist; of πηγαίνω → irregular aorists; present of αγαπάω → the second conjugation. Since #363 the aorist of every verb in "Irregular aorists (#363)" opens irregular aorists (μαθαίνω, έμαθα), and the same list gives the drill's "irregular" note (0132).
- No button for tenses without a 2.0 topic (the imperfect, the continuous future and subjunctive, the perfect tenses). A passive facet gets Rule only for a verb with passive forms only, and only from a topic that lists it, never from a class topic (kyukhin, 2026-11-08): the aorist of έρχομαι (ήρθα) → irregular aorists; θυμάμαι, which no topic lists, has none; its imperative (έλα, ελάτε) → the imperative, which lists έρχομαι in `words` since #362 (kyukhin, 2026-11-21; έλα / ελάτε confirmed 2026-11-23), so the question shows Rule. Other passive-only verbs wait for the A2 deponent topic (#175). The passive of a verb with both voices (γράφομαι) has none: its topics teach the active forms.
- Rule opens the topic in a sheet over the run, with Done. In the sheet, words and related topics open inside the sheet; there is no Practise, on the topic or on a Definition opened from it. Done returns to the same answer's feedback.
- It sits after the answer, so it never helps answer the question and does not count in the answer's time (`duration_ms`).

### Content (#173)

17 topics. #354 teaches the four cases inside Articles and gender, not in a topic of their own (kyukhin, 2026-12-02): one topic, `ell-articles`, second, so the ids and orders are 2.0.0's. Ids, order, tenses and classes are fixed here, since #174's links depend on them. Titles, model words and the words lists are #173's first draft (#354's for the merged `ell-articles`) and change in review; the build checks every word (Design).

| Ord | Id | Working title | Table | Tenses | Classes | Words (draft) | Related |
|---|---|---|---|---|---|---|---|
| 1 | `ell-alphabet` | The alphabet, the stress mark and the diaeresis | Written: letter, name, sound | | | | `ell-articles` |
| 2 | `ell-articles` | Articles, gender and cases (#354; Articles and gender before) | Written: ο, η, το in the four cases, singular and plural; ένας, μία, ένα by case. Forms: φίλος in the four cases, singular and plural | | `noun` | ο, το, ένας, φίλος | `ell-noun-endings`, `ell-se-prepositions`, `ell-possessives` |
| 3 | `ell-noun-endings` | Noun endings: nominative and accusative | Forms: δρόμος, γυναίκα, σπίτι | | `noun` | | `ell-articles`, `ell-adjectives` |
| 4 | `ell-adjectives` | Adjective agreement | Forms: καλός by gender | | `adj` | | `ell-noun-endings` |
| 5 | `ell-pronouns` | Personal pronouns, strong and weak | Written | | | εγώ, εσύ, αυτός, εμείς, εσείς, αυτοί | `ell-possessives` |
| 6 | `ell-possessives` | Possessives | Written | | | μου, σου, δικός | `ell-pronouns` |
| 7 | `ell-eimai-echo` | είμαι and έχω | Forms: είμαι, έχω · present | `present` | | είμαι, έχω | `ell-present-1`, `ell-future` |
| 8 | `ell-present-1` | Present tense: first conjugation | Forms: γράφω, δουλεύω · present | `present` | `verb.conj1` | γράφω, δουλεύω | `ell-present-2`, `ell-negation-questions` |
| 9 | `ell-present-2` | Present tense: second conjugation | Forms: αγαπάω, μπορώ · present | `present` | `verb.conj2` | αγαπάω, μιλάω, μπορώ, ζω | `ell-present-1` |
| 10 | `ell-negation-questions` | Negation and question words | Written | | | δεν, μην, όχι, τι, ποιος, πού, πότε, πώς, γιατί | `ell-present-1` |
| 11 | `ell-se-prepositions` | σε + article and basic prepositions | Written: σε + τον → στον … | | | σε, από, με, για | `ell-articles` |
| 12 | `ell-numbers-time` | Numbers, time and dates | Written | | | ένας, δύο, τρία, ώρα | `ell-articles` |
| 13 | `ell-aorist-regular` | The aorist of regular verbs and the augment | Forms: γράφω, διαβάζω, αγοράζω · aorist | `aorist` | `verb` | | `ell-aorist-irregular`, `ell-future` |
| 14 | `ell-aorist-irregular` | Irregular aorists | Forms: πηγαίνω, βλέπω, λέω · aorist | `aorist` | | πηγαίνω, βλέπω, λέω, τρώω, πίνω, έρχομαι, βγαίνω, μπαίνω, παίρνω, βρίσκω; since #363 every irregular aorist of the Greek lists ("Irregular aorists (#363)") | `ell-aorist-regular` |
| 15 | `ell-future` | The future with θα | Forms: γράφω, αγαπάω · future | `future` | `verb` | θα | `ell-na-perfective`, `ell-aorist-regular` |
| 16 | `ell-na-perfective` | να + the simple form | Forms: γράφω, πηγαίνω · subjunctiveSimple | `subjunctiveSimple` | `verb` | να | `ell-future`, `ell-imperative` |
| 17 | `ell-imperative` | The imperative | Forms: γράφω, διαβάζω · imperativeSimple | `imperativeSimple`, `imperativeContinuous` | `verb` | γράφω, διαβάζω; έρχομαι (#362) | `ell-na-perfective` |

- **Authoring.** An LLM drafts every topic from its own knowledge of Greek, in the structure above, in plain English for an A1 learner. Nothing is copied or paraphrased from a textbook, a website or the ΚΕΓ syllabus: the syllabus only placed these topics at A1 (kyukhin, 2026-10-22), and no third-party text is put in the drafting prompt. Examples are the author's own everyday sentences in A1 vocabulary, with no real people or brands. Transliteration only in the alphabet topic. The longer texts (#348) and the merged Articles, gender and cases (#354) follow the same rules (kyukhin, #345).
- **Russian texts** (kyukhin, 2026-11-04, for Greek via Russian): every one of the 17 topics also has a Russian text, `Scripts/data/grammar/rus/<topic id>.md`, with the same front matter, the same forms tables and the same Greek examples, translated into Russian. It is written for Russian speakers, not translated word for word, under the same authoring rules. Its Watch out items name the mistakes Russian speakers make:

| Topic | Russian-specific Watch out |
|---|---|
| `ell-eimai-echo` | είμαι is never dropped, as "есть" is in Russian (Είμαι φοιτητής, not "Εγώ φοιτητής"); "у меня есть" is έχω, not a phrase with σε |
| `ell-articles` | Until #354: the gender of the -μα nouns (το πρόβλημα is neuter, «проблема» feminine) and names take the article (η Μαρία). Since #354 (Open question 13): four cases, not six: σε, με, από and the other prepositions take the accusative where Russian uses the prepositional, the instrumental or the genitive (στο σπίτι, «в доме»; με τον φίλο μου, «с другом»; από τον φίλο μου, «от друга»); and names take the article (Η Μαρία μένει εδώ), with την's ν. The gender of το πρόβλημα moves into the Russian rule |
| `ell-possessives` | The noun keeps its article before μου, σου: το σπίτι μου, not "μου σπίτι" |
| `ell-negation-questions` | Since #354 (kyukhin, 2026-12-02): no genitive after a negation: «нет времени» is Δεν έχω χρόνο, with the accusative, as Έχω χρόνο. The sentence moves word for word from The four cases' Russian Watch out to the end of the double-negation item, so the topic keeps 2 items |

  The other topics' Russian Watch out items are free, as in English. The exact wording and examples are #173's draft (#354's for the merged `ell-articles`) and change in review.
- **Review** (kyukhin, 2026-10-22, #173): the drafted texts go to kyukhin as one document, `Scripts/reports/grammar-review.md`, which the build writes (all topics in order, each with its English and Russian text, forms tables rendered once, words and links listed). He checks every Greek example and table with a strong LLM and returns corrections; they are applied before merge. Two passes keep it off the critical path (Open question 4): text, examples and written tables first, as soon as they are drafted; then the rendered forms tables, which come from the same Wiktionary data as the Definition tables. When the last corrections are in, the hash of each reviewed text (topic and explanation language) goes into `Scripts/data/grammar/reviewed.tsv`, and the build fails on a topic whose text or rendered tables changed since (Design). #348 and #354 go through the same flow, for 34 texts ("Longer topics and the four cases", below).
- **License** (Open question 3): the topic texts are LibreDict's, under CC BY-SA 4.0 like kyukhin's Greek lists, since their forms tables come from Wiktionary (CC BY-SA 4.0). Credits gains the line "Greek grammar notes: LibreDict (CC BY-SA 4.0)" in the five UI languages. `Scripts/data/grammar/README.md` records the authoring brief, that the texts were drafted with AI and reviewed by Kirill Yukhin, and the license.

### Irregular aorists (#363; approved by kyukhin on 2026-11-24)

kyukhin, 2026-11-21: "Irregular aorists" also lists the other irregular aorists of the Greek lists, and he reviews the list. The topic's `words` are then the drill's "irregular" list (0132, "Irregular forms"), and a listed verb gets this topic on Definition and in the drill's Rule instead of the regular aorist (rule 4).

- **Front matter only**: the `words` line of both files (`eng`, `rus`; the gate wants them equal), the 16 first, then the table's order. The title, rule, tables, examples and Watch out stay, so `reviewed.tsv` does not change; the review document lists the new words with their first sense, and the topic's Words section shows them.
- **The cap**: "at most 16 words" (`MAX_WORDS`) stays for every topic but this one, which has no cap. A self-check case keeps the cap for another topic.
- **How the list was found** (Claude, 2026-11-23, no web source): the drill's pool on master's pack `ell-9ddc96d088d1` (`Scripts/drill_cells.py`, 595 verbs), each with its first aorist εγώ in its main voice. A script flagged 137 verbs: an aorist without -σα, -ψα or -ξα; a stem unlike the present's once the augment is off; a second-conjugation aorist not in -ησα; a passive-only aorist not in -θηκα or -τηκα. Claude read them and the 458 others by hand. Every verb below is a Greek → English headword, which the link gate needs, unless marked. Claude, in a separate session, read the groups and the Greek of the table (not the 458 left out); kyukhin accepted that read on 2026-11-24.

| Group | Proposed | A1 | A2 | B1 |
|---|---|---|---|---|
| The 16 (kyukhin's) | listed | πηγαίνω (πήγα), έρχομαι (ήρθα), κάνω (έκανα), βλέπω (είδα), λέω (είπα), τρώω (έφαγα), πίνω (ήπια), βγαίνω (βγήκα), μπαίνω (μπήκα), παίρνω (πήρα), βρίσκω (βρήκα), μένω (έμεινα), φεύγω (έφυγα), δίνω (έδωσα), ξέρω (no aorist, so never a note), θέλω (θέλησα) | | |
| A. A new stem, no -σ-, -ψ-, -ξ-, in the simple future too (θα μάθω, θα σημάνει) | yes (21) | καταλαβαίνω (κατάλαβα), βάζω (έβαλα), φέρνω (έφερα), μαθαίνω (έμαθα), βγάζω (έβγαλα), στέλνω (έστειλα), ανεβαίνω (ανέβηκα), κατεβαίνω (κατέβηκα), πλένω (έπλυνα), σημαίνω (σήμανα) | παθαίνω (έπαθα), προλαβαίνω (πρόλαβα), πεθαίνω (πέθανα) | πετυχαίνω (πέτυχα), παραγγέλλω (παρήγγειλα), παράγω (παρήγαγα), ζεσταίνω (ζέστανα), πικραίνω (πίκρανα), απολυμαίνω (απολύμανα), γλυκαίνω (γλύκανα), θερμαίνω (θέρμανα) |
| B. Compounds of A or of the 16 | yes (21) | αναφέρω (ανέφερα), προσφέρω (προσέφερα), αποφεύγω (απέφυγα), συμμετέχω (συμμετείχα, θα συμμετάσχω) | καταφέρνω (κατάφερα), μεταφέρω (μετέφερα), επαναλαμβάνω (επανέλαβα), ενδιαφέρω (ενδιέφερα), περιλαμβάνω (περιέλαβα) | παραμένω (παρέμεινα), επιμένω (επέμεινα; since #378), παρέχω (παρείχα, θα παράσχω), ξαναπαίρνω (ξαναπήρα), καταπίνω (κατάπια), διαφέρω (διέφερα), παραλαμβάνω (παρέλαβα), παραδίδω (παρέδωσα), εκδίδω (εξέδωσα), επιβάλλω (επέβαλα), προβάλλω (πρόβαλα; πρέβαλα before #378), απέχω (απείχα, θα απόσχω; since #378) |
| C. The present's stem, no -σ-: the simple future and subjunctive are spelt as the present (θα κρίνω), and they get the note too | yes (7) | αρέσω (άρεσα), προτείνω (πρότεινα), κρίνω (έκρινα), σερβίρω (σέρβιρα), περιμένω (περίμενα; since #378) | | αποθαρρύνω (αποθάρρυνα), κλίνω (έκλινα) |
| D. A changed stem with -σ-, -ψ-, -ξ- | yes (10) | πέφτω (έπεσα), αρρωσταίνω (αρρώστησα), υπάρχω (υπήρξα) | καίω (έκαψα) | κλαίω (έκλαψα), φταίω (έφταιξα), αυξάνω (αύξησα), χορταίνω (χόρτασα), τρέφω (έθρεψα), απολαμβάνω (απόλαυσα) |
| P1. Passive forms only, an aorist a learner cannot derive: like ήρθα, or a changed stem with -ηκα | yes (12) | γίνομαι (έγινα), κάθομαι (κάθισα, έκατσα), φαίνομαι (φάνηκα), χαίρομαι (χάρηκα) | βρέχομαι (βράχηκα), βρίσκομαι (βρέθηκα) | προέρχομαι (προήλθα), ντρέπομαι (ντράπηκα), στέκομαι (στάθηκα), καταστρέφομαι (καταστράφηκα; #371), πλένομαι (πλύθηκα; #371), συμπεριλαμβάνομαι (συμπεριλήφθηκα; #371) |
| E. Second conjugation in -ασα, -εσα, -αξα, -ηξα, which the regular topic's Watch out teaches | no (29) | μπορώ (μπόρεσα), παρακαλώ (παρακάλεσα), φοράω (φόρεσα), περνάω (πέρασα), ξεχνάω (ξέχασα), καλώ (κάλεσα), πονάω (πόνεσα), χαλάω (χάλασα), πεινάω (πείνασα; no headword), γελάω (γέλασα), αρκώ (άρκεσα), προσκαλώ (προσκάλεσα), διψάω (δίψασα) | πετάω (πέταξα), διαρκώ (διήρκεσα), φυσάω (φύσηξα), κοιτάω (κοίταξα; no headword) | χωράω (χώρεσα), προκαλώ (προκάλεσα), αποκαλώ (αποκάλεσα), χαμογελάω (χαμογέλασα), αφαιρώ (αφαίρεσα), κερνάω (κέρασα), αποτελώ (αποτέλεσα), αντιδρώ (αντέδρασα), γερνάω (γέρασα), ξεσπάω (ξέσπασα), βροντάω (βρόντηξα), σκουντάω (σκούντηξα) |
| P2. Passive forms only, the other -θηκα, -τηκα and -ηκα aorists: for the A2 deponent topic (#175) | no (9) | υπόσχομαι (υποσχέθηκα), τρελαίνομαι (τρελάθηκα) | πνίγομαι (πνίγηκα) | σέβομαι (σεβάστηκα), βαριέμαι (βαρέθηκα), εύχομαι (ευχήθηκα), ξεχνιέμαι (ξεχάστηκα), πετιέμαι (πετάχτηκα), ζεσταίνομαι (ζεστάθηκα) |

Claude's read in a separate session, accepted by kyukhin on 2026-11-24, moved the seven -αίνω verbs from C to A, since their simple future has the new stem (θα σημάνει, θα πεθάνω); moved στέκομαι, ντρέπομαι, βρίσκομαι and βρέχομαι from P2 to P1, the same type as φάνηκα and χάρηκα; and added υπάρχω (υπήρξα), a classic A1 stumbling block. συμμετέχω and παρέχω stay: their aorist is the old imperfect, and the pack has the dependent συμμετάσχω and παράσχω. Claude's read in a separate session, accepted by kyukhin on 2026-11-25: the five compounds of -φέρω (αναφέρω, προσφέρω, μεταφέρω, διαφέρω, ενδιαφέρω) stay in B as compounds of φέρνω, though like group C their aorist is spelt as the imperfect and their simple future as the present. Spoken variants the tables already hold (έκατσα, κάτσω; παράγγειλα; πρόσφερα) need nothing. kyukhin, also on 2026-11-24, added two verbs once #378 gave them aorists: περιμένω to C (περίμενα, spelt as its imperfect; its dependent spelt as the present, as κρίνω's) and απέχω to B (απείχα, θα απόσχω, the old imperfect, as παρέχω's). 68 verbs after the 16, 84 in all.

Claude's read in a separate session, accepted by kyukhin on 2026-11-25 (#371), moved three more passive-only verbs from P2 to P1, as aorists a learner cannot derive: καταστρέφομαι (καταστράφηκα, ε to α, like ντράπηκα), πλένομαι (πλύθηκα, a changed stem with -θηκα, like βρέθηκα) and συμπεριλαμβάνομαι (συμπεριλήφθηκα, λαμβαν- to ληφ-). They land in #371's PR, in its `ell` pack, with no pack of their own. 71 verbs after the 16, 87 in all.

Not in the list:
- Compounds whose only change is the augment inside, with a regular stem: επιστρέφω (επέστρεψα), επιτρέπω, υπογράφω, επιλέγω, συνδέω, περιγράφω, μεταφράζω, προσθέτω, συλλέγω (συνέλεξα), καταστρέφω, καταλήγω, εγκαταλείπω, μετατρέπω, εκφράζω, αντιγράφω, συνθέτω. προβλέπω has the regular πρόβλεψα, unlike βλέπω; διδάσκω (δίδαξα) follows -κω → -ξ-.
- ανεβοκατεβαίνω (ανεβοκατέβηκα), ψυχραίνω (ψύχρανα) and πνέω (έπνευσα): no Greek → English headword, so the link gate refuses them (0132, Open question 12).

### Longer topics and the four cases (#348, #354; approved by kyukhin on 2026-12-01; the merge approved by kyukhin on 2026-12-02)

kyukhin, 2026-11-17 (#345, #348): the topics get about 20% longer, mostly more examples, before any of them is translated into Spanish or Arabic, so every translation is made once. kyukhin, 2026-11-19 (#354): the cases get an A1 topic of their own. kyukhin, 2026-12-02 (#354), after both review passes: that topic and Articles and gender become one, since the article-by-case table was in both topics and the link between cases and articles was split across two. Both ship in 2.2.0 (kyukhin, 2026-12-01).

**Limits** (#348), the same for every topic, level and explanation language:

| | Until #348 | From #348 |
|---|---|---|
| Rule | at most 120 words | at most 145 words |
| Examples | 3 to 5 | 5 to 7 |
| Tables | 1 to 3 | 1 to 3 |
| Watch out | 1 or 2 | 1 or 2 |

**The 17 topics** (#348), in English and Russian:
- Every topic gains at least one example, to 6 or 7 (the alphabet has 4 today, the others 5; Open question 9). The rule grows only where a sentence helps an A1 learner (a second short example, a common exception), not to fill the limit.
- Titles, ids, tenses, classes, words and forms blocks stay, so #174's links, the drill's Rule and Practise do not change. Existing examples stay unless the review changes them; `ell-aorist-regular` keeps its first one, which the UI tests read. The exception is `ell-articles`, which #354's merge rewrites (below).
- Noun endings leaves what each case does to the merged Articles, gender and cases, and keeps its nominative and accusative tables and its title.
- The Russian texts grow with the English ones: the same new Greek examples, translated, and their Russian-specific Watch out items (Content) kept.

**Articles, gender and cases** (`ell-articles`, #354; kyukhin, 2026-12-02), second in A1, in place of Articles and gender and The four cases, which was third. Both topics passed both review passes on 2026-12-02 (Review, below), so the merged topic is made of their reviewed Greek: no new Greek line.
- **Id and title**: the id stays `ell-articles`, which every noun's Definition and the alphabet, Noun endings, σε and numbers topics link to; `ell-cases` goes. Title "Articles, gender and cases", «Артикли, род и падежи» (kyukhin, 2026-12-02, Open question 12).
- **Rule**, at most 145 words (the gate) and about 130 in English (the authoring brief), in this order:
  1. three genders, and the article in the singular shows the gender: *ο δρόμος*, *η πόρτα*, *το σπίτι*; learn each noun with its article; the endings as a one-line guide (masculine -ος, -ας, -ης; feminine -α, -η; neuter -ο, -ι, -μα). The Russian rule adds that the gender is not the Russian word's: *το πρόβλημα* is neuter (Open question 13);
  2. the indefinite article ένας, μία, ένα, which means both "a" and "one" and has no plural (*Έχω φίλους*); the definite article ο, η, το is in point 1's examples and the first table, with no sentence of its own (as built);
  3. what a case is, then the four cases, each with its example, as The four cases had them: the nominative for the subject and after *είμαι* (*Ο Νίκος μένει εδώ*); the accusative for the object and after most prepositions (*Ξέρω τον Νίκο*, *στο σπίτι*); the genitive for the owner, after the thing (*το σπίτι του Νίκου*); the vocative for calling someone (*Νίκο!*). The Russian vocative line keeps how it is formed, in the reviewer's last wording;
  4. at A1 the learner forms the nominative and the accusative (Noun endings); the genitive endings of most nouns come at A2 (#175).
  The two reviewed rules have 113 and 121 English words, so the merged rule is not their sum: it drops the model nouns of the ending guide (Noun endings' tables show them), "the article changes with case and number" (the tables show it), most translations of the case examples, and the Russian aside on the instrumental after «быть». A first English draft of these four points made from the reviewed sentences counts 139 words, so about 130 is in reach.
- **Tables**, three (the limit), with the cases in the order of the Definition tables (#144): nominative, genitive, accusative, vocative. All three are reviewed as they are, with their captions:
  1. "The: ο, η, το" («Определённый артикль: ο, η, το»): The four cases' written table, a row per case and number, columns masculine, feminine, neuter (ο, του, τον; η, της, τη / την; το, του, το; οι, των, τους; οι, των, τις; τα, των, τα), "no article" in the vocative rows. It replaces Articles' nominative and accusative table, whose rows it holds.
  2. "A, one: ένας, μία, ένα": Articles' written table, nominative and accusative (ένας, μία / μια, ένα; έναν, μία / μια, ένα), with no genitive row (Open question 14).
  3. "One noun: φίλος, friend": The four cases' forms block of φίλος, `rows` the four cases in the singular and the plural (φίλος, φίλου, φίλο, φίλε; φίλοι, φίλων, φίλους, φίλοι). A masculine noun in -ος has four different singular forms, so every case shows.
- **Examples**: 7, each a reviewed line of the two topics with its reviewed English and Russian translations, in the order of the rule:
  1. *Η Άννα έχει έναν σκύλο και μια γάτα.* (Articles, 1st): the indefinite article in two genders, in the accusative; a name with its article as the subject. The only line with έναν and μια.
  2. *Ξέρεις τον αδερφό μου;* (The four cases, 2nd): the masculine accusative object, τον and -ος → -ο, as in φίλος's table.
  3. *Οι γάτες δεν αγαπάνε τους σκύλους.* (Articles, 7th; the reviewer's line for τον and τους): the plural, οι and τους; a general statement keeps the article.
  4. *Αυτό είναι το αυτοκίνητο του πατέρα μου.* (The four cases, 4th): the masculine genitive, του; a neuter nominative after είναι.
  5. *Το σπίτι της γιαγιάς μου είναι στο χωριό.* (The four cases, 5th; the reviewer asked for a της example): the feminine genitive, της; στο, the accusative after a preposition.
  6. *Γιάννη, έλα εδώ!* (The four cases, 6th): the vocative of a name, the -ς dropped.
  7. *Τι κάνεις, φίλε μου;* (The four cases, 7th): the vocative in -ε, φίλος's φίλε.
  Together: the nominative in 1, 3, 4, 5; the accusative in 1, 2, 3, 5; the genitive in 4, 5; the vocative in 6, 7; masculine, feminine and neuter; the definite and the indefinite article. Left out, as the same point is in a line above: *Ο καφές είναι κρύος*, *Οι γονείς μου μένουν στην Κρήτη*, *Ξέρεις τη Μαρία;* (the Watch out has τη Μαρία), *Θέλω ένα νερό, παρακαλώ*, *Το παιδί διαβάζει ένα βιβλίο* (ένα is in the second table), *Η Μαρία είναι η αδερφή μου* (the nominative after είμαι, as 4) and *Μένω με τους γονείς μου* (a preposition, as 5).
- **Watch out**, two items per language, each a reviewed item kept word for word:
  - English: (1) Articles' "Names take the article too: *Η Μαρία μένει εδώ* …", with την's ν; (2) The four cases' vocative item as the reviewer last worded it ("Call a person in the vocative: *Νίκο!*, not ~~Νίκος!~~ Most masculine names just drop the -ς: *Κώστα!*, *Γιάννη!* Other nouns in -ος take -ε: *φίλε*, *κύριε*. Feminine and neuter words keep their form: *Μαρία!*, *παιδιά!*"). They read as one point: a name takes the article, except when you call someone. Dropped: "-ος is not always masculine" (Noun endings' Watch out names η Ρόδος, η οδός and το λάθος) and "Greek has no 's" (the rule's genitive line says it).
  - Russian: (1) The four cases' «Падежей четыре, а не шесть …» as the reviewer worded it, which `testRussianTextsHaveTheRussianWatchOut` pins; (2) Articles' item on the article before a name, with την's ν (Open question 13). Dropped: the gender item, whose *το πρόβλημα* moves into the rule. The item on the genitive after a negation moves, word for word, to the end of the second Russian Watch out item of Negation and question words (kyukhin, 2026-12-02).
- **Front matter**: `order: 2`, `classes: noun`, `words: ο, το, ένας, φίλος`, `topics: ell-noun-endings, ell-se-prepositions, ell-possessives` (Articles' two, and The four cases' possessives, whose μου and του are genitives). `eng/ell-cases.md` and `rus/ell-cases.md` are deleted; the topics after `ell-articles` take their 2.0.0 orders again (3 to 17), in front matter, which the review hash leaves out; Noun endings' `topics` is `ell-articles, ell-adjectives`, as in 2.0.0. No topic lists `ell-cases`. #175's genitive topic will link `ell-articles` and keeps the genitive endings.
- **Noun endings** stays its own topic. Its rule's pointer, "What each case does is in The four cases" («… рассказано в теме «Четыре падежа»»), names the merged topic instead. Nothing else in it changes.
- **Links**: by its class `noun`, as Articles had, every Greek noun's Definition lists Articles, gender and cases and Noun endings (Links, the table above), under a table that shows the four cases.
- The Grammar list reads "17 topics · A1", with Articles, gender and cases second; the Learn row reads "Topics · 17".

**Written once** (#348). #349, #350 and #175 add texts on what #348 and #354 write, and change none of it:
- **Shared Greek**: every explanation language's text of a topic has the same Greek example lines, in the same order, and the same forms blocks; a new build gate checks it (Build step). The 34 texts of 2.0.0 already do. So each Greek sentence is written and reviewed once; a later language translates the examples and writes its own rule, captions and Watch out (Open question 10).
- **One set of limits, sections and gates** for every explanation language and level, with no per-language value. Spanish and Arabic (#350) and A2–B1 (#175) are written to them; English rules leave room for longer translations (Open question 9).
- Forward notes, specified in their own spec updates: #349 adds the limited pairs Greek via Spanish and via Arabic, and the right-to-left reader for Arabic texts; #350 the 17 topics in Spanish and Arabic; #175 eight A2–B1 topics in the four languages, one of them the genitive, which links to Articles, gender and cases.

**Release** (kyukhin, 2026-12-01): 2.1.0 is the drill, due 2026-12-18; grammar ships in 2.2.0. The app's catalog pins the Greek pack it downloads (0237), so the 17 longer topics reach users with the 2.2.0 update, as an update of the Greek pack ("Update available"); until a user updates the pack, the app shows the shorter topics it has. The store texts (`metadata/*.md`) say "17 A1 topics", and that is right again: the merge keeps A1 at 17 (kyukhin, 2026-12-02), so 2.2.0 changes nothing there for the count. When the PR merges: Open question 7.

**Review** (#345: own text, nothing copied; kyukhin reviews the new Greek with a strong LLM). The flow of Content, as it ran for 18 topics in two languages, 36 texts, before the merge:
1. The author drafts the 18 English texts with their Greek, then the 18 Russian ones with the same Greek lines, under the authoring brief, with no third-party text in the prompt.
2. `build_grammar.py --standalone --allow-unreviewed` writes `grammar-review.md`, where all 36 texts show "not reviewed". The PR's diff of that document against master shows only what is new: added examples, changed rule sentences, the new topic.
3. First pass: kyukhin checks every new or changed Greek line once (it is the same in both languages), with a strong LLM, and the English and Russian explanations around it. His corrections are applied.
4. Second pass: the new rendered forms table, φίλος in the four cases. The other topics' forms blocks do not change; if one does, it shows in the diff.
5. `reviewed.tsv` gets the 36 new hashes with the review date, in place of the 34 lines of 2.0.0. Then the build and `testEveryTopicIsReviewed` pass without `--allow-unreviewed`.

Both passes ended on 2026-12-02 (Claude's read in a separate session, accepted by kyukhin), and PR #402 carries the 36 hashes. **The merge** (kyukhin, 2026-12-02) then changes five texts of three topics; the changed lines of the first four go back to the reviewer, and the fifth gains a reviewed sentence, moved:
6. `ell-articles`, English and Russian: the merged rule (the reviewed sentences of both rules, shortened, and the Russian gender clause of Open question 13). Its examples, tables, captions and Watch out items are reviewed lines, moved; the reviewer checks only that they are the ones listed above, word for word.
7. `ell-noun-endings`, English and Russian: the one pointer sentence that names the merged topic.
8. `reviewed.tsv` holds 34 hashes: 29 kept, unchanged with their date, 2026-12-02, and 5 new with the date of this review: the four texts above and the Russian `ell-negation-questions`, whose second Watch out item ends with The four cases' reviewed sentence on the genitive after a negation, word for word (kyukhin, 2026-12-02), so it needs no new review round; the two `ell-cases` lines go. No forms table changes, so there is no second pass.

### Decisions

- 2026-10-22 (kyukhin, #133): explanations are in English.
- 2026-10-22 (kyukhin, #133): 2.0.0 ships the 17 A1 topics; Greek A2–B1 (#175) and English grammar (#176) move to 2.1.0.
- 2026-10-22 (kyukhin, #133, #173): own text only. The ΚΕΓ syllabus decides the level of each topic; its text is not copied or paraphrased.
- 2026-10-22 (kyukhin, #133, #173): kyukhin reviews the drafted texts with a strong LLM, as one document; his corrections are applied before merge.
- kyukhin (#171): one Markdown file per topic per explanation language, with front matter (language, level, order, links), built into the read-only data; verb tables reference model verbs and come from the paradigm data, never typed by hand.
- 2026-11-03 (kyukhin, 0237): every language's data comes in its pack, English only in the bundle. Applied here: Greek grammar ships in the Greek pack (`ell`).
- 2026-11-04 (kyukhin): code complete 11-27, App Store submission 12-04. E3, E4, E10 and #237 hold the streams until about 11-20, so E6 must fit 11-20 to 11-27, and it is a candidate to cut if behind.
- 2026-11-04 (kyukhin): the 17 topics are written by an LLM and reviewed by kyukhin.
- 2026-11-04 (kyukhin, Open question 1): a topic's Practise with no Greek list checked asks the user: "No Greek list is checked. Practise the verbs of Greek A1, or choose lists?" with "Greek A1" and "Choose lists" (which opens New words from).
- 2026-11-04 (kyukhin, Open question 2): the empty grammar tables land in format 4 with #240 (T1), so adding grammar later never forces a pack re-download.
- 2026-11-04 (kyukhin, Open question 3): the grammar texts are CC BY-SA 4.0; the repository README says they were drafted with AI and reviewed by kyukhin. Credits gets "Greek grammar notes: LibreDict (CC BY-SA 4.0)". Settings shows a Credits button right under the version, opening the read-only Credits screen (it moves there from Support; #180 does it for every 2.0 data source).
- 2026-11-04 (kyukhin, Open question 4): the 17 A1 texts of #173 are drafted right after approval, outside the four streams; kyukhin does the first review pass (text, examples, written tables) before 11-20, the second pass (rendered forms tables) after #171.
- 2026-11-04 (kyukhin, Open question 5): nothing is cut from 2.0 if it runs late, E6 included: the release date moves instead.
- 2026-11-04 (kyukhin): learning is chosen as a language pair (0131), "Greek via English". Applied here: topics are explained in the via language of the language taught, not the UI language; a via without texts shows the English ones with the line "Topics are explained in English.". 2.0's only Greek pair is Greek via English, so 2.0 shows every topic in English, as decided on 2026-10-22, and the line never shows.
- 2026-11-04 (kyukhin): Greek via Russian is offered as a limited pair (0131), although there is no Greek–Russian dictionary: grammar, tips and notes in Russian, word meanings in English. Applied here: all 17 A1 topics get Russian explanation texts (`Scripts/data/grammar/rus/`), with Russian-specific Watch out items (dropping είμαι, έχω for "у меня есть", the gender of το πρόβλημα / το θέμα / το όνομα, the article before names and possessives). Greek via Russian shows them; Greek via English keeps English. This extends "explanations are in English" (2026-10-22) and the line above.
- 2026-11-10 (kyukhin, #297): the Grammar list has no header while only one level exists; the level is in the subtitle ("17 topics · A1"); an "A2 · Coming soon" row ends the list, and it is not a button.
- 2026-11-10 (kyukhin, #295): the Grammar section of Greek's tab holds the topics and the conjugation drill, moved out of Trainers.
- 2026-11-17 (kyukhin, #345, #348): topics about 20% longer, mostly more examples: the rule at most 145 words and 5 to 7 examples (were 120 and 3 to 5), in English and Russian, before the Spanish and Arabic texts, so every translation is made once. Same authoring rules as #133: own text, nothing copied, kyukhin reviews the new Greek with a strong LLM.
- 2026-11-19 (kyukhin, #354): a topic of its own on the four cases, `ell-cases`, third in A1 after Articles and gender: what a case is, the four cases and what each does, the article in all four, one noun in all four. Noun endings and #175's genitive topic link to it; #175 keeps the genitive endings. A1 has 18 topics. Replaced by the merge of 2026-12-02, below.
- 2026-12-01 (kyukhin): grammar (epic #345) ships in 2.2.0, not 2.1.0; 2.1.0 is the drill, due 2026-12-18. This replaces "#175 and #176 move to 2.1.0" (2026-10-22), and #354's "the store texts say 17 until 2.1.0 ships" becomes "until 2.2.0 ships".
- 2026-12-01 (kyukhin, Open questions 7–11): #348 and #354 merge right after `release/2.1` forks; The four cases links to every Greek noun by class; the authoring brief asks for 6 or 7 examples and an English rule of about 130 words at most; the shared Greek is a gate; #348 adds the four tests the plan names but the code lacks.
- 2026-12-02 (kyukhin, #354): one topic instead of "Articles and gender" and "The four cases". His reason: the article-by-case table is in both topics, and the link between cases and articles is split across two topics. The merged topic keeps the id `ell-articles` (every noun's Definition and four other topics link there) and order 2; `ell-cases` goes, and A1 has 17 topics again: the Grammar subtitle, the Learn row, the tests and 0131 read 17, and the store texts' "17 A1 topics" are right. The rule teaches the three genders and the article that shows them, the definite and the indefinite article, and the four cases with an example each, within the 145 words; three tables (the definite article in the four cases, the indefinite article, φίλος in the four cases); 7 examples, the best of the two topics' reviewed Greek; 1 or 2 Watch out items per language from the two topics, the English vocative item as the reviewer last worded it and the Russian "four cases, not six". Noun endings stays its own topic and points to the merged one. This replaces the 2026-11-19 bullet's own topic and its 18 topics. Open questions 12–14 (kyukhin, 2026-12-02): the title "Articles, gender and cases", «Артикли, род и падежи»; the Russian Watch out keeps the article before a name, and το πρόβλημα moves into the Russian rule; the indefinite article keeps its two rows, and #175's genitive topic can add ενός, μιας. The Russian item on the genitive after a negation moves, word for word, to Negation and question words' second Russian Watch out item (kyukhin, 2026-12-02).

Design choices of this spec, for review:
- Greek grammar in the Greek pack; the English topics (#176) in the English lists pack. Grammar is learning content, and it needs the word forms of its pack.
- Forms tables are rendered at build time, in Python, and stored as Markdown tables. What kyukhin reviews is byte for byte what ships, and a Wiktionary refresh shows its table changes in the review document's diff. A Swift unit test checks every stored table against the app's own paradigm code.
- One Markdown body per topic, of a fixed shape the build enforces; the app parses only that shape. No general Markdown renderer, no web view.
- One link table for words, related topics, tenses and classes; Definition links match by word first, then by class.
- Practise is E5's session limited to the topic's tenses, not a new drill.
- Rule sits in the feedback bar after the answer, and opens the topic in a sheet without Practise.
- English content keeps left to right in Arabic.
- The Grammar section has one row for the topics, not one per topic; since #295 it also holds the Conjugation row.
- A hash gate (`reviewed.tsv`) makes "reviewed before merge" checkable, also after a data refresh.
- #348: the limits are constants of the build, one value for every topic, level and explanation language, and the unit tests check the shipped texts against the same values.
- #348: a topic's Greek (examples and forms blocks) is shared by its explanation languages, and a gate checks it, so it is reviewed once and later languages only translate around it.
- #354: the four cases are taught in Articles, not in a topic of their own (kyukhin, 2026-12-02): one article-by-case table, one place for the link between cases and articles. The merged topic keeps Articles' id, order and class `noun`, so every Greek noun's Definition and every related-topic link reach it with no new link.
- #348 and #354 change data, the build and tests only: no app code, no string, no format bump, nothing in `user.sqlite`.

### Out of scope

Greek A2–B1 topics (#175) and English topics (#176), 2.2.0. Explanations in languages other than English and Russian (the format allows them; Spanish and Arabic come with #349 and #350 in 2.2.0). Searching topics. Links inside the rule text (the Words and Related topics sections hold them). Read marks or progress on topics. Audio for examples. The declension drill (#170) and Practise for noun topics. Grammar for Spanish, Russian and Arabic. Mentioning grammar in 0237's Languages row and remove alert (their strings stay). Verb tables typed by hand.

## Design

### Depends on

| Spec | What E6 uses | Notes |
|---|---|---|
| 0136 (#141, #144) | `lemma`, `paradigm`, `tagset`; `ParadigmLayout.voiceForms`, `mainVoice`, `Person`, `table(for:locale:)` and its cell ids; `InflectionTable.Section` and `InflectionSectionView` (DefinitionView.swift); the `languageIdentifier = "el"` runs of #144's labels | Forms tables are #144's data; the reader draws its tables with #144's section view |
| 0237 (T1, T2) | The Greek pack attached as `ell`; `Scripts/packs.json` row routing; one schema in every file and the format rule; `DictionarySchemas.listsSchema(for:)`; `PackFixtures`, `-installPacks`, `-skipWelcome` | Without the pack, `ell` is the stub: no topics, no section, no links, with no special code |
| 0130 (#151, #152) | E3's level names `wordLists.level.*`; `entry(for:sourceOrder:)` (the word's entry in Dictionary Order, enabled first); `wordlist_item` of `ky-ell` (A1's verbs for Practise without a checked list) | #172 extracts E3's headword lookup as `entry(headword:lang:sourceOrder:)`, which `entry(for:sourceOrder:)` then calls |
| 0131 (#157, #158, #159) | The Learn home sections, `LearnViewModel`, `learning_languages`, `LearningPairs.via` (the explanation language), `meanings` (the Words rows), `LearningLanguageService.learn(language:)`, the "Learn %@ via %@?" alert, the feedback bar | Adds a Grammar section to 0131's Learn home table |
| 0132 (#167, #168, #169) | `ConjugationTense` (titles, raw values, `forms` with the θα / να fallback), `ConjugationFacet`, `DrillScope`, `drillVerbs(lists:)`, `ConjugationQuestionBuilder.questions`, `ConjugationPlanner.session`, `ConjugationRunViewModel`, `ConjugationRunView`, `DefinitionViewModel.practise()` and its paradigm and `drillVerb` | Two small extensions to E5 (Practise for tenses; the Rule button), below |
| 0129 | "Adding static data" (a step with `SCHEMA` and `build`, `data_source`, determinism, format bump, size budget) | 0129 already names E6's three tables |

Where this spec differs from the others:
- #171 says the build writes "the read-only dictionary file". Since #237 the full build still writes them, and the cut moves Greek rows into the `ell` pack.
- 0132 has no drill limited to tenses, and no Rule button. This spec adds both (Practise, Rule). E5's own behaviour does not change.
- 0131's Learn home table gains a Grammar section after Lists; since #295 it comes after Trainers and holds E5's Conjugation row (0131, 0132).
- The issue's column `target_lang` is called `lang` here, as in `wordlist` and `lemma`.

### Data placement

| Data | Where | Why |
|---|---|---|
| Greek topics, texts and links | The Greek pack (`ell`), tables `grammar_topic`, `grammar_text` (English and Russian texts), `grammar_link` | 0237: a language's data comes in its pack. The forms tables, word links and Practise need that pack anyway |
| English topics (#176, 2.2.0) | The English lists pack (`eng-lists`) | English learning content; the bundle stays dictionary, morphy and catalog. #176 adds rows only, so no format bump |
| The bundle and the stub | The three tables, empty | 0237: one schema in every file |
| Topic sources | `Scripts/data/grammar/<explain_lang>/<topic id>.md` (Markdown, in Git) | Readable diffs. They are source, like the scripts: versioned by Git, not pinned in `inputs.json` |
| Reviewed hashes | `Scripts/data/grammar/reviewed.tsv` | The review gate |
| Nothing in `user.sqlite` | | Topics have no user state in 2.0 |

`Scripts/packs.json` routes the rows by language: `grammar_topic` where `lang = 'ell'`, and `grammar_text` and `grammar_link` where `topic_id` is a topic of that language (`topic_id IN (SELECT id FROM f.grammar_topic WHERE lang = :lang)`, T1's row filters take SQL), into `ell`; `eng` rows into `eng-lists`. The credit row goes the same way: the `ell` pack's `data_source` list names `libredict-grammar-ell` (and `eng-lists` names `libredict-grammar-eng` for #176), since the cut fails on a `data_source` row that lands in no file. A listed id with no row (a language without topics) copies nothing. The app reads a language's grammar from `DictionarySchemas.listsSchema(for: lang)`: `ell` for Greek, `eng_lists` for English, nil (no grammar, no query) for the others.

### Topic files (#171)

One file per topic per explanation language, named by the topic id: `Scripts/data/grammar/eng/ell-aorist-regular.md`. Explanation languages are ISO 639-3 like every data column; 2.0 has `eng` and `rus` (for Greek via Russian), each for all 17 topics (#354 adds none: its four cases are part of `ell-articles`).

````markdown
---
id: ell-aorist-regular
lang: ell
level: A1
order: 13
tenses: aorist
classes: verb
words: γράφω, διαβάζω, αγοράζω
topics: ell-aorist-irregular, ell-future
---
# The aorist of regular verbs and the augment

The aorist says what happened once, or was completed: *έγραψα*, I wrote. …

**Most verbs**

```forms
words: γράφω, διαβάζω, αγοράζω
tense: aorist
```

## Examples

- Χθες έγραψα ένα γράμμα στη γιαγιά μου.
  Yesterday I wrote a letter to my grandmother.
- …

## Watch out

- The augment έ- goes only where the stress needs it: έγραψα, but γράψαμε.
````

- **Front matter**: `key: value` lines, lists comma-separated. Keys: `id` (permanent, `<lang>-<slug>`, equal to the file name), `lang`, `level` (`A1` … `C2`), `order` (unique within the language and level), and the links: `words`, `topics`, `tenses` (E5's `ConjugationTense` raw values), `classes` (`verb`, `verb.conj1`, `verb.conj2`, `verb.passive`, `noun`, `adj`). Every explanation language's file of a topic has the same front matter. No YAML library: the build parses this subset.
- **Body**, in this order:
  1. `# Title`;
  2. the rule: paragraphs and `- ` lists with inline Markdown (bold, italic, strikethrough);
  3. one to three tables, each optionally after a caption line that is one bold span (`**Most verbs**`; a rule line such as `**ο** and **η**` is no caption). A table is a `forms` block or a Markdown pipe table. A pipe table whose top-left cell is empty has row headers in its first column;
  4. `## Examples`: 5 to 7 list items (#348; 3 to 5 before), each a Greek sentence with its translation on the indented second line;
  5. `## Watch out`: 1 or 2 list items.
  The two `##` headings are fixed markers, written in English in every explanation language; the app shows them in the UI language.
- **Forms blocks** (the only way to show verb and noun forms):

  | Key | Values | Default |
  |---|---|---|
  | `words` | 1 to 3 Greek lemmas, the columns | required |
  | `tense` | a `ConjugationTense` raw value; the rows are the six persons (two for the imperatives) | a verb table |
  | `voice` | `active`, `passive` | the verb's main voice |
  | `rows` | for nouns and adjectives: `nominative singular`, `accusative singular`, … (case and number) | the four nominative and accusative rows |
  | `genders` | `masculine, feminine, neuter`: the columns of one adjective instead of several words | |
  | `headers` | column headers instead of the words (`ο δρόμος, η γυναίκα, το σπίτι`) | the words |
  | `title` | the caption, for a block without a caption line | the tense name, "Noun endings" or "Adjective endings", in the file's explanation language |

  A block with `tense` reads verb lemmas; one with `genders` an adjective; otherwise nouns (a proper noun when no common noun exists). Keys and values are the same in every explanation language (`rows: nominative singular` in a Russian file too); only the rendered labels follow the file's language.

### Build step: `Scripts/build_grammar.py` (#171)

A static step (0129, "Adding static data"), last in `STEPS` after `build_forms`, `build_morphy` and `build_wordlists`, whose tables it reads. Its DDL, `Scripts/grammar_schema.sql`, is the step's `SCHEMA`: `build_dictionaries.py` applies every step's `SCHEMA` before any `build()` (0129), so the step itself only writes rows; `--standalone` and `--self-check` apply it to their own files. The unit tests read it through `#filePath`, as E3's `wordlists_schema.sql`.

```sql
-- One row per topic. Ids are permanent.
CREATE TABLE grammar_topic (
    id     TEXT PRIMARY KEY,   -- 'ell-aorist-regular'
    lang   TEXT NOT NULL,      -- the language taught, ISO 639-3 (the issue's target_lang)
    level  TEXT NOT NULL,      -- 'A1' … 'C2'; sorts as text
    ord    INTEGER NOT NULL,   -- order within the language and level
    UNIQUE (lang, level, ord)
);
-- One row per topic and explanation language.
CREATE TABLE grammar_text (
    topic_id     TEXT NOT NULL,  -- grammar_topic.id
    explain_lang TEXT NOT NULL,  -- ISO 639-3: 'eng'
    title        TEXT NOT NULL,
    body         TEXT NOT NULL,  -- the Markdown after the title, forms tables rendered
    PRIMARY KEY (topic_id, explain_lang)
) WITHOUT ROWID;
-- The front matter's links, in their order.
CREATE TABLE grammar_link (
    topic_id TEXT NOT NULL,
    kind     TEXT NOT NULL,      -- 'word' | 'topic' | 'tense' | 'class'
    key      TEXT NOT NULL,      -- a Greek headword (NFC), a topic id, a ConjugationTense raw value, a class
    ord      INTEGER NOT NULL,
    PRIMARY KEY (topic_id, kind, key)
) WITHOUT ROWID;
```

No index on `grammar_link.key`: a language has about 200 links, and the app reads them all at once.

**Steps**
1. Read every `.md` in the explanation-language directories (`Scripts/data/grammar/eng/`, `rus/`), NFC; the top-level files (README, checklist, review drafts) are not topics. Parse the front matter and the body.
2. **Render forms blocks** from `lemma`, `paradigm` and `tagset`. `verb_slot(tags)` is a port of `ParadigmLayout.verbSlot`: the voice, the person, the finite slots, hidden `rare`, `archaic` and `dated` cells; the generated forms (θα + the dependent, να + the present, …) and E5's fallback (θα and να + the present for a verb without a dependent form) follow `ConjugationTense.forms`. Nominal cells by case, number and gender. A topic's table shows what its rule teaches, not every Wiktionary variant (kyukhin's review of the tables, 2026-11-07): a cell keeps its first form in table order and the variants in -ουνε or -ανε, accents aside (γράφουν / γράφουνε, έγραψαν / γράψανε, θα δουν / θα δούνε), joined with " / ", and drops the others (γράψαν, πατεράδες, γράφτε, θα παν, είσαστε); the present cells of an -άω verb, and the θα and να + present forms built on them, keep only the first set of endings, -άω, -άς, -άει, -άμε, -άτε, -άνε (αγαπάω … αγαπάνε, not αγαπώ, αγαπούν), which `ell-present-2` teaches, or all their forms when none has it. The Definition tables (#144) keep every variant. The block becomes a pipe table, preceded by a comment with its parameters, which the app skips and the cross-check test reads: `<!-- forms words=γράφω,διαβάζω,αγοράζω tense=aorist voice=active -->` for a verb table, which has one voice (`voice`, else the words' common main voice; words with different main voices need `voice`); `<!-- forms words=δρόμος,Αθήνα pos=noun,name rows=nominative.singular,accusative.singular -->` for nouns, one `pos` per word (`noun`, else `name`); `<!-- forms words=καλός pos=adj genders=masculine,feminine,neuter rows=… -->` for an adjective. Row headers: the Greek pronouns, or the case and number in the file's explanation language ("Nominative singular" in `eng`, the Russian names in `rus`). A block without a caption line gets one: its `title`, else the tense name, "Noun endings" or "Adjective endings" in that language. The labels come from a table per explanation language in `build_grammar.py`, next to the required languages; a file in a language without labels fails.
3. **Write** the three tables in sorted order, and, for each taught language with topics (none before #173), a `data_source` row `libredict-grammar-<lang>`, which `packs.json` routes to that language's pack (Data placement). Greek's, `libredict-grammar-ell`: kind `grammar`, "Greek grammar notes (LibreDict)", version the date of the last review, CC BY-SA 4.0, the repository URL of `Scripts/data/grammar/`. Nothing stores a timestamp, so the file stays byte-identical across builds (0129).
4. **Write the review document** `Scripts/reports/grammar-review.md`, committed with the pack: each topic in order as the app shows it (title, level, rule, tables, examples, Watch out, words with their dictionary's first sense, related topics), its gate figures, and "not reviewed" on each topic whose hash is not in `reviewed.tsv`. It also lists, for information, the example words that are no form of a Greek A1 or A2 list word.

**Gates** (the step raises, so the build fails):
- Front matter: known keys; `id` equals the file name and starts with `<lang>-`; `level` in A1 … C2; `order` unique per language and level; the same front matter in every explanation language; an `eng` file for every topic, and for Greek a `rus` file too (the vias of 2.0's Greek pairs; `build_grammar.py` reads the required languages per taught language from its config).
- Body: a title; a rule of at most 145 words (120 before #348); one to three tables; 5 to 7 examples (3 to 5 before #348), each a line with Greek letters and a translation line whose letters are in the file's explanation language's script (Latin for `eng`, Cyrillic for `rus`, from the same per-language table); 1 or 2 Watch out items; the blocks in the order above. A word is a whitespace-separated token with a letter in it, after removing Markdown marks; the app's test counts the same way.
- **The limits** (#348) are module constants of `build_grammar.py`, next to `MAX_WORDS`: `MAX_RULE_WORDS = 145` (was 120) and `EXAMPLES = (5, 7)` (the 3 and 5 written into the check today), with the tables' 1 to 3 and Watch out's 1 or 2. One value for every topic, level and explanation language: no per-language or per-level override. A text over a limit fails the build, `STEPS` and `--standalone` alike, naming the file and the limit (`eng/ell-articles.md: the rule has 146 words, at most 145`; `rus/ell-noun-endings.md: 4 examples, needs 5 to 7`). The Swift tests hold the same two values in one place (`GrammarDocumentTests`) and check every text of the shipped pack (Test plan).
- **Shared Greek** (#348): every explanation language's text of a topic has the same Greek example lines (the first line of each item, NFC, compared whole), in the same order, and the same forms blocks, compared on every key but `title` and `headers`. The `eng` text is the reference, as for the front matter: `rus/ell-articles.md: Greek example 3 differs from eng/ell-articles.md`. The 34 texts of 2.0.0 pass it already.
- Links: every `words` entry is a headword (NFC, exact) in `entries` of a dictionary from the topic's `lang` into English (`dict_metadata`): for Greek topics the Greek → English ones (El–En · FD, El–En · WN); for English topics (#176) English WordNet. Every `topics` entry is a topic of the same language; `tenses` are `ConjugationTense` raw values; `classes` are the six known ones; at least one word or topic link per topic; at most 16 words (kyukhin's review, 2026-11-07), except `ell-aorist-irregular`, which lists every irregular aorist of the Greek lists (#363).
- Tables: a forms block's every word has a lemma of the part of speech it needs and no empty cell in the rows shown; a topic with `tenses` has no pipe table (verb forms are never typed).
- Content: a topic of the Content table has exactly its tenses and classes, in their order (`CONTENT` in `build_grammar.py`, the 17 topics; #354's merge takes out the `ell-cases` entry PR #402 added, and `ell-articles` keeps no tense and `noun`). They are front matter, which the review hash leaves out, so changing them means changing this spec first. Other topics (later levels, the self-check's) are not checked.
- Greek text has no Latin or Cyrillic lookalike letters, as E3's gate (Cyrillic since the Russian texts): an example's Greek line and a `words` entry as a whole; a written table's cells and a forms block's `words` and `headers` word by word, since their cells mix English or Russian with Greek (a word mixing Greek with Latin or Cyrillic letters fails, an English word beside a Greek one does not). These gates, and the examples' Greek line, are Greek's; #176 sets English's.
- Review: every text's hash (sha256 of the UTF-8 `title + "\n" + body` as stored, in each explanation language) is in `reviewed.tsv` (`topic id`, `sha256`, `date`). `--allow-unreviewed` skips this gate while drafting, and only `--standalone` takes it; the `STEPS` build never does, so the committed pack is always built without it, which `--verify` checks.
- Size: the three tables together at most 1 MB (#171), printed by `dbstat`. 184,320 bytes for the 17 topics in two languages (2.0.0); about 0.25 MB expected for the 17 longer topics (#348, #354), and about 0.7 MB once #350 and #175 add theirs.

**Modes**
- `--standalone <out.sqlite> [--dictionary <full file>] [--source <dir>] [--report <file>] [--allow-unreviewed]`: builds only the grammar tables against a built full file (default `Scripts/.cache/dictionaries-full.sqlite`), plus the review document, in seconds; `--source` and `--report` read topics from and write the document to other places. The content author iterates with it.
- `--self-check`: offline, as `build_forms.py --self-check`. It builds the forms of `Scripts/fixtures/kaikki-el-sample.jsonl` (γράφω, σπίτι, καλός, βλέπω, κάνω), then fixture topics in `Scripts/fixtures/grammar/`: one valid topic with a verb, a noun and an adjective table, in `eng` and in `rus` (Cyrillic translations, Russian row headers and captions), and one invalid topic per gate. It checks the rendered cells (έγραψα / γράψαμε …, θα γράψω, γράψε / γράψτε, σπίτι / σπιτιού …), that each invalid topic fails with its reason, and that two builds give equal table hashes. #348 moves the limit cases (a rule of 146 words fails and one of 145 passes; 4 and 8 examples fail; the valid topic has 5 examples in both languages) and adds the shared-Greek cases (a `rus` text whose Greek example line differs, one whose forms block differs, and one that only changes a forms block's `title`, which passes). #354 adds a noun block with the four cases, singular and plural, whose vocative row renders (σπίτι); it stays with the merge, as the φίλος block of `ell-articles` has the same rows.

**Format.** The three tables change every file's shape, which bumps `user_version` and `DictionaryFile.formatVersion` (0237's format rule); after 2.0 ships a bump makes every user download their packs again. So the DDL had to reach master before the release even if the rest of E6 is cut: 0237 T1 (#240) put the three tables, empty, into format 4 (Open question 2). #171 and #173 only add rows, so they bump no format.

### Reading (#172)

`DatabaseService`, async, on the schema `DictionarySchemas.listsSchema(for: lang)` (no schema: empty results, no query):
- `grammarTopics(lang:explainLang:) -> [GrammarTopicSummary]`: id, level, order, title and the language the title is in (`explainLang` of the row used), by level and order. The title is the `explainLang` text when the topic has one, else `eng` (one query over `explain_lang IN (?, 'eng')`, `ORDER BY explain_lang = ? DESC`, so another language's text is never taken). The view models pass the via of `lang` (0131's `LearningPairs.via`, the default via when `lang` is not learned), never the UI language; in 2.0 that is `eng` for Greek via English and `rus` for Greek via Russian, and every topic has both texts.
- `grammarTopic(id:explainLang:) -> GrammarTopic?`: the summary, the body and the topic's links.
- The "explained in English" line shows when a summary's language differs from the asked `explainLang` (so never in 2.0): on the Grammar screen for its list, and on the topic screen for its own text, wherever the topic opens from (Definition and the Rule sheet open it without the Grammar screen).
- `grammarLinks(lang:) -> [GrammarLink]`: every link of the language, for the Definition and Rule lookups. About 200 rows, read on each use; no cache.
- `entry(headword:lang:sourceOrder:) -> DictionaryEntry?`: E3's lookup, extracted (Depends on). The topic's words resolve through it with Dictionary Order's sources, enabled first.

### Pure model (#172, #174)

In `Models/Learning.swift`, next to E5's types, tested without a database:
- `GrammarTopicSummary` (id, lang, level, ord, title, explainLang), `GrammarTopic` (summary, body, `words`, `related`, `tenses: [ConjugationTense]`, `classes: Set<GrammarClass>`), `GrammarLink` (topic id, kind, key, ord).
- `GrammarDocument.parse(body:) -> [GrammarBlock]`: `.paragraph`, `.bullets`, `.caption`, `.table(InflectionTable.Section)`, `.examples([GrammarExample])`, `.watchOut`. It reads exactly the shape the build writes and skips `<!-- … -->` lines; anything else becomes a plain paragraph, never a crash.
  - Inline text goes through `AttributedString(markdown:)` with `.inlineOnlyPreservingWhitespace`, as Definition does. Every run of Greek letters (U+0370–U+03FF, U+1F00–U+1FFF) gets `languageIdentifier = "el"`, as #144's labels, so VoiceOver speaks it in Greek.
  - A pipe table becomes an `InflectionTable.Section` (#144's model): the header row gives the columns, an empty top-left cell makes the first column the row headers, each cell's forms are split at " / ". Cell ids are `grammar_cell_<table>_<row>_<column>` (from 1, 0, 0), section ids `grammar_table_<n>`, and each cell's accessibility label is "column, row, text" with its Greek runs in `el`.
  - `GrammarDocument.ruleWordCount` counts words as the build does.
- `GrammarClass` (`verb`, `verbConj1`, `verbConj2`, `verbPassive`, `noun`, `adj`, raw values as in the files) and `GrammarClass.classes(paradigm: LemmaParadigm?, entryPOS: String) -> Set<GrammarClass>`:
  - a verb table: `verbPassive` when `ParadigmLayout.mainVoice` is passive; otherwise `verb`, plus `GrammarClass.conjugation(ofPresent:)` of the first present εγώ form of the active voice: `verbConj2` when it ends in "άω" or an accented "ώ", `verbConj1` when it ends in an unaccented "ω", none otherwise;
  - a noun or proper-noun table: `noun`; an adjective table: `adj`;
  - no table: `noun` or `adj` from the entry's part-of-speech labels (`InflectionLookup.lemmaPOS(forEntryPOS:)`), nothing for a verb.
- `GrammarSubject` (the words, the classes, the tenses the verb has) and `GrammarLinks.topics(for: GrammarSubject, topics:, links:) -> [GrammarTopicSummary]`, the five rules in Behaviour. `GrammarLinks.ruleTopic(verb: DrillVerb, facet: ConjugationFacet, …) -> GrammarTopicSummary?` is the same with the classes of the asked voice and only the topics of the facet's tense; the first in order. A passive facet gives nil unless the verb has passive forms only; then it has no classes, so only a topic that lists the verb gives it Rule (Behaviour).
- A verb's tenses: the `ConjugationTense`s whose `forms` are not empty for some person in the main voice.

### Screens (#172, #174)

- **Learn tab** (`LearnView.swift`, #295): after the Trainers section, a Grammar section: a `NavigationLink` row "Topics" with the value "17", read by VoiceOver as "17 topics" (`learn_grammar_row`), hidden at 0; and, for `ell`, E5's Conjugation row (0132). `LearnViewModel` loads the count with the tab's home; the section is hidden when it has no row.
- **`GrammarTopicsView`** (`LearnView.swift`, view model `GrammarTopicsViewModel` in `LearnViewModel.swift`): a `List` with the English note on top when the topics fell back from the via to English (Reading), then the topics. #297: the pure `GrammarTopicsViewModel.layout(levels:) -> (headers: Bool, subtitle: (count, level?), comingSoon: String?)` decides the rest: with one level, no headers, the subtitle "17 topics · A1" and the next level of `A1 … C2` for the "Coming soon" row (nil after C2); with more, a header per level, the subtitle "40 topics" and no row. The subtitle is the first section's header, a plain secondary line without the header trait (`navigationSubtitle` is iOS 26 only, and the app supports 17); the "Coming soon" row is a `Text`, not a link or button.
- **`GrammarTopicView`** (`LearnView.swift`, view model `GrammarTopicViewModel`): a `ScrollView` of the blocks in a column of at most 700 pt, with the English note above the title when the topic's text fell back from the via to English (Reading).
  - Text blocks are `Text` with the parsed `AttributedString`; tables reuse `InflectionSectionView` (#144's per-section view with its `ViewThatFits` fallbacks and per-cell accessibility); examples are a Greek line and a secondary translation line, combined into one accessibility element.
  - Watch out items have an exclamation-mark icon hidden from VoiceOver, so colour is never the only signal.
  - The explanation blocks (English or Russian) carry `.environment(\.layoutDirection, .leftToRight)`; headings, the Practise button and link rows follow the UI direction.
  - Words rows show the word and its meaning in the meanings language of Greek's pair (E4's `meanings`, 0131: English for both Greek pairs); they push `DefinitionView(entry:)`. Related topics push `GrammarTopicView`. Destination-style `NavigationLink`s, so the screen works in any tab's stack and in the sheet without new `navigationDestination`s.
  - Toolbar: `ReadingModeToolbarButton`.
  - A topic whose pack was removed meanwhile shows `grammar.unavailable`.
- **Definition** (#174): `DefinitionViewModel` already keeps the entry's `LemmaParadigm` (E5). After the table lookup, with or without a table, it builds the `GrammarSubject` (the headword, a linked table's lemma, the classes, the verb's tenses; without a table the headword and the classes from the part of speech, so σε, which has no table, still gets its word link), reads `grammarLinks(lang: "ell")` and `grammarTopics`, and publishes `grammarTopics`. Only for `InflectionLookup.sources`. `DefinitionView` shows the section under the table and E5's Practise button.
- **Environment `\.allowsPractise`** (Bool, default true, `DefinitionView.swift`): the Rule sheet sets it to false; then the Practise button of `GrammarTopicView` and E5's Practise button on Definition are hidden, and the topic itself still shows.

### Practise: the drill for a topic's tenses (#172, extends E5)

- `ConjugationRunViewModel` gains a mode `.tenses(Set<ConjugationTense>)` next to E5's session and single verb.
- The pool is E5's `drillVerbs(lists:)` with `DrillScope.greekLists(checked:)`. When `DrillScope.greekLists(checked:)` is empty (no list checked, or only imported ones), Practise first asks (Decisions, Open question 1), with "No built-in Greek list is checked": "Greek A1" builds the pool from `[ky-ell-a1]`; "Choose lists" opens New words from and starts nothing.
- The level is `DrillScope.tenseLevel(checked:stored:)`, raised to the lowest `DrillLevel` whose facets hold one of the tenses.
- The questions are E5's `ConjugationQuestionBuilder.questions(verb:level:)`, keeping the facets whose tense is one of the topic's and whose voice is the verb's main voice. `ConjugationPlanner.session` takes them as it takes the pool's; its weights, due-first order and retry are unchanged.
- The run, its log rows (`mode` `drill`), the goal hook and the summary are E5's. A plan with no question closes the run at once and writes nothing (not expected: every A1 topic's tense has A1 questions for Greek A1's verbs, a unit test checks it).
- `GrammarTopicViewModel.practise()` follows E5's `DefinitionViewModel.practise()`: when `ell` is not in `learning_languages`, it raises E4's "Learn %@ via %@?" alert with Greek's default pair; Yes calls `LearningLanguageService.learn(language: "ell")`, then presents `ConjugationRunView` in a `fullScreenCover`; No does nothing.
- The button's title is E5's `drill.practise` and the tense terms the topic texts use (kyukhin, 2026-11-07: «Будущее: простая форма», "Future: simple form"; `ConjugationTense.title` carries them), joined with " · ". Only tenses with a question at the run's level are named.

### Rule in the drill (#174, extends E5)

- `ConjugationRunViewModel` computes `ruleTopic` for each question when it is built: `GrammarLinks.ruleTopic` over the links read once per run.
- `ConjugationRunView` (`ExerciseView.swift`) adds a bordered "Rule" button (`drill_rule_button`, `book` icon) to the feedback bar beside Continue when `ruleTopic` is not nil. It presents a `.sheet` with a `NavigationStack` around `GrammarTopicView`, a Done button (0237's `welcome.done`) and `.environment(\.allowsPractise, false)`. The run's state does not change while the sheet is open.

### Layering

SQL only in `DatabaseService`. The document parser, classes, link rules and the tense filter are pure and unit-tested. View models load and compose; views render the blocks, sections and summaries they are given. Python renders and validates; Swift checks the result.

### Test seams

- No new launch argument. UI tests use 0237's `-skipWelcome`, `-installPacks ell -packFixtures <path>` and `-resetPacks`, E4's `-learningLanguages`, `-learningLists`, `-learningSeed`, `-learningAnswerHints`, and E5's `-drillLength`.
- Unit tests read the real Greek pack through `PackFixtures` (0237), and build made-up grammar rows with `TestDictionary.make(rows:)` plus `grammar_schema.sql` through `#filePath`.
- `GrammarLinks` and `GrammarDocument` tests use fixed links and bodies.

### Identifiers

| Element | Identifier |
|---|---|
| Learn tab row | `learn_grammar_row` (value: the topic count) |
| Grammar screen | `grammar_topics`, `grammar_english_note`, `grammar_subtitle` (#297), `grammar_level_<level>` (a section header, only with two or more levels since #297), `grammar_topic_row_<id>` (`grammar_topic_row_ell-aorist-regular`), `grammar_coming_soon` (#297; value: the level, `A2`) |
| Topic screen | `grammar_topic`, `grammar_english_note`, `grammar_topic_title`, `grammar_topic_level`, `grammar_rule`, `grammar_table_<n>`, cells `grammar_cell_<n>_<row>_<column>`, `grammar_examples`, `grammar_example_<n>`, `grammar_watch_out`, `grammar_practise_button` (value: the tense raw values, comma-joined), `grammar_word_<word>`, `grammar_related_<id>`, `grammar_unavailable`; Reading Mode keeps `reading_mode_toggle` |
| Definition | `definition_grammar_section`, `definition_grammar_topic_<id>` |
| Drill | `drill_rule_button`; the sheet `grammar_sheet` and its `grammar_sheet_done` |
| Credits | `credits_greek_grammar` |

### Strings

About 11 new keys in the five languages, translated by the implementing agent (overview, Localization). Topic titles and bodies are content, in English, never in the catalog.

| Key | en |
|---|---|
| `grammar.title` | Grammar (the Learn tab's section, the screen title and the Definition section) |
| `grammar.topics` | Topics (#295: the Learn tab's row) |
| `grammar.comingSoon` | Coming soon (#297; the row reads the level name, " · ", then this) |
| `grammar.topicCount` | %lld topics (plural variants) |
| `grammar.inEnglish` | Topics are explained in English. |
| `grammar.section.examples` | Examples |
| `grammar.section.watchOut` | Watch out |
| `grammar.section.words` | Words |
| `grammar.section.related` | Related topics |
| `grammar.rule` | Rule |
| `grammar.a11y.rule` | Grammar rule: %@ (a tense title) |
| `grammar.unavailable` | Download Greek to read this topic. |
| `credits.dataSources.greekGrammar` | Greek grammar notes: LibreDict (CC BY-SA 4.0) |

- Reused: E3's `wordLists.level.*` (Α1 in Greek), E5's `drill.practise` and `ConjugationTense.title`, E4's `learn.learnLanguage.title` and its Yes and No, 0237's `welcome.done`.
- Composed Arabic strings start with U+200F, and Greek inside them is wrapped in FSI…PDI (#119). The " · " separator is not translated.
- `testEveryCatalogKeyIsTranslatedInEveryShippedLanguage` covers the keys.

### Code map

| Path | Change | Ticket |
|---|---|---|
| `Scripts/grammar_schema.sql` | New: the DDL | #171 (or earlier, Open question 2) |
| `Scripts/build_grammar.py` | New step: parse, render, gates, review document, `--standalone`, `--self-check`; in `STEPS` | #171 |
| `Scripts/build_dictionaries.py` | `STEPS`; no format bump: 0237 T1 put the empty grammar tables into format 4 | #171 |
| `Scripts/packs.json` | Grammar rows to `ell` and `eng-lists` | #171 |
| `Scripts/fixtures/grammar/` | Self-check topics | #171 |
| `Scripts/data/grammar/eng/ell-*.md` (17), `Scripts/data/grammar/rus/ell-*.md` (17), `Scripts/data/grammar/reviewed.tsv`, `Scripts/data/grammar/README.md` | Content, review hashes, authoring brief and license | #173 |
| `Scripts/reports/grammar-review.md` | Written by the build, committed | #171, #173 |
| The Greek pack asset and every file's format (0237) | Rebuilt and cut | #171, #173 |
| `DictApp/DictApp/Models/Learning.swift` | `GrammarTopicSummary`, `GrammarTopic`, `GrammarLink`, `GrammarDocument`, `GrammarBlock`, `GrammarExample` (#172); `GrammarClass`, `GrammarSubject`, `GrammarLinks` (#174); the tense filter for `ConjugationPlanner` (#172) | #172, #174 |
| `DictApp/DictApp/Services/DatabaseService.swift` | `grammarTopics`, `grammarTopic`, `grammarLinks`; `entry(headword:lang:sourceOrder:)` extracted from E3 | #172 |
| `DictApp/DictApp/ViewModels/LearnViewModel.swift` | The topic count; `GrammarTopicsViewModel`, `GrammarTopicViewModel`; `ConjugationRunViewModel`'s `.tenses` mode (#172) and `ruleTopic` (#174) | #172, #174 |
| `DictApp/DictApp/Views/LearnView.swift` | The Grammar section, `GrammarTopicsView`, `GrammarTopicView` and its block views | #172 |
| `DictApp/DictApp/ViewModels/DefinitionViewModel.swift`, `Views/DefinitionView.swift` | `grammarTopics` and the Grammar section; `\.allowsPractise`, which hides E5's Practise button | #174 |
| `DictApp/DictApp/Views/ExerciseView.swift` | The Rule button and sheet | #174 |
| `DictApp/DictApp/Views/CreditsView.swift`, `Resources/Localizable.xcstrings` | The credit line; the keys | #172, #173 |
| `DictApp/DictAppTests/DictAppTests.swift` | The unit classes in the Test plan | all |
| `DictApp/DictAppUITests/TestCases/GrammarFlowTests.swift`, `PageObjects/GrammarPage.swift`, `TestHelpers/AccessibilityIdentifiers.swift`; additions to `ConjugationDrillFlowTests`, `ArabicLocalizationTests`, `GreekLocalizationTests`, `iPadSpecificTests` | UI tests (a synchronized folder, no Xcode step) | #172, #174 |
| `docs/specs/0000-overview.md`, `0129-dictionary-file.md` | Screens, Code map, Bundled data, Localization, tests; 0129's E6 line | each PR |
| `Scripts/data/grammar/eng/ell-aorist-irregular.md`, `rus/ell-aorist-irregular.md`; `Scripts/build_grammar.py` (the cap, a self-check case); the Greek pack; `grammar-review.md` | The list of "Irregular aorists (#363)" | #363 |
| `Scripts/data/grammar/eng/ell-aorist-irregular.md`, `rus/ell-aorist-irregular.md` (the `words` line: καταστρέφομαι, πλένομαι, συμπεριλαμβάνομαι after στέκομαι); `GrammarContentTests.testIrregularAoristsListsTheApprovedVerbs` (87); `grammar-review.md`; `CHANGELOG.md`; the Greek pack of #371 | Three verbs from P2 to P1 | #371 |
| `Scripts/build_grammar.py` (`MAX_RULE_WORDS`, `EXAMPLES`, the shared-Greek gate; `CONTENT` the 17 topics, without `ell-cases`), `Scripts/fixtures/grammar/` (the limit, shared-Greek and four-case cases; the valid topic with 5 examples) | The limits and the gates | #348, #354 |
| `Scripts/data/grammar/eng/*.md`, `rus/*.md` (the 17 longer; `ell-articles.md` the merged Articles, gender and cases and `ell-cases.md` deleted (#354, 2026-12-02); Noun endings' pointer sentence and `topics`; `order` as in 2.0.0), `reviewed.tsv` (34 hashes: 29 kept, 5 new; the Russian `ell-negation-questions` gains the sentence on the genitive after a negation), `README.md` (the brief: the limits, the shared Greek, about 130 words for an English rule; 17 topics, the four cases in Articles, gender and cases); `grammar-review.md`; the Greek pack | The content | #348, #354 |
| `DictAppTests.swift`: `GrammarDocumentTests` (the limits: 34 texts, at most 145 words, 5 to 7 examples), `GrammarFileTests` (the 17 ids), `GrammarContentTests` (`testRussianTextsHaveTheRussianWatchOut`, `testEveryLanguageSharesTheGreek`, `testArticlesAndCasesTopic` in place of `testFourCasesTopic`), `GrammarLinksTests`, `DefinitionViewModelGrammarTests`, `GrammarTopicsViewModelTests` (the subtitle; the merged topic's Russian title), `LearnViewModelTests` (17). UI: `GrammarFlowTests`, `GreekLocalizationTests`, `ArabicLocalizationTests`, `GrammarPage` and `AccessibilityIdentifiers` comments (17 topics, 5 to 7 examples, Articles, gender and cases second) | The tests | #348, #354 |
| `docs/specs/0131-learning.md` (back to master's "Topics · 17" and "all 17 A1 topics"; PR #402's 18 and its History line go), `CHANGELOG.md` (the #354 line: the four cases join Articles and gender, no 18th topic) | | #348, #354 |

No app code for #348 and #354: the count, the subtitle, the Learn row and the topic screen read the data, and the count stays 17. `metadata/*.md` says "17 A1 topics", which stays right (Release, Behaviour).

**No new Swift file**, so no Xcode step and no `project.pbxproj` edit: every type goes into files on master or added by the Xcode step of 2026-11-04 (`Learning.swift`, `LearnViewModel.swift`, `LearnView.swift`, `ExerciseView.swift`). The Python, SQL, Markdown and TSV files are outside every target. `INFOPLIST_KEY_CFBundleDisplayName` stays `LibreDict`. No new dependency, entitlement or Info.plist key. E6 makes no network call.

### Tickets, order and sizes

Sizes are pipeline days: development, QA on the four simulators, review and the daily merge.

| Ticket | Scope | Needs | Size | Stream |
|---|---|---|---|---|
| #171 Format and build | `grammar_schema.sql`, `build_grammar.py` (parse, render forms, gates, links, `data_source`, review document, the `reviewed.tsv` gate per text, the required `rus` texts and their script check, `--standalone`, `--self-check`), `STEPS`, `packs.json`, rebuild and cut (no format bump, T1 has the tables), `GrammarFileTests` | Approval; 0237 T1 (`packs.json`, the cut); E3 #152 for the list words in the report | M, 1.75 | Data |
| #173 Content | The 17 topics in English and in Russian (with the Russian-specific Watch out items), `README.md`, the Credits line, the two review passes with kyukhin, corrections, `reviewed.tsv`, the rebuild; `GrammarContentTests`, and `testGreekGrammarIsInTheGreekPack` asserting the 17 topics | Drafting: approval only. The rebuild: #171 | M, 1.5 (plus kyukhin's review of both languages) | Drafting outside the four streams (Open question 4); the rebuild on Data |
| #172 Reader | Learn home section, Grammar screen, topic screen (parser, tables through `InflectionSectionView`, examples, Watch out, words, related, Reading Mode, Arabic), Practise for tenses with "Learn Greek via English?", the explanation language from the via, reads, strings, `GrammarFlowTests`, the language and iPad tests | Develops on fixtures from the DDL; UI tests need #173's content; Practise needs E5 #168 and #169, E4 #158 | M–L, 2.5 | UI |
| #174 Links | `GrammarClass`, `GrammarLinks`, the Definition section, `\.allowsPractise`, the Rule button and sheet, their tests | #172; E5 #168 | M, 1.25 | UI, after #172 |

- In all: 7 stream-days, plus kyukhin's review. Order: #171 first (or its DDL earlier), then #172 and #173 in parallel, then #174, as the epic says.
- **Calendar** (window 11-20 to 11-27):
  1. From approval: #173's texts drafted from this spec; kyukhin's first review pass (text, examples, written tables) before 11-20 (Open question 4).
  2. 11-20 to 11-21: #171 on the first free data stream; #172 starts on a UI stream against fixtures.
  3. About 11-22: #173 applies the first pass, rebuilds, and sends the rendered forms tables for the short second pass.
  4. About 11-23: #173 merges with `reviewed.tsv`; #172 merges after E5's #168.
  5. About 11-25: #174 merges. 11-26 and 11-27 are slack.
- **The risk** is kyukhin's review: if both passes happen after 11-20, #173 merges about 11-25 and the slack is gone.
- **If late** (checkpoint 11-24), nothing is cut, E6 included: the release date moves (Decisions, Open question 5).
- Learning pairs (kyukhin, 2026-11-04) add no day: #172 asks for the via instead of the UI language and tests the fallback line, inside its 2.5. The limited Greek via Russian (kyukhin, 2026-11-04) adds 0.75: #173 +0.5 (17 Russian texts with the Russian-specific Watch out items, a second review language), #171 +0.25 (the `rus` texts required and checked, review hashes per text); #172 reads `rus` through the same via and does not grow. kyukhin's review grows by the Russian texts.

#### Epic #345 (2.2.0)

Order (#345): #348 and #354 first, so every translation is made once; then #349; then #350 and #175 (#176 too, outside this order). The sizes after #354 are rough, until their own spec updates.

| Ticket | Scope | Needs | Size | Stream |
|---|---|---|---|---|
| #348 Longer topics | The limits and the shared-Greek gate in `build_grammar.py`, their self-check cases, the limits in the Swift tests; the 17 topics in English and Russian, 6 or 7 examples each and fuller rules where they help (34 texts); the authoring brief; the review, `reviewed.tsv`, rebuild and cut; the four `GrammarContentTests` the plan names but the code lacks (Open question 11) | Approval | M, 1.75 (plus kyukhin's review) | Drafting outside the streams; the rebuild on Data |
| #354 The four cases, in Articles | Since the merge (kyukhin, 2026-12-02): `ell-articles` rewritten as Articles, gender and cases in English and Russian from the two reviewed topics, `ell-cases` deleted; `CONTENT` and the orders back to 2.0.0's; Noun endings' pointer sentence and `topics`; the four-case self-check case kept; the reviewer reads the four changed texts' new lines; the Russian Negation and question words gains the moved sentence on the genitive after a negation; 34 hashes, 29 kept and 5 new; the rebuild and cut; 17 in the unit and UI tests and in 0131; `testArticlesAndCasesTopic` | #348's limits; one PR with #348 | S–M, 0.75 spent on PR #402; the merge adds about 0.5 (S) | With #348 |
| #349 Pairs and reader | Greek via Spanish and via Arabic; Arabic topic text right to left | #348 and #354 | M–L, about 2.5 | UI |
| #350 Spanish and Arabic texts | The 17 A1 topics in Spanish and Arabic (34 texts) | #349 | M, about 2 (plus kyukhin's review) | Drafting outside the streams; the rebuild on Data |
| #175 A2–B1 | 8 topics in four languages (32 texts) | #348; #349 for Spanish and Arabic | L, about 3 (plus kyukhin's review) | Data, then UI |

- #348 and #354 share one branch and one PR (`Closes #348`, `Closes #354`): one review document, one `reviewed.tsv`, one pack cut, and #354 needs #348's limits. 2.5 stream-days, plus kyukhin's review of 36 texts: about 25 to 35 new Greek sentences across the 17 topics, and the four cases. The merge (2026-12-02) adds about 0.5 on the same branch and a short review of four texts' changed lines, with no new Greek.
- **Calendar**: drafting and both review passes can start at approval, beside the 2.1.0 drill work; the merge waits for `release/2.1` (Open question 7). 2.2.0 has no date yet.
- **The risk** is again kyukhin's review; the review document's diff limits it to the new Greek and the changed explanations.

## Test plan

Unit classes go in `DictAppTests.swift`; async tests and mostly-async classes are `@MainActor` (#229). Classes that read real topics read the Greek pack through `PackFixtures`; made-up rows use `TestDictionary.make(rows:)` and `grammar_schema.sql`. UI suites run one per `xcodebuild` run on the four-simulator matrix (iPhone and iPad, iOS 17.5 and 27.2), with the app uninstalled before each, `-resetData`, `-skipWelcome` and `-installPacks ell`.

| Acceptance criterion | Test |
|---|---|
| #133, #173, #348: every topic has a rule of at most 145 words (120 before #348), a table, 5–7 examples (3–5 before) with translation, "Watch out" and links; the build checks both limits | Build gates (Build step): `the rule has 146 words, at most 145`, `4 examples, needs 5 to 7`. `build_grammar.py --self-check` (one invalid fixture topic per gate fails with its reason; since #348 a rule of 146 words and 4 or 8 examples fail, 145 words and the valid topic's 5 examples pass). Unit `GrammarDocumentTests.testRuleWordCountMatchesTheBuild` (every text of the shipped pack, 34, has 1 to 145 words, counted as the build counts) and `testShippedTopicsParse` (every shipped text: a rule, 1–3 tables, 5–7 examples each with a translation, 1–2 Watch out items, in that order); the build's link gate (at least one word or topic link). UI `GrammarFlowTests.testTopicStructure` (5–7 `grammar_example_*`). These tests were named `testEveryTopicHasTheStructure` here before #348 |
| #173, #354: 17 A1 topics, in Content's order; since the merge (kyukhin, 2026-12-02) no `ell-cases` | Unit `GrammarFileTests.testGreekGrammarIsInTheGreekPack` (below: the 17 ids of Content in order, `ell-articles` second and right before `ell-noun-endings`, no `ell-cases`, all A1, each with an `eng` and a `rus` text; named `testSeventeenA1TopicsInOrder` here before #348) |
| #133, #171: verb tables are rendered from the paradigm data | `--self-check` (γράφω's aorist, future and imperative, σπίτι's cases, καλός by gender, from the kaikki sample; the cell rule: έγραψαν / γράψανε, γράψτε, θα πάνε, and αγαπάω's present αγαπάω … αγαπάνε). Unit `GrammarContentTests.testFormsTablesMatchTheParadigms` (every forms table of the pack, by its comment: each cell equals `ConjugationTense.forms` of `ParadigmLayout.voiceForms`, or #144's nominal cell, after the build's cell rule (the first form and the -ουνε, -ανε variants; an -άω verb's first set), joined with " / "; the row labels (the persons' pronouns, or the case and number) and exactly one column per word or gender in the header and every row), `testTopicsWithTensesHaveNoTypedTable` (a pipe line as the build reads it, leading spaces allowed; both added by #348, Open question 11) |
| #171: a topic edit shows as a readable diff and lands in the app after a rebuild | The Markdown source and `grammar-review.md` diffs in the PR; `build_dictionaries.py --verify` and `cut_packs.py --verify` (0237). Unit `GrammarFileTests.testPackHoldsTheSourceTopics` (every `Scripts/data/grammar/eng/*.md`, read through `#filePath`, has its topic, title and link rows in the pack). QA: change a word in a topic, rebuild, see it on the topic screen |
| #171: added size under 1 MB | Build gate (`dbstat`). Unit `GrammarFileTests.testGrammarTablesUnderOneMegabyte` |
| 0237: Greek grammar in the Greek pack | Unit `GrammarFileTests.testGreekGrammarIsInTheGreekPack` (the pack has the 17 topics; the bundle and the stub have the three tables, empty; no other pack has a Greek topic or the credit): #173's, since #171 lands it relaxed to the source topics, none before #173, and #173 asserts the 17. `testLinksResolve` (every word link is a Greek → English headword in the pack, every topic link a topic, every tense a `ConjugationTense`, every class known), `testGrammarDataSourceRow` (`libredict-grammar-ell`, CC BY-SA 4.0, once the pack has topics; none before #173) |
| #133, #173, #348, #354: Greek examples and tables reviewed by kyukhin (LLM-assisted) before merge | Build gate on `reviewed.tsv` (the committed pack is built without `--allow-unreviewed`). Unit `GrammarContentTests.testEveryTopicIsReviewed` (sha256 of each stored title and body, in each explanation language, is in `reviewed.tsv`, read through `#filePath`; 34 texts, 4 of them reviewed again after the merge). The #173 PR, and the #348/#354 PR, name kyukhin's review dates; History records them |
| #173: no copied third-party text | Review: the authoring brief in `README.md`, kyukhin's review, and the PR's statement that no source text was given to the drafting LLM |
| #172: topics are listed by level and open | UI `GrammarFlowTests.testTopicsByLevel` (`-learningLanguages ell`: `learn_grammar_row` reads 17; since #297 no `grammar_level_A1`, `grammar_subtitle` reads "17 topics · A1", `grammar_topic_row_ell-alphabet` first, `…_ell-articles` after it and before `…_ell-noun-endings`, no `…_ell-cases` (#354), and `…_ell-imperative` last, then `grammar_coming_soon` reads "A2 · Coming soon"; a tap on a topic opens `grammar_topic`). Unit `LearnViewModelTests.testGrammarRowOnlyWithTopics` (Greek with the pack: 17; English: hidden; Greek with the stub: hidden) |
| #297 (kyukhin, 2026-11-10): Greek's Grammar shows 17 topics without a header and an "A2 · Coming soon" row at the end, in five languages | Unit `GrammarTopicsViewModelTests.testOneLevelHasNoHeader` (pure `layout`: A1 only: no headers, subtitle 17 and A1, coming soon A2; A1 and A2: headers, subtitle without a level, no coming soon; C2 as the only level: no coming soon), and the subtitle test ("17 topics · A1"). UI `GrammarFlowTests.testTopicsByLevel` (above), `GreekLocalizationTests.testGrammarInGreek` (the row reads "17 θέματα", the subtitle holds Α1 and the row Α2), `ArabicLocalizationTests.testGrammarTopicRightToLeft` (the row mirrored, its value 17 or ١٧); the catalog test |
| #297: the "Coming soon" row is not a button for VoiceOver | UI `GrammarFlowTests.testComingSoonIsNotAButton` (`grammar_coming_soon` is static text, no button with its id; a tap pushes nothing) |
| #295: the Grammar section on Greek's tab holds the topics and Conjugation | 0131's `PairTabsTests.testGrammarSectionPerLanguage` |
| #172: the topic screen shows rule, table, examples, Watch out, links | Unit `GrammarDocumentTests` (pure): `testRuleParagraphsAndLists`, `testPipeTableWithAndWithoutRowHeaders`, `testFormsCommentIsSkipped`, `testExamplesAreTwoLineItems`, `testWatchOut`, `testUnknownLinesBecomeParagraphs`, `testGreekRunsCarryTheGreekLanguage`, `testRuleWordCountMatchesTheBuild`. UI `GrammarFlowTests.testTopicStructure` (`ell-aorist-regular`: `grammar_cell_1_0_0` reads έγραψα, 5–7 `grammar_example_*` (3–5 before #348), `grammar_watch_out`, `grammar_practise_button`, `grammar_related_ell-aorist-irregular`) |
| #172: word links open the Definition; topic links open the topic | UI `GrammarFlowTests.testWordLinkOpensDefinition` (`grammar_word_γράφω` → `definition_view` for γράφω; History records it), `testRelatedTopicOpensTopic`. Unit `GrammarTopicViewModelTests.testWordsResolveInDictionaryOrder` (the first Greek dictionary of the order, enabled first; the short meaning) |
| #172: "Practise" opens the drill for that tense | Unit `ConjugationPlannerTests.testTenseRunAsksOnlyThoseTenses` (aorist, Greek A1's pool, 100 seeds: every facet is `aorist` in the verb's main voice), `testTenseRunRaisesTheLevelForItsTense` (imperfect with tenses up to A1: B1, imperfect only), `testEveryA1TopicHasQuestions`, `testTenseRunWithoutCheckedListsUsesGreekA1` (Open question 1). `GrammarTopicViewModelTests`: `testPractiseStartsWhenGreekIsLearned`, `testPractiseAsksToLearnGreek`, `testNoCancels` (no card, no log row, languages unchanged), `testYesLearnsGreekThenStarts`, `testNoPractiseWhenNotAllowed`, `testPractiseWithoutListsAsks` (no Greek list checked: the question; "Greek A1" starts the drill on Greek A1's verbs; "Choose lists" opens New words from, with no card and no log row). UI `GrammarFlowTests.testPractiseOpensTheDrillForThatTense` (`-learningLists ky-ell-a1 -drillLength 3 -learningSeed 1`: `exercise_view`; every `drill_prompt_tense` starts with "Aorist"), `testPractiseAsksLearnGreekFirst` (no learned language, the topic opened from γράφω's Definition: the alert; No: no `exercise_view`) |
| #174: γράφω links to the present and aorist topics; a noun links to articles and endings | Unit `GrammarClassTests` (pure: `conjugation(ofPresent:)` of γράφω, δουλεύω, ακούω, λέω, τρώω → `verbConj1`, of αγαπάω, αγαπώ, μπορώ, οδηγώ → `verbConj2`, of ζω → `verbConj1` (the content lists it); `classes` of the tables of έρχομαι, θυμάμαι → `verbPassive`, of πάω (πηγαίνω's table) → `verbConj1`, of σπίτι, Αθήνα → `noun`, of καλός → `adj`; a noun entry without a table → `noun`; a verb without one → none). `GrammarLinksTests` (pure, fixed links): `testBehaviourTable` (every row of the Behaviour table), `testListedWordWinsItsTenses` (πηγαίνω, έχω, ζω), `testTenseNeedsTheVerbsForms` (έχω: no aorist topic), `testLinkedTableLemmaCounts` (πάω via πηγαίνω), `testOrder`. `DefinitionViewModelGrammarTests` (real pack): `testVerbLinksToItsTenseTopics` (γράφω from El–En · FD and El–En · WN: `ell-present-1` and `ell-aorist-regular` among them), `testNounLinksToArticlesAndEndings` (σπίτι), `testEnglishEntryHasNone`, `testNoneWithoutTheGreekPack`. UI `GrammarFlowTests.testDefinitionLinksOfGrafo` (search γράφω: `definition_grammar_topic_ell-present-1` and `…_ell-aorist-regular`; a tap opens the topic), `testNounLinksToArticlesAndEndings` (σπίτι) |
| #174: "Rule" in the drill opens the right topic | Unit `GrammarLinksTests.testRuleTopicForDrillFacets` (γράφω aorist → `ell-aorist-regular`; πηγαίνω aorist → `ell-aorist-irregular`; αγαπάω present → `ell-present-2`; έχω present → `ell-eimai-echo`; έρχομαι `aorist.passive` → `ell-aorist-irregular`; θυμάμαι's passive facets, γράφω `present.passive` and `aorist.passive`, and any imperfect → none). UI `ConjugationDrillFlowTests.testRuleOpensTheTensesTopic` (Practise on γράφω, `-learningAnswerHints`: answer; `drill_rule_button` opens `grammar_sheet` with the topic of the question's tense and no `grammar_practise_button`; a word link there shows no `drill_practise_button`; Done: back on `exercise_feedback`, Continue goes on), `testNoRuleWithoutATopic` (tenses up to B1: an imperfect question has no `drill_rule_button`) |
| kyukhin 2026-11-04 (pairs): explanations in the via language; a via without texts shows English with a line | Unit `GrammarTopicsViewModelTests.testExplanationLanguageIsTheVia` (Greek via English, in each UI language: `eng` texts and no note; Greek via Russian (the limited pair): `rus` texts and no note; a made-up via without texts: the `eng` texts with the note, never the `rus` ones; Greek not learned: Greek's default via; the Russian title of `ell-articles` is the merged one, «Артикли, род и падежи»), `GrammarTopicViewModelTests.testEnglishNoteOnAFallbackTopic` (that via, the topic opened alone as from Definition: its `eng` text with the note), `GrammarTopicViewModelTests.testWordMeaningsInTheVia` (the Words rows use 0131's `meanings`) |
| kyukhin 2026-11-04: Greek via Russian reads the grammar in Russian, with Russian-specific Watch out items | Unit `GrammarContentTests.testRussianTextsHaveTheRussianWatchOut` (added by #348, which rewrites these texts (Open question 11): 17 Russian texts; the Russian Watch out of `ell-eimai-echo` names είμαι and έχω; of `ell-articles`, since the merge (#354), the four cases, not six («Падежей четыре, а не шесть», винительный, предложный, творительный, στο σπίτι, με τον φίλο μου) and an article before a name (Η Μαρία μένει εδώ), while το πρόβλημα, which it named until then (the 2026-11-07 review dropped θέμα and όνομα), moves to the Russian rule and to `testArticlesAndCasesTopic` (Open question 13); of `ell-possessives` the article before a noun with μου; of `ell-negation-questions`, since the merge (#354), no genitive after a negation (Δεν έχω χρόνο); no `ell-cases` entry), `testEveryLanguageSharesTheGreek` (#348, below; it replaces `testRussianTextMatchesTheEnglishShape`, which the code never had). UI `GrammarFlowTests.testGreekViaRussianReadsRussian` ("17 тем"; `-AppleLanguages (ru) -learningLanguages ell:rus`: `grammar_rule` and the example translations are Cyrillic, no `grammar_english_note`; with `-learningLanguages ell:eng`, the same topic in English) |
| #133, #172: UI in 5 languages, explanations in English; Arabic right to left; iPhone and iPad, iOS 17.5 and 27.2 | `testEveryCatalogKeyIsTranslatedInEveryShippedLanguage`. UI `ArabicLocalizationTests.testGrammarTopicRightToLeft` (Arabic headings; the rule and the table laid out left to right; link rows mirrored), `GreekLocalizationTests.testGrammarInGreek` (`grammar_subtitle` holds Α1 since #297, Greek headings, English topics, no `grammar_english_note`: Greek via English explains in English), `iPadSpecificTests.testGrammarTopicOnIPad` (a centred column at most 700 pt wide, landscape); every suite above on the matrix |
| Reading Mode on a topic | UI `GrammarFlowTests.testReadingModeOnTopic` (`reading_mode_toggle` on the topic's toolbar switches to its "on" label, and back) |
| Credits | UI `GrammarFlowTests.testCreditsListsGrammar` (`credits_greek_grammar` through `settings_credits_link`) |
| #363: "Irregular aorists" lists the irregular aorists of the Greek lists, as kyukhin approved them | Build gates: the cap for every other topic (a self-check case), the link gate, equal front matter in `eng` and `rus`, `reviewed.tsv` unchanged. Unit `GrammarContentTests.testIrregularAoristsListsTheApprovedVerbs` (the pack's word links of `ell-aorist-irregular` are the approved list, in order; each a drill verb of the three lists with an aorist in its main voice, so a typo fails; ξέρω aside; επιμένω, προβάλλω, περιμένω and απέχω read right since #378) |
| #363: a listed verb gets Irregular aorists, not the regular aorist, on Definition and in the drill's Rule | Unit `GrammarLinksTests.testRuleTopicForDrillFacets`, extended (μαθαίνω `aorist.active` and γίνομαι `aorist.passive` → `ell-aorist-irregular`; γράφω still the regular one), `DefinitionViewModelGrammarTests.testVerbLinksToItsTenseTopics`, extended (μαθαίνω: `ell-aorist-irregular`, no `ell-aorist-regular`). QA: Irregular aorists opens in under 100 ms with its 84 words (iPhone 15 Pro simulator, iOS 17.5, median of 5) |
| #348: a topic's Greek is the same in every explanation language, so it is written and reviewed once | Build gate (Shared Greek) and its `--self-check` cases (a differing example line or forms block fails; a different forms `title` passes). Unit `GrammarContentTests.testEveryLanguageSharesTheGreek` (every topic of the shipped pack: the Greek lines of its examples, in order, trimmed and NFC as the build compares them, and its `<!-- forms … -->` comments are equal in each explanation language) |
| #354 (merged, kyukhin 2026-12-02): the Grammar list shows Articles, gender and cases second and no topic of its own for the cases; A1 has 17 topics | UI `GrammarFlowTests.testTopicsByLevel` (above; the row `grammar_topic_row_ell-articles` reads the merged title, "Articles, gender and cases"; no `grammar_topic_row_ell-cases`), `GreekLocalizationTests.testGrammarInGreek` ("17 θέματα"). Unit `GrammarFileTests.testGreekGrammarIsInTheGreekPack`, `LearnViewModelTests.testGrammarRowOnlyWithTopics` (above) |
| #354: the merged topic names the three genders and the four cases with an example each, and shows the definite article in the four cases, the indefinite article and φίλος in the four cases; kyukhin reviewed its Greek | Unit `GrammarContentTests.testArticlesAndCasesTopic`, in place of `testFourCasesTopic` (the shipped pack: `ell-articles` is A1, second (`ord` 2), class `noun`, no tense, words ο, το, ένας, φίλος, related `ell-noun-endings`, `ell-se-prepositions`, `ell-possessives`; the pack has no `ell-cases` topic, text or link, and `ell-noun-endings` lists `ell-articles` first; in `eng` and in `rus` the rule names the three genders (masculine, feminine, neuter; мужск-, женск-, средн-) and the four cases (nominative, genitive, accusative, vocative; именительн-, родительн-, винительн-, звательн-), and the Russian rule holds το πρόβλημα (Open question 13); 7 examples; three tables, in this order: the written definite article, whose row headers are the four cases, singular then plural, and whose cells, by gender, are ο η το, του της του, τον τη / την το, no article, οι οι τα, των των των, τους τις τα, no article; the written indefinite article, whose cells hold ένας, έναν, μία, μια, ένα; φίλος's forms table, whose cells equal the pack's nominal cells of φίλος (#144), φίλου and φίλε among them). `--self-check` (the four-case noun block renders its vocative row). An example for each case and gender, and the Greek: kyukhin's review of the changed lines, and `testEveryTopicIsReviewed` |
| #354: a Greek noun's Definition links the merged topic and Noun endings, and nothing links `ell-cases` | Unit `GrammarLinksTests.testBehaviourTable` (its fixed content as in 2.0.0, without `ell-cases`; σπίτι, Αθήνα, φίλος: `ell-articles`, `ell-noun-endings`; ώρα adds `ell-numbers-time`), `DefinitionViewModelGrammarTests.testNounLinksToArticlesAndEndings` (σπίτι: the two, titled with the merged title and "Noun endings: nominative and accusative") and `testBehaviourRowsOnThePack` (Αθήνα, φίλος, ώρα, νερό), on the real pack. UI `GrammarFlowTests.testNounLinksToArticlesAndEndings` (σπίτι: `definition_grammar_topic_ell-articles` above `…_ell-noun-endings`, no `…_ell-cases`; a tap on the first opens the merged topic) |
| #348, #354: the longer topics open as fast and fit the screen | QA: the longest topic and `ell-articles` open in under 100 ms (iPhone 15 Pro simulator, iOS 17.5, median of 5); `ell-articles` on iPhone and iPad at the largest text size, in English, Russian and an Arabic UI: its three tables use #144's fallbacks, with no sideways scroll |
| kyukhin 2026-12-01: grammar ships in 2.2.0; since the merge (2026-12-02) the store texts' "17 A1 topics" stay right | Review: the #348/#354 PR merges after `release/2.1` forks (Open question 7) and leaves `metadata/*.md` unchanged; 2.2.0 needs no change there for the count |
| Offline | Review: no networking API in the diff |
| Performance | QA: a topic opens in under 100 ms and a Definition's grammar lookup adds under 10 ms (iPhone 15 Pro simulator, iOS 17.5, median of 5), recorded in History |

## Open questions

1. **Practise with no Greek list checked.** Resolved 2026-11-04: ask the user (Decisions).
2. **When the grammar tables reach the schema.** Resolved 2026-11-04: with #240, empty (Decisions).
3. **License and credit of the grammar text.** Resolved 2026-11-04: CC BY-SA 4.0, credited on the Credits screen opened under the version (Decisions).
4. **Content before the window.** Resolved 2026-11-04: drafted right after approval, outside the streams (Decisions).
5. **Cut order if late.** Resolved 2026-11-04: nothing is cut; the release date moves instead (Decisions).
6. **The Irregular aorists list (#363).** 0132's Open questions 12 (the topic as the list), 13 (the groups) and 15 (related topics).
7. **When #348 and #354 merge.** Resolved (kyukhin, 2026-12-01): draft and review now; merge right after `release/2.1` forks. The app's catalog pins the Greek pack, so a merge to master before `release/2.1` forks would put the longer topics and The four cases into 2.1.0, against the 2.2.0 plan. Recommendation: draft and review now; merge right after the fork, with the pack cut on master's latest `ell` (the drill tickets cut it too).
8. **The four cases on every noun's Definition.** Resolved (kyukhin, 2026-12-01): class `noun`. With class `noun`, every Greek noun lists three topics: Articles and gender, The four cases, Noun endings. Without it, the topic is reached only from the Grammar list and its related topics. Recommendation: class `noun`, since the Definition table it sits under shows the four cases. Since the merge (kyukhin, 2026-12-02) the question is gone: the merged topic keeps Articles' class `noun`, and every Greek noun lists two topics, as in 2.0.0.
9. **Authoring targets that are not gates.** Resolved (kyukhin, 2026-12-01): the brief asks for 6 or 7 examples and about 130 words at most for an English rule. (a) The gate takes 5 to 7 examples, and 16 of the 17 topics already have 5, so the gate alone does not make them longer. (b) The gate is 145 words in every language, and a Spanish text usually runs longer than its English one. Recommendation: the authoring brief asks for 6 or 7 examples per A1 topic and about 130 words at most for an English rule, so #350 never forces the English to shrink; the gates stay as decided, and the review document prints each text's figures. Russian and Arabic usually run shorter than English and need no target.
10. **Shared Greek as a gate.** Resolved (kyukhin, 2026-12-01): yes, a gate. It ties every later language to the examples written now. Recommendation: yes. The Greek is then reviewed once, and each language's own needs go into its rule and Watch out, which stay free.
11. **Tests this plan names that the code lacks.** Resolved (kyukhin, 2026-12-01): #348 adds all four missing tests: the Russian Watch out test, `testEveryLanguageSharesTheGreek` (in place of `testRussianTextMatchesTheEnglishShape`), `testFormsTablesMatchTheParadigms` and `testTopicsWithTensesHaveNoTypedTable`, which grows #348 to 1.75. `GrammarContentTests.testRussianTextsHaveTheRussianWatchOut`, `testRussianTextMatchesTheEnglishShape`, `testFormsTablesMatchTheParadigms` and `testTopicsWithTensesHaveNoTypedTable` do not exist; `testEveryTopicHasTheStructure` and `testSeventeenA1TopicsInOrder` exist under other names (the Test plan now names those). The build gates cover the typed-table rule and the rendering, but nothing checks the Russian Watch out items, and #348 rewrites those texts. Recommendation: #348 adds the Russian Watch out test and `testEveryLanguageSharesTheGreek`, inside its 1.5; #354's `testFourCasesTopic` checks φίλος's table against the pack; the general forms cross-check and the typed-table test go to a small ticket of their own, or out of the plan.
12. **The merged topic's title (#354, 2026-12-02).** Resolved (kyukhin, 2026-12-02): "Articles, gender and cases", «Артикли, род и падежи». The draft was "Articles and cases", «Артикли и падежи». It drops "gender", which is the rule's first point and the old title's word: a learner who looks for the gender of σπίτι reads the title on every noun's Definition and in the Grammar list. "Articles, gender and cases", «Артикли, род и падежи», says all three in 26 characters, shorter than "Present tense: first conjugation" (32), which the list already has. Recommendation: "Articles, gender and cases", «Артикли, род и падежи». The id stays `ell-articles` either way; the title changes Noun endings' pointer sentence, the tests' titles and the review document only.
13. **The second Russian Watch out item (#354, 2026-12-02).** Resolved (kyukhin, 2026-12-02): (b). The merged topic has room for two items, and "four cases, not six" is one, so one of kyukhin's two Russian items of Articles (2026-11-04) leaves the Watch out: (a) the gender by the article, not by the Russian word (το πρόβλημα, το νερό, η θάλασσα); or (b) the article before a name (Η Μαρία μένει εδώ), with την's ν rule. With (a), the Russian text no longer explains the τη / την of the first table, which the English text does. Recommendation: (b), the same item as in English, and the Russian rule's gender sentence gains a clause from (a), «*το πρόβλημα* среднего рода, хотя «проблема» женского», reviewed wording, moved; `testRussianTextsHaveTheRussianWatchOut` then pins Η Μαρία μένει εδώ in the Watch out, and `testArticlesAndCasesTopic` pins το πρόβλημα in the rule. With (a), the pins swap and την's ν is not explained in Russian.
14. **A genitive row for ένας, μία, ένα (#354, 2026-12-02).** Resolved (kyukhin, 2026-12-02): the two reviewed rows; ενός, μιας go to #175, noted on that issue. The definite article table has the four cases; the indefinite one has the nominative and the accusative, as reviewed. Its genitive (ενός, μιας, ενός) would be new Greek for the reviewer, and an A1 learner rarely needs it; the vocative has no article. Recommendation: keep the two reviewed rows; #175's genitive topic can add ενός.

## History

- 2026-11-04: First draft. Aligned with 0130, 0131, 0132 and 0237 as kyukhin approved them on 2026-11-04. Applies 0237's rule (Greek grammar in the Greek pack) and adds two small extensions to E5: Practise for a topic's tenses, and the Rule button.
- 2026-11-04: Learning is chosen as a language pair (kyukhin, 0131): topics are explained in the via language of the language taught (`grammarTopics(lang:explainLang:)` gets the via, not the UI language); a via without texts falls back to English with the "explained in English" line, which 2.0 (Greek via English only) never shows; Words rows show their meaning in the via; "Learn Greek via English?". The cut order is replaced by "nothing is cut". No size change.
- 2026-11-04: Approved by kyukhin.
- 2026-11-04: Greek via Russian is offered as a limited pair (kyukhin, 0131): all 17 topics get Russian texts (`Scripts/data/grammar/rus/`) with Russian-specific Watch out items, required and checked by the build and reviewed with the English ones; Greek via Russian, and a Russian UI's default, read them; Words rows use the pair's meanings language (English). #171 +0.25, #173 +0.5 (7 days in all), plus the Russian review.
- 2026-11-04: Small fix after approval, for the Russian texts (#173): the build rules follow each file's explanation language. Translation lines are checked against that language's script (Cyrillic for `rus`), and rendered row headers and default captions come in that language. Greek text is also checked for Cyrillic lookalikes, the review gate checks every text's hash as the test plan does, not only `eng`, and the self-check gets a Russian fixture topic.
- 2026-11-06: Rebased on master with 0130 and 0237. Review fixes: the English fallback reads only the asked language and English; a passive facet has no Rule topic before any rule; Practise with no Greek list checked asks first, as decided, with a test; the intro says which specs are on master.
- 2026-11-06: Review fixes: the build reads topics only from the explanation-language directories; Russian blocks are left-to-right too.
- 2026-11-07: Review fixes (CodeRabbit, PR #248): `\.allowsPractise` hides the Practise buttons, never the topic; the Practise prompt follows `DrillScope.greekLists(checked:)` being empty, so an imported Greek list alone also asks; T1 holds the grammar tables, so #171 bumps no format. For #171: the build checks each topic's tenses and classes against Content. For #173's review: A1 verbs with an irregular aorist outside topic 14's words (κάνω → έκανα and others) must not link to the regular aorist.
- 2026-11-07: #171 as built. No format bump: T1 has the tables. The credit row is written only when a language has topics, and `packs.json` routes `libredict-grammar-ell` to the `ell` pack. Adjective tables' default caption is "Adjective endings". The forms comment gains `pos`, `rows` and `genders`, and a verb table has one voice. Lookalike letters are checked word by word in written tables and forms headers (a lone Latin letter in a Greek cell passes; #173's drafts were scanned clean). `--allow-unreviewed` only with `--standalone`, which also takes `--source` and `--report`. A caption is one bold span only, so a rule line in bold is no caption. Two tests are relaxed until #173: `testGreekGrammarIsInTheGreekPack` checks the source topics, `testGrammarDataSourceRow` the credit only with topics. The self-check runs 66 cases.
- 2026-11-07: The Content gate: the build fails a topic of Content whose tenses or classes differ, with a self-check fixture (67 cases). Review fixes (CodeRabbit on 0133): the step's `SCHEMA` is applied by `build_dictionaries.py`; the Links gate is per taught language (Greek → English headwords for Greek); a topic opened straight from Definition or the Rule sheet shows the English note itself; Definition builds `GrammarSubject` with or without a table (σε); the 17-topic check of `testGreekGrammarIsInTheGreekPack` is #173's.
- 2026-11-07: #173, kyukhin's review of the Russian texts. Headwords: `ell-articles` links ο, το, ένας (η is no headword), `ell-pronouns` drops αυτοί and `ell-negation-questions` ποιανού, which stays in its table. The Russian Watch out of `ell-articles` names το πρόβλημα, with το νερό and η θάλασσα; θέμα (not A1) and όνομα (neuter in Russian too) are gone, so `testRussianTextsHaveTheRussianWatchOut` checks those.
- 2026-11-07: #173: a topic links at most 16 words (was 12), so `ell-aorist-irregular` links the 16 verbs it teaches (kyukhin's review, item 30) and none of them falls back to the regular aorist (#174). Greek words are checked for lookalike letters word by word in every text line (title, rule, captions, Watch out), not only in tables. The self-check runs 74 cases.
- 2026-11-07: #173, kyukhin's terms (review of the Russian texts): the texts, the default captions and the topic's Practise button (#172) name the tenses alike: «Будущее: простая форма», «Сослагательное наклонение: простая форма», «Повелительное наклонение: простая форма» and «…: длительная форма»; in English "Future: simple form", "Subjunctive: simple form", "Imperative: simple form" and "…: continuous form". The build's labels no longer copy `ConjugationTense.title`.
- 2026-11-07: #173, kyukhin's review of the forms tables (`Scripts/data/grammar/review-final-notes.md`): the cell rule of "Build step", so the third persons plural read έγραψαν / γράψανε, έφαγαν / φάγανε, θα πάνε, πατέρες has no πατεράδες, γράψτε no γράφτε and είστε no είσαστε, and αγαπάω's present shows one set of endings. `ell-possessives` and `ell-se-prepositions` no longer link μου and για, which El–En · FD glosses "moo" and "just, let"; the texts keep them. The review document's list check lowercases the example words and lemmatises them and the list words through `form_lookup` (αδερφές and the list's αδερφή are both αδελφή). `reviewed.tsv` holds the 34 texts as kyukhin approved them on 2026-11-07, the Greek pack carries the 17 topics, and the two tests #171 relaxed are tight again (the 17 topics in order; the credit row, versioned by the last review). The self-check runs 79 cases.
- 2026-11-08: #173, the eight content fixes from CodeRabbit on PR #264, decided by kyukhin: an adjective's feminine after a vowel usually ends in -α; θέλω has a rare aorist, θέλησα, and ήθελα is named as the imperfect; the singular article shows the gender; the accusative follows most prepositions; most feminine and all neuter nouns keep their form, feminines in -ος change like masculines (Watch out); έντεκα never changes; a stated duration usually takes the aorist (Russian). The two alphabet tables have an empty top-left cell, so their letters are row headers (kyukhin 2026-11-08). kyukhin approved the diff on 2026-11-08, and `reviewed.tsv` holds the new hashes. `GrammarContentTests.testEveryTopicIsReviewed` checks the hash of every shipped text against `reviewed.tsv`.
- 2026-11-08: #172 as built: the no-list question has its own string, `grammar.practise.noLists`; `\.allowsPractise` lands with #172, not #174; a topic's words open through E3's order (the pair's dictionaries first, enabled first, FD before WN); the Grammar row's VoiceOver value is "17 topics"; Greek words only spaces apart are read as one Greek phrase; the `.tenses` run carries the verbs and the level; a Practise run with no questions shows E5's empty screen instead of closing. `testPractiseAsksLearnGreekFirst` and `grammar.rule`/`grammar.a11y.rule` move to #174. Stress marks over Cyrillic (про-и-о́н, ко́змос) sit on the vowel in light, dark and the largest text size, so no capital-letter fallback is needed. QA: 17 deliberate breaks each failed their target test (the right-to-left one after short-line checks were added); a topic loads in 5–12 ms median, 26 ms at most (iPhone 15 Pro, iOS 17.5, Debug); unit 1020 pass; `GrammarFlowTests` 9/9 on iPhone 17 and iPad Pro 11-inch (iOS 26.4) and on iPhone 15 Pro (iOS 17.5).
- 2026-11-08: #174 as built: without a table, a word a topic lists gets no class from its part of speech (rule 4), so εγώ, θα and σου, which FreeDict calls nouns, lose Articles and Noun endings and get only their listing topic, as the Behaviour table says; 3 of the pack's 99 listed entries change. The key is `grammar.a11y.rule %@`; `ConjugationRunViewModel` takes the languages service to read the topics; Rule shares the Example button's place in the feedback bar; rule 1 uses the lemma of any table shown; Done is only on the sheet's first screen. iPadSpecificTests skips landscape on the iPadOS 26.4 simulator, which does not rotate (it passes on 17.5). QA: 16 deliberate breaks each failed their test; every Behaviour row is tested on the real pack; the Definition screen's grammar read takes 0.6–0.9 ms median, 4.5 ms at most (iPhone 15 Pro, iOS 17.5, Release); unit 1066 pass; `GrammarFlowTests` 13/13 on iPhone 17, iPad and iPhone 15 Pro. E6 is implemented.
- 2026-11-08: kyukhin: a passive facet of a verb with passive forms only gets Rule from a topic that lists the verb, never from a class topic, so the aorist of έρχομαι (ήρθα) opens Irregular aorists. The passive of a verb with both voices still has no Rule (γράφομαι): the listed topics teach the active forms.
- 2026-11-08: #180 moves the Credits row under the version in Settings, as decided on 2026-11-04 (Decisions).
- 2026-11-10: Revision for epic #292 (Draft, awaiting kyukhin's approval): the Grammar section sits after Trainers on Greek's pair tab and holds the topics row ("Topics · 17") and E5's Conjugation row (#295); the Grammar list drops its only level header, shows "17 topics · A1" under the title and ends with an "A2 · Coming soon" row that is not a button (#297).
- 2026-11-10: The #292/#300 revision approved by kyukhin.
- 2026-11-10: The #292/#300 revision is built (PRs #303, #304, #305).
- 2026-11-23 (kyukhin, #362; Draft, waiting for kyukhin's review): the imperative topic lists έρχομαι in its `words` (both `eng` and `rus` files), so the drill's imperative question of έρχομαι shows Rule, and έρχομαι's Definition and the topic's word rows link each other. Front matter only: the review hashes do not change. Other passive-only verbs wait for the A2 deponent topic (0132, Open question 10).
- 2026-11-23: #362 approved by kyukhin: έλα / ελάτε is right; other passive-only verbs wait for #175 (0132, Decisions).
- 2026-11-23 (#362, as built): the Behaviour table's έρχομαι row adds The imperative, as the topic now lists it; the pack gains the `grammar_link` row (`ell-imperative`, word, έρχομαι), and `reviewed.tsv` is unchanged.
- 2026-11-23 (kyukhin, #363; Draft, waiting for kyukhin's review): "Irregular aorists" lists every irregular aorist of the Greek lists: 61 verbs proposed after the 16, in groups for kyukhin to mark, found by a script over the drill's pool and read by hand. Front matter only, so `reviewed.tsv` stays; the 16-word cap no longer applies to this topic. The list also gives the drill's "irregular" note (0132).
- 2026-11-24 (#363): Claude's read, accepted by kyukhin: the seven -αίνω verbs move from C to A, four passive-only verbs from P2 to P1, υπάρχω joins D (66 verbs after the 16, 82 in all).
- 2026-11-24: #363 approved by kyukhin, with 0132's Open questions 12 to 16 answered (0132, Decisions).
- 2026-11-24 (kyukhin, #363, after #378): περιμένω joins C and απέχω B, as #378 gave them aorists (68 verbs after the 16, 84 in all).
- 2026-11-25 (#363): the note under the table says why the five compounds of -φέρω stay in B (Claude's read in a separate session, accepted by kyukhin). No change to the list.
- 2026-11-24 (#363, as built): `words` of `ell-aorist-irregular` has the 16 and the 68 of the table, in its order (groups A, B, C, D, P1; within a row A1, A2, B1); `build_grammar.py` skips the word cap for that id only (`UNCAPPED_TOPICS`), with a `--self-check` case; the future, να and imperative topics list the topic as related, in both languages. Pack `ell-65984dc98d58`, cut on top of #378's (0237).
- 2026-11-25 (#371): Claude's read in a separate session, accepted by kyukhin on 2026-11-25: καταστρέφομαι, πλένομαι and συμπεριλαμβάνομαι move from P2 to P1 (71 verbs after the 16, 87 in all), in #371's PR and its `ell` pack. Front matter only: both files' `words` gain the three after στέκομαι, and `reviewed.tsv` stays.
- 2026-12-01 (kyukhin, epic #345, #348, #354; approved by kyukhin on 2026-12-01 with Open questions 7–11 resolved): #348: a rule of at most 145 words and 5 to 7 examples, constants of `build_grammar.py` that the build and the unit tests check, one value for every language; a shared-Greek gate, so each Greek sentence is written and reviewed once for #349, #350 and #175. #354: The four cases (`ell-cases`), third of 18 A1 topics, linked from Articles and gender, Noun endings and every Greek noun. Grammar ships in 2.2.0, not 2.1.0 (kyukhin, 2026-12-01), and the store texts say 17 until then. Test plan rows name the tests as they exist. #348 M 1.5 and #354 S–M 0.75, in one PR; then #349, #350 and #175.
- 2026-12-02 (kyukhin, #354; approved by kyukhin on 2026-12-02 with Open questions 12–14 resolved): The four cases and Articles and gender become one topic, after both review passes of PR #402. His reason: the article-by-case table was in both topics, and the link between cases and articles was split across two. The merged topic keeps `ell-articles` and order 2, titled "Articles, gender and cases", «Артикли, род и падежи» (Open question 12); `ell-cases` goes, and A1 has 17 topics again, so the subtitle, the Learn row, the tests and 0131 read 17 and the store texts' "17 A1 topics" are right. Its rule teaches the genders, both articles and the four cases; its three tables, 7 examples and Watch out items are reviewed lines of the two topics (no new Greek); the Russian Watch out keeps "four cases, not six" (Open question 13); the indefinite table keeps two rows, and ενός, μιας go to #175 (Open question 14). Noun endings points to the merged topic. Five texts change: the four of the merge, and the Russian Negation and question words, whose second Watch out item gains The four cases' reviewed sentence on the genitive after a negation, word for word (kyukhin, 2026-12-02); `reviewed.tsv` holds 34 hashes, 29 kept and 5 new; `testFourCasesTopic` becomes `testArticlesAndCasesTopic`. The Greek pack is cut again for PR #402 (0237's History has the file). #354 adds about 0.5. Updated Why, Behaviour, Content, Longer topics and the four cases, Decisions, Design, Tickets, Test plan, Open questions 8, 12–14.
- 2026-12-19 (#348, #354, PR #402, rebased on master after #373): the Greek pack is cut again on top of `ell-9c720f2666bb`: `ell-5e80d988c313`, placeholder release `packs-20261225` (0237's History). Only `grammar_text`, `grammar_link` and `data_source`'s grammar version change against `ell-9c720f2666bb`. No other change to the design.
