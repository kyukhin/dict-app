# Specs

LibreDict is developed spec-first. Every feature (epic) has a spec in this folder. Specs are committed together with the code that implements them and describe how the feature works now.

## Rules

1. **Read first.** Before designing, coding, testing or reviewing, read this index, `0000-overview.md` and the specs of every area you touch. Bootstrap: while `0000-overview.md` does not exist, the Architect writes it first (as Draft) and the other agents skip it.
2. **One spec per epic:** `NNNN-slug.md`, where `NNNN` is the epic's issue number, zero-padded. Bug fixes and small tickets update the spec of their area. Every spec has a row in the index below; update the row when a spec is created, renamed or changes status.
3. **Statuses:** Planned (listed in the index, not written yet) → Draft (written, waiting for review) → Approved (kyukhin reviewed the whole spec; the header records his approval and its date) → Implemented. No development before Approved.
4. **Spec and code travel together.** The PR that implements a ticket updates its spec (decisions, test plan, status). Any deviation found during development is written into the spec in the same PR, with the reason. If the deviation is visible to the user or changes the architecture (data model, storage, migrations, module boundaries, dependencies), the spec goes back to Draft and the PR waits for kyukhin's re-approval. Smaller implementation details only get a History line, and the PR is flagged "spec changed" in the daily merge batch.
5. **Implemented:** when the epic's last ticket merges, the status becomes Implemented. Later changes keep the spec current and add a line to its History.
6. **Authorship:** the specs are drafted by Claude and approved by kyukhin; a spec's header does not repeat it. Commit messages and PR descriptions don't mention Claude. A claim that rests on someone's read keeps its attribution in the text ("Claude's read in a separate session, accepted by kyukhin").
7. **Style:** English, short and concrete. A spec is read before every task.

## Template

```markdown
# <Feature>

> Status: Draft | Approved by kyukhin on YYYY-MM-DD | Implemented · Epic: #N · Tickets: #A, #B · Updated: YYYY-MM-DD

## Why
The problem and who it is for.

## Behaviour
What the user sees and does. Product decisions with their date.

## Design
Data, modules, APIs, migrations, constraints. Links to the code.

## Test plan
| Acceptance criterion | Test |
|---|---|

## Open questions

## History
- YYYY-MM-DD: what changed and why.
```

## Index

| Spec | Status | Epic |
|---|---|---|
| `0000-overview.md`: the app today (data pipeline, database, search, screens, tests) | Approved | — |
| `0017-ci.md`: CI on the self-hosted runner. Each push to master or a release branch gets a build, unit tests, a UI smoke set and the pack asset and spec checks. It shares the test lock | Approved | #17 |
| `0129-dictionary-file.md`: dictionaries as read-only files (the English bundle and the attached language packs), the user database, the 1.x migration, reopening an invalidated file. FreeDict's Δεκέμβριος without its Old English gloss (#396) | Approved. #396 approved by kyukhin on 2026-12-07 | #129, #396 |
| `0130-word-lists.md`: word lists by level (Greek A1–B1, English A1–C2), My words as a list, the Lists screen, list import. Per pair tab and "Learning from" (#292). One card for be, do and have (#418). The English lists install before the move of the cards (#424). Five Greek verb glosses (#386). Two more verb glosses (#388). The gate on two articles in the endings of a Greek row (#361) | Implemented, with the #292/#300 revision. #418 approved by kyukhin on 2026-12-06. #424 approved by kyukhin on 2026-12-07. #386 approved by kyukhin on 2026-12-07. #388 approved by kyukhin on 2026-12-09, with the reviewer's edits. #361 approved by kyukhin on 2026-12-11. #471 approved on 2026-12-28 | #130, #292, #418, #424, #386, #388, #361, #471 |
| `0131-learning.md`: learning words with spaced repetition (cards, the answer log, sessions, exercises, match the pairs, mistakes, the Learn tab replacing Bookmarks, learning settings and the reminder). Pair tabs, Continue lesson, "You chose" and the learning sounds (#292, #300). One card for be, do and have (#418). An English lists update during a run (#424). Glosses of picked words and semicolons in the distractor rule (#386). Follow-ups from the 2.0 reviews: typed answers, the sound session, the clips of Mellstroy, the chart labels (#361). Synonyms in typed answers and in Sentences options (#473) | Implemented, with the #292/#300 revision. #418 approved by kyukhin on 2026-12-06. #424 approved by kyukhin on 2026-12-07. #386 approved by kyukhin on 2026-12-07. #361 approved by kyukhin on 2026-12-11. #471 approved on 2026-12-28 | #131, #292, #418, #424, #386, #361, #471, #473 |
| `0132-conjugation-drill.md`: the Greek conjugation drill (questions and options by level, the drill screen and Practise on Definition, spaced repetition per verb and tense). Its row in Greek's Grammar section (#292). An example sentence in the answer panel (#364). No imperative for verbs Greeks hardly use it for (#362). An "irregular" note on aorist-stem forms (#363). The 2.1 examples line (#371). The question asks the form its example shows (#389). The corpus byline (#385). No passive imperative where Greek hardly uses one (#373) | Implemented, with the #292/#300 revision. The #364 example Approved (2026-11-22). #362 Approved (2026-11-23). #363 Approved (2026-11-24). #371 Approved (2026-11-25). #389 Approved (2026-11-29). #385's byline Approved (2026-11-28). #373 Approved (2026-12-11) | #132, #292, #364, #362, #363, #371, #389, #385, #373 |
| `0133-grammar.md`: Greek grammar reference (topics in the Learn tab, links from Definition and the drill); the Grammar section and list (#292); έρχομαι in the imperative topic (#362); every irregular aorist of the Greek lists in "Irregular aorists" (#363), three more with #371; for epic #345 (2.2.0), longer topics (#348) and the four cases, taught in Articles, gender and cases, 17 A1 topics (#354) | Implemented, with the #292/#300 revision; #362 Approved (2026-11-23); #363 Approved (2026-11-24); #371's three verbs Approved (2026-11-25); #348 and #354 Approved (2026-12-01); the merge of the four cases into Articles (#354) Approved (2026-12-02) | #133, #292, #362, #363, #371, #345, #348, #354 |
| `0134-example-sentences.md`: example sentences from Tatoeba (the pipeline and its pin, the example tables in the Greek and English lists packs, the Examples section on Definition, the example sheet in learning); drill examples, one sentence per drill cell from Tatoeba, Wiktionary or generated (#364, #365); the B1 drill examples, every cell of the verbs up to B1 at tenses up to B1 (#371); the drill asks the form its example shows (#389); the cells spelt like their twin (simple and continuous, imperfect and aorist), their aspect verdicts and gate, with υπογράφω's υπέγραψες (#390); drill sentences written by people, from openly licensed corpora, BabyLM-ell first (#385), and their review round (the replacement rule, variant forms, a passive's own sense, a second sample); Definition examples in the learned language, Greek sentences under an English headword and the translation in the UI language (#417), and the passive skips that cite a sense outside the gloss, read again, with the drill rows of the table order (#388) | Implemented; the drill examples Approved (2026-11-22); #371 Approved (2026-11-25), its size budget after the pilot; #389 Approved (2026-11-29); #390 Approved (2026-11-29); #385 Approved (2026-11-28), its review round Approved (2026-11-30); #417 Approved (2026-12-06), #388 approved by kyukhin on 2026-12-09, with the reviewer's edits | #134, #364, #365, #371, #389, #390, #385, #417, #388 |
| `0136-word-forms.md`: word forms (search by any inflected form, inflection tables); table fixes (#365), the imperative cells (#362) and verb tables fixed by hand with the `add` fix (#378); πηγαίνω's continuous cells without πάω, the `present-only` fix and the aspect flag (#390), and the everyday form first in the cells of eight verbs (#388) | Implemented; #362 Approved (2026-11-23); #378 Approved (2026-11-24); #390 Approved (2026-11-29), #388 approved by kyukhin on 2026-12-09, with the reviewer's edits | #136, #362, #378, #390, #388 |
| `0146-quick-switch.md`: dictionary chips on Search, one setting with Dictionary Order | Implemented | #146 |
| `0166-learning-statistics.md`: learning statistics (daily goal and streak, today, a 30-day chart, list progress and forecast, hardest words, accuracy by direction and tense, a word's status on Definition); per pair tab (#292) | Implemented, with the #292/#300 revision. #471 approved on 2026-12-28 | #166, #292, #471 |
| `0194-website.md`: the libredict.app website (five languages, privacy policy and support pages, GitHub Pages from `site/`); the GitHub link and the author line (#294) | Approved; #294 Approved (2026-12-01) | #194, #294 |
| `0237-downloads.md`: language packs downloaded at setup (the English-only bundle, packs on GitHub Releases, first launch, Settings → Languages, the 1.x and alpha upgrade, the install API for learning) | Approved. The Greek cut for #386 and #396 approved by kyukhin on 2026-12-07, the one for #388's PR A on 2026-12-09 | #237 |
| `0408-sentence-trainer.md`: the trainer by sentences (v2.2.0). Typed answers in the drill (#408). The form in a sentence (#413). The Sentences trainer (#432). The slip rule and the letter marks of typed answers (#442). The Dictation trainer (#443). Punctuation in typed answers does not count (#472). A typed synonym gets one more try (#473). So does a synonym's form in a typed gap (#476) | Approved by kyukhin on 2026-12-19. #472 and #473 approved by kyukhin on 2026-12-28. #476 approved by kyukhin on 2026-12-30 | #408, #413, #432, #442, #443, #472, #473, #476 |
