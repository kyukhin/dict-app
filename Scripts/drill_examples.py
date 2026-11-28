#!/usr/bin/env python3
"""
drill_examples.py
The tool around the drill-example data files of `Scripts/data/drill-examples/`
(docs/specs/0134-example-sentences.md, "Drill examples", "Data files"). The
build (`build_examples.py`) reads the files but never runs this tool, and stays
offline. Nothing here downloads anything: a generator gets the cells and the
list words, no web content.

Usage (from the repository root):
    python3 Scripts/drill_examples.py --todo [--scope A2/A2] [--source FILE] [--out DIR]
        the open cells of a scope (verb lists up to / tenses up to; the
        default A2/A2 is 2.0's): no sentence in FILE (a built full file or
        Greek pack; default the cache's full file) and not in
        ell-skipped.tsv, with what the generator needs: the cell, its form
        and spellings, the verb, its list term, meaning and level, the tense
        title, voice and person, and its homographs. With --out, DIR/todo.tsv
        and the allowed words, DIR/words-<level>.tsv; else todo.tsv on stdout
    python3 Scripts/drill_examples.py --add FILE
        appends FILE's rows (the data file's columns; `id` ignored, `page`
        and `texts_sha256` optional) to ell.tsv with new ids in their
        source's range; a Wiktionary row without a page gets its entry from
        the pinned subset, a checked row (`check` ok) without a
        `texts_sha256` the hash of its text, English and Russian as added:
        the check was given on those (#371)
    python3 Scripts/drill_examples.py --add-corpus FILE
        appends FILE's checked corpus rows (ell-corpus.tsv's columns; `id`
        and `texts_sha256` optional) to ell-corpus.tsv with new ids from
        3,000,000,001 and the hash of their text, English and Russian; a row
        whose document is not in ell-corpus-documents.tsv, or whose cell has
        a row already, is refused (#385)
    python3 Scripts/drill_examples.py --sample 50 [--base REV] [--corpus M] [--source FILE]
        writes Scripts/reports/drill-examples-sample.md: rows that did not
        come from Tatoeba, drawn with a seed taken from ell.tsv's sha256, so
        nobody picks them; the form is highlighted when FILE is there. With
        --base, only the rows a ticket adds: those whose id is not in REV's
        ell.tsv (a git revision, #371), each with the skip reason it
        replaces when REV skipped its cell. With --corpus M, first M rows of
        ell-corpus.tsv, drawn with a seed from that file's sha256, each with
        its original, text, byline and translations, then the corpus rows of
        the cells REV skipped (#385)
    python3 Scripts/drill_examples.py --sample 30 --base REV --corpus 20 --no-skipped --by-risk --round-base RB
        the second sample of #385's review round (0134, "How the data was
        made", 5): --by-risk draws the corpus rows by group (8 from the two
        conversation corpora, 6 from Πηνελόπη Δέλτα's works, 6 of five
        words or fewer, each from the rows the groups before it did not
        take) and the re-read rows against RB (20 whose texts did not
        change, 10 whose texts changed, other than the first sample's
        reviewer's); --round-base RB gives the header the round's verdict
        counts against RB beside the first sample's prediction;
        --no-skipped leaves out the corpus rows of the cells REV skipped
    python3 Scripts/drill_examples.py --pairs [--source FILE] [--out DIR]
        the cell rows of FILE (a built full file or Greek pack) whose (cell,
        sentence) no verdict covers: neither the data row's own cell nor a
        verdict in ell-readings.tsv, each tied to the Greek, English and
        Russian FILE ships with the sentence (`texts_sha256`). The next batch
        of the check (#371), one row per pair, with the hash its verdict
        line takes; DIR/pairs.tsv, else stdout. Also the twin cells' rows
        whose pair has no ok aspect verdict (#390: a line with the reason
        `aspect` and the same hash): the next batch to read; the `needs`
        column says `pair`, `aspect` or both
"""

from __future__ import annotations

import argparse
import collections
import fcntl
import hashlib
import os
import random
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_examples as bx  # noqa: E402
import drill_cells  # noqa: E402
import inputs  # noqa: E402

DATA = bx.DRILL_DATA
SAMPLE_REPORT = bx.SCRIPTS_DIR / "reports" / "drill-examples-sample.md"
DEFAULT_SOURCE = inputs.DEFAULT_CACHE_DIR / "dictionaries-full.sqlite"
# The drill's tense titles (0132) and persons, as the generator reads them.
TENSE_TITLES = {
    "present": "Present", "imperfect": "Imperfect", "aorist": "Aorist (simple past)",
    "future": "Future: simple form", "imperativeContinuous": "Imperative: continuous form",
    "imperativeSimple": "Imperative: simple form", "futureContinuous": "Future: continuous form",
    "perfect": "Perfect", "pluperfect": "Pluperfect", "futurePerfect": "Future perfect",
    "subjunctiveContinuous": "Subjunctive: continuous form (να)", "subjunctiveSimple": "Subjunctive: simple form (να)",
}
PRONOUNS = dict(zip(drill_cells.PERSONS, ("εγώ", "εσύ", "αυτός", "εμείς", "εσείς", "αυτοί")))
TODO_COLUMNS = ("cell", "form", "forms", "verb", "list_term", "translation", "level", "tense", "voice", "person",
                "homograph", "other_readings")
PAIR_COLUMNS = ("cell", "sentence_id", "texts_sha256", "source", "form", "text", "eng", "rus", "needs")
SOURCE_NAMES = ("tatoeba", "wiktionary", "generated", "corpus")  # by `build_examples.source_of`
# #385, the second sample (0134, "How the data was made", 5): the groups drawn by risk, in order, each from the
# rows the groups before it did not take.
TRANSCRIPT_WORKS = frozenset({  # the two CLARIN:EL conversation corpora, by their documents' `work`
    "Babiniotis archive",
    "Corpus of written transcripts of everyday conversations of the Department of Linguistics"})
# Old literature: the works of these authors, by their documents' `work` ("author, «title»"), whatever the licence:
# Πηνελόπη Δέλτα's, where the first sample's archaic rows came from (A29, A33, A43 from «Στα μυστικά του βάλτου»).
OLD_LITERATURE_AUTHORS = ("Πηνελόπη Δέλτα",)
SHORT_TEXT = 5  # "five words or fewer"
RISK_CORPUS = (("transcripts", 8), ("old literature", 6), ("five words or fewer", 6))
RISK_REREAD = (("left ok", 20), ("rewritten", 10))
# The first sample's reviewer, as `model` and `checked_by` name it ("Claude's read in a separate session, …").
REVIEWER_MARK = "Claude's read in a separate session"
# The first sample's prediction for the round (0134, "How the data was made", 5).
PREDICTED_CORPUS_BACK = (0.10, 0.18)
PREDICTED_REREAD_CHANGED = (0.20, 0.30)


def read_rows() -> list[dict[str, str]]:
    return bx.read_tsv(DATA / bx.DATA_FILE, bx.DATA_COLUMNS)


def write_rows(rows: list[dict[str, str]]) -> None:
    """ell.tsv: the header, then the rows sorted by id."""
    with open(DATA / bx.DATA_FILE, "w", encoding="utf-8", newline="\n") as f:
        f.write("\t".join(bx.DATA_COLUMNS) + "\n")
        for r in sorted(rows, key=lambda r: int(r["id"])):
            f.write("\t".join(r[c] for c in bx.DATA_COLUMNS) + "\n")


def label(key: str) -> str:
    """A cell key as the drill names it: γράφω · Aorist (simple past) · εγώ."""
    verb, facet, person = key.split("|")
    tense, voice = facet.split(".")
    return (f"{verb} · {TENSE_TITLES.get(tense, tense)}" + (" · passive" if voice == "passive" else "")
            + f" · {PRONOUNS.get(person, person)}")


def add(path: Path) -> int:
    rows = read_rows()
    lines = path.read_text(encoding="utf-8").split("\n")
    header = lines[0].split("\t")
    lacking = [c for c in bx.DATA_COLUMNS if c not in header and c not in ("id", "page", "texts_sha256")]
    if lacking:
        sys.exit(f"{path}: no column {', '.join(lacking)}")
    texts = {r["text"] for r in rows}
    # Above every id a reading verdict names too, so a verdict never moves to
    # another sentence when its row was removed (CodeRabbit on #370).
    # ponytail: a removed id nothing names may come back; nothing else keeps ids.
    named = [int(r["sentence_id"]) for r in bx.read_tsv(DATA / bx.READINGS_FILE, bx.READING_COLUMNS)]
    next_id = {source: max([int(r["id"]) for r in rows if r["source"] == source]
                           + [i for i in named if base < i < base + 1_000_000_000], default=base) + 1
               for source, base in bx.SOURCE_IDS.items()}
    pin, added = None, 0
    for number, line in enumerate(lines[1:], 2):
        if not line:
            continue
        fields = dict(zip(header, line.split("\t")))
        row = {c: bx.nfc(fields.get(c, "")) for c in bx.DATA_COLUMNS}
        if row["source"] not in bx.SOURCE_IDS or not row["cell"] or not row["text"]:
            sys.exit(f"{path}:{number}: a source of {' or '.join(bx.SOURCE_IDS)}, a cell and a text are needed")
        if row["text"] in texts:
            sys.exit(f"{path}:{number}: the text is in {bx.DATA_FILE} already")
        if row["source"] == "wiktionary" and not row["page"]:
            pin = pin or bx.wiktionary_examples(bx.kaikki_subset()[0])
            row["page"] = pin.get(row["text"], (0, "", ""))[1]
        if row["check"] == "ok" and not row["texts_sha256"]:
            row["texts_sha256"] = bx.texts_hash(row["text"], row["eng"], row["rus"])
        row["id"] = str(next_id[row["source"]])
        next_id[row["source"]] += 1
        texts.add(row["text"])
        rows.append(row)
        added += 1
    write_rows(rows)
    print(f"Added {added} rows to {DATA / bx.DATA_FILE}; build_examples.py checks them (the form gate)")
    return 0


def todo(source: Path, scope: str, out: Path | None) -> int:
    verbs_up_to, tenses_up_to = scope.upper().split("/")
    verb_level = {"A1": 1, "A2": 2, "B1": 3}[verbs_up_to]
    tense_level = drill_cells.LEVELS.index(tenses_up_to)
    reader = bx.read_only(source)
    pool, cells = drill_cells.drill_cells(reader)
    covered = {w for (w,) in reader.execute("SELECT word FROM example_word WHERE lang = 'ell' AND instr(word, '|') > 0")}
    skipped = {r["cell"] for r in bx.read_tsv(DATA / bx.SKIPPED_FILE, bx.SKIPPED_COLUMNS)}
    homo = bx.homographs(cells)
    by_spelling: dict[str, list[drill_cells.DrillCell]] = collections.defaultdict(list)
    for c in cells:
        for form in dict.fromkeys(c.forms):
            by_spelling[form].append(c)
    verbs = {v.word: v for v in pool}
    items = {seq: (term, meaning) for seq, term, meaning in reader.execute(
        "SELECT seq, term, translation FROM wordlist_item WHERE series = ?", (bx.GREEK_LISTS,))}
    rows = []
    for c in cells:
        if c.verb_level > verb_level or c.tense_level > tense_level or c.key in covered or c.key in skipped:
            continue
        verb = verbs[c.verb]
        term, meaning = items.get(verb.seq, (verb.word, ""))
        reading = any((c.key, form) in homo.reading for form in c.forms)
        kind = ("other-reading" if reading else
                "aspect-only" if any((c.key, form) in homo.aspect for form in c.forms) else "")
        others = "; ".join(sorted({f"{form} = {o.verb} {o.facet} {o.person}" for form in c.forms
                                   for o in by_spelling[form] if o.key != c.key})) if reading else ""
        rows.append((c.key, c.forms[0], " / ".join(c.forms), verb.citation, term, meaning or "",
                     bx.LEVEL_NAMES[c.verb_level], TENSE_TITLES[c.tense], c.voice, PRONOUNS[c.person], kind, others))
    text = "\n".join("\t".join(r) for r in [TODO_COLUMNS, *rows]) + "\n"
    if out is None:
        sys.stdout.write(text)
        return 0
    out.mkdir(parents=True, exist_ok=True)
    (out / "todo.tsv").write_text(text, encoding="utf-8")
    for level in range(1, verb_level + 1):
        words = reader.execute("SELECT term, COALESCE(pos, ''), COALESCE(translation, '') FROM wordlist_item "
                               "WHERE series = ? AND level_ord = ? ORDER BY sort_key", (bx.GREEK_LISTS, level))
        (out / f"words-{bx.LEVEL_NAMES[level]}.tsv").write_text(
            "\n".join("\t".join(r) for r in [("term", "pos", "translation"), *words]) + "\n", encoding="utf-8")
    print(f"{len(rows):,} open cells in {out / 'todo.tsv'}, the allowed words in {out}/words-*.tsv", file=sys.stderr)
    return 0


def at_revision(rev: str, name: str) -> list[str]:
    """The lines of a data file at a git revision."""
    relative = (DATA / name).relative_to(bx.REPO).as_posix()
    shown = subprocess.run(["git", "-C", str(bx.REPO), "show", f"{rev}:{relative}"], capture_output=True, text=True,
                           encoding="utf-8")
    if shown.returncode != 0:
        sys.exit(f"--base {rev}: {shown.stderr.strip()}")
    return shown.stdout.split("\n")


def base_ids(rev: str) -> set[str]:
    """The ids of ell.tsv at a git revision (#371: the rows a ticket adds
    are the others)."""
    lines = at_revision(rev, bx.DATA_FILE)
    column = lines[0].split("\t").index("id")
    return {line.split("\t")[column] for line in lines[1:] if line}


def base_skips(rev: str) -> dict[str, str]:
    """The skipped cells of ell-skipped.tsv at a git revision, with their reasons (#385)."""
    lines = at_revision(rev, bx.SKIPPED_FILE)
    return {fields[0]: fields[1] for line in lines[1:] if line for fields in [line.split("\t")]}


def base_corpus(rev: str) -> dict[str, dict[str, str]]:
    """The rows of ell-corpus.tsv at a git revision, by id (#385)."""
    lines = [line for line in at_revision(rev, bx.CORPUS_FILE) if line]
    columns = lines[0].split("\t")
    return {r["id"]: r for r in (dict(zip(columns, line.split("\t"))) for line in lines[1:])}


def base_rows(rev: str) -> dict[str, dict[str, str]]:
    """The rows of ell.tsv at a git revision, by id (#385)."""
    lines = [line for line in at_revision(rev, bx.DATA_FILE) if line]
    columns = lines[0].split("\t")
    return {r["id"]: r for r in (dict(zip(columns, line.split("\t"))) for line in lines[1:])}


def corpus_groups(text: str, document: bx.Document | None) -> set[str]:
    """#385: the risk groups of a corpus row (0134, "How the data was made",
    5): its document's work is one of the two conversation corpora
    (transcripts), or a work of an author of `OLD_LITERATURE_AUTHORS`
    (old literature: Πηνελόπη Δέλτα's works, under any licence), and its
    text has five words or fewer, from any source."""
    groups = set()
    if document is not None and document.work in TRANSCRIPT_WORKS:
        groups.add("transcripts")
    if document is not None and old_literature(document.work):
        groups.add("old literature")
    if len(bx.tokens(text)) <= SHORT_TEXT:
        groups.add("five words or fewer")
    return groups


def old_literature(work: str) -> bool:
    """A work of an author of `OLD_LITERATURE_AUTHORS`: its byline's author
    part, before the «title», names one (#385)."""
    author = work.split("«", 1)[0].rstrip(", ")
    return any(author == name for name in OLD_LITERATURE_AUTHORS)


def texts_of(row: dict[str, str]) -> tuple[str, str, str]:
    return bx.nfc(row["text"]), bx.nfc(row["eng"]), bx.nfc(row["rus"])


def reread_group(row: dict[str, str], before: dict[str, dict[str, str]]) -> str | None:
    """#385: a re-read row's group against the round's base (`before`, its
    rows by id): `left ok` when its texts did not change, `rewritten` when
    they did; None for a row the base does not hold and for the first
    sample's reviewer's (`model`), changed or not."""
    old = before.get(row["id"])
    if old is None or REVIEWER_MARK in row["model"]:
        return None
    return "left ok" if texts_of(old) == texts_of(row) else "rewritten"


def risk_draw(rows: list, groups, counts: tuple[tuple[str, int], ...], seed: int, key) -> list[tuple[str, list]]:
    """#385: draw each group in `counts` order with one generator seeded by
    `seed`, each from the rows (`groups(row)`: the row's group names) that
    the groups before it did not take; a group short of rows takes all it
    has. Each group's rows in `key` order."""
    rng = random.Random(seed)
    taken: set = set()
    drawn = []
    for name, count in counts:
        pool = [r for r in rows if name in groups(r) and key(r) not in taken]
        chosen = sorted(rng.sample(pool, min(count, len(pool))), key=key)
        taken |= {key(r) for r in chosen}
        drawn.append((name, chosen))
    return drawn


def round_counts(before_corpus: dict[str, dict[str, str]], corpus: list[dict[str, str]],
                 before_reread: dict[str, dict[str, str]], rows: list[dict[str, str]],
                 skipped: dict[str, dict[str, str]]) -> dict[str, int]:
    """#385, `--round-base`: the round's verdict counts against its base. The
    corpus rows gone back (in the base, not now) and fixed (their texts
    changed); the re-read rows (`before_reread`: the base's rows a ticket
    added) rewritten (the Greek changed), with only their translations
    changed, and skipped (gone, their cell in the skip file); and the first
    sample's point fixes among them (the reviewer's `model` or
    `checked_by`), and the skip lines the reviewer put back."""
    now_corpus = {r["id"]: r for r in corpus}
    now_rows = {r["id"]: r for r in rows}
    gone = [i for i in before_corpus if i not in now_corpus]
    fixed = [i for i in before_corpus if i in now_corpus and texts_of(before_corpus[i]) != texts_of(now_corpus[i])]
    rewritten = [i for i in before_reread if i in now_rows
                 and bx.nfc(before_reread[i]["text"]) != bx.nfc(now_rows[i]["text"])]
    translated = [i for i in before_reread if i in now_rows and i not in rewritten
                  and texts_of(before_reread[i]) != texts_of(now_rows[i])]
    skips = [i for i in before_reread if i not in now_rows and before_reread[i]["cell"] in skipped]

    def by_reviewer(row: dict[str, str]) -> bool:
        return REVIEWER_MARK in row.get("model", "") or REVIEWER_MARK in row.get("checked_by", "")
    return {
        "corpus": len(before_corpus), "corpus back": len(gone), "corpus fixed": len(fixed),
        "reread": len(before_reread), "reread rewritten": len(rewritten), "reread translations": len(translated),
        "reread skipped": len(skips),
        "reviewer corpus fixed": sum(1 for i in fixed if by_reviewer(now_corpus[i])),
        "reviewer rewritten": sum(1 for i in rewritten if by_reviewer(now_rows[i])),
        "reviewer translations": sum(1 for i in translated if by_reviewer(now_rows[i])),
        "reviewer skipped": sum(1 for i in skips if REVIEWER_MARK in skipped[before_reread[i]["cell"]]["checked_by"]),
    }


def round_header(rev: str, counts: dict[str, int]) -> list[str]:
    """The sample's header lines of `--round-base` (#385)."""
    def share(n: int, of: int) -> str:
        return f"{n:,} of {of:,} ({n / of:.1%})" if of else f"{n:,}"
    changed = counts["reread rewritten"] + counts["reread translations"] + counts["reread skipped"]
    low, high = PREDICTED_CORPUS_BACK
    low2, high2 = PREDICTED_REREAD_CHANGED
    return [f"## The round's verdicts against `{rev}`", "",
            "The review round's counts against its base, beside the first sample's prediction (0134, \"How the "
            "data was made\", 5). A count far outside the prediction means the round is looked at again before the "
            "sample is read.", "",
            f"- Corpus rows gone back: {share(counts['corpus back'], counts['corpus'])}; prediction "
            f"{low:.0%} to {high:.0%}. Fixed (translations): {share(counts['corpus fixed'], counts['corpus'])}",
            f"- Re-read rows changed or skipped: {share(changed, counts['reread'])}; prediction {low2:.0%} to "
            f"{high2:.0%}. Rewritten (the Greek): {counts['reread rewritten']:,}; only the translations: "
            f"{counts['reread translations']:,}; skipped: {counts['reread skipped']:,}",
            f"- The first sample's point fixes among them (\"{REVIEWER_MARK}\" in `model` or `checked_by`): corpus "
            f"rows fixed {counts['reviewer corpus fixed']:,}; re-read rows rewritten "
            f"{counts['reviewer rewritten']:,}, with their translations fixed {counts['reviewer translations']:,}, "
            f"skipped {counts['reviewer skipped']:,}. Its corpus rows gone back are among the corpus rows gone back",
            ""]


def highlight(text: str, cell: str, forms: dict[str, tuple[str, ...]], infinitives: frozenset[str]) -> str:
    """The text with its cell's form in bold, when the cell's forms are known."""
    toks = bx.drill_tokens(text)
    span = next((s for form in forms.get(cell, ()) if (s := bx.find_form(toks, form, infinitives))), None)
    return bx.highlighted(text, span[0], span[1] - span[0]) if span else bx.cell(text)


def corpus_sample(count: int, skips: dict[str, str], forms: dict[str, tuple[str, ...]],
                  infinitives: frozenset[str], no_skipped: bool = False, by_risk: bool = False) -> list[str]:
    """#385: `count` corpus rows drawn with a seed from ell-corpus.tsv's
    sha256, then every corpus row of a cell `skips` lists (the base
    revision's skipped cells), each with its original, its text, its byline
    and its translations. `by_risk` draws the groups of `RISK_CORPUS`
    instead (the second sample, whose counts add up to `count`);
    `no_skipped` leaves out the skipped cells' rows."""
    path = DATA / bx.CORPUS_FILE
    digest = hashlib.sha256(path.read_bytes()).hexdigest()
    data = bx.read_drill_data(DATA, {}, "")
    if hashlib.sha256(path.read_bytes()).hexdigest() != digest:
        sys.exit(f"{path} changed while it was read: run the sample again")  # the digest names the rows drawn from
    skipped = [r for r in data.corpus if r.cell in skips]

    def table(rows: list[bx.CorpusRow], skip: bool) -> list[str]:
        out = ["| # | id | Cell | Greek | Original | English | Russian | Byline |"
               + (" Skip it replaces |" if skip else ""), "|---" * (8 + skip) + "|"]
        for number, r in enumerate(rows, 1):
            d = data.documents.get(r.doc)
            byline = bx.corpus_byline(bx.corpus_author(r, d)) if d else "no document"
            out.append(f"| {number} | {r.id} | {bx.cell(label(r.cell))} | "
                       f"{highlight(r.text, r.cell, forms, infinitives)} | "
                       f"{'(the same)' if not r.adapted else bx.cell(r.original)} | {bx.cell(r.eng)} | "
                       f"{bx.cell(r.rus)} | {bx.cell(byline)} |" + (f" {bx.cell(skips[r.cell])} |" if skip else ""))
        return out
    note = ("in id order. \"Original\" is the document's text where LibreDict changed punctuation, capitals, a "
            "look-alike letter or a speaker tag (the byline then says \"adapted\").")
    if by_risk:
        if sum(n for _, n in RISK_CORPUS) != count:
            sys.exit(f"--by-risk draws {' + '.join(str(n) for _, n in RISK_CORPUS)} corpus rows: --corpus "
                     f"{sum(n for _, n in RISK_CORPUS)}")
        drawn = risk_draw(data.corpus, lambda r: corpus_groups(r.text, data.documents.get(r.doc)), RISK_CORPUS,
                          int(digest, 16), lambda r: r.id)
        old = sorted({d.work for d in data.document_rows if old_literature(d.work)})
        out = ["## Corpus rows (#385)", "",
               f"{sum(len(rows) for _, rows in drawn)} of the {len(data.corpus):,} rows of "
               f"`Scripts/data/drill-examples/{bx.CORPUS_FILE}`, drawn by risk (0134, \"How the data was made\", "
               "5): each group by one `random.Random(int(sha256, 16))` with the file's sha256 "
               f"`{digest}`, from the rows the groups before it did not take; " + note, "",
               "- Transcripts: the two CLARIN:EL conversation corpora (" + ", ".join(sorted(TRANSCRIPT_WORKS)) + ")",
               "- Old literature: the works of " + ", ".join(OLD_LITERATURE_AUTHORS) + " (" + "; ".join(old) + ")",
               f"- Five words or fewer: any source", ""]
        for name, rows in drawn:
            wanted = dict(RISK_CORPUS)[name]
            out += [f"### {name[0].upper() + name[1:]} ({len(rows)}" + (f" of {wanted} asked" if len(rows) < wanted
                                                                         else "") + ")", ""] + table(rows, False) + [""]
    else:
        chosen = sorted(random.Random(int(digest, 16)).sample(data.corpus, min(count, len(data.corpus))),
                        key=lambda r: r.id)
        out = (["## Corpus rows (#385)", "",
                f"{len(chosen)} of the {len(data.corpus):,} rows of `Scripts/data/drill-examples/{bx.CORPUS_FILE}`, "
                f"drawn by `random.Random(int(sha256, 16)).sample(rows, {len(chosen)})` with the file's sha256 "
                f"`{digest}`; "
                + note, ""] + table(chosen, False) + [""])
    if not no_skipped:
        out += ([f"### The corpus rows of skipped cells ({len(skipped)})", "",
                 "The corpus rows of cells in the base's skip file, shipped or not: a row that ships wins its cell and "
                 "the skip line stays as its fallback (kyukhin 2026-11-28).", ""]
                + table(skipped, True) + [""])
    return out


def sample(count: int, source: Path | None, base: str | None = None, corpus: int = 0, no_skipped: bool = False,
           by_risk: bool = False, round_base: str | None = None) -> int:
    path = DATA / bx.DATA_FILE
    digest = hashlib.sha256(path.read_bytes()).hexdigest()
    snapshot = read_rows()  # the draw and the round counts read the same rows
    rows = snapshot
    skips: dict[str, str] = base_skips(base) if base is not None else {}
    if base is not None:
        old = base_ids(base)
        rows = [r for r in rows if r["id"] not in old]
    before = base_rows(round_base) if round_base is not None else {}
    if by_risk:
        if sum(n for _, n in RISK_REREAD) != count:
            sys.exit(f"--by-risk draws {' + '.join(str(n) for _, n in RISK_REREAD)} re-read rows: --sample "
                     f"{sum(n for _, n in RISK_REREAD)}")
        drawn = risk_draw(rows, lambda r: {reread_group(r, before)}, RISK_REREAD, int(digest, 16),
                          lambda r: int(r["id"]))
    else:
        drawn = [("", sorted(random.Random(int(digest, 16)).sample(rows, min(count, len(rows))),
                             key=lambda r: int(r["id"])))]
    chosen = [r for _, group in drawn for r in group]
    forms: dict[str, tuple[str, ...]] = {}
    infinitives: frozenset[str] = frozenset()
    if source is not None and source.is_file():
        reader = bx.read_only(source)
        forms = {c.key: c.forms for c in drill_cells.drill_cells(reader)[1]}
        infinitives = bx.aorist_infinitives(reader)
    by_source = collections.Counter(r["source"] for r in rows)
    replaced = any(r["cell"] in skips for r in chosen)
    out = ["# Drill examples: a sample for review", "",
           "Written by `Scripts/drill_examples.py --sample` "
           "([0134-example-sentences.md](../../docs/specs/0134-example-sentences.md), \"Checks\", 3). Do not edit "
           "by hand.", "",
           "kyukhin reads the Greek, the English and the Russian. A wrong form or a wrong meaning: its cause is "
           "fixed, the rows it touched are generated again and a new sample is drawn. A Wiktionary row's Greek and "
           "English are Wiktionary's; its Russian is generated.", ""]
    if round_base is not None:
        before_corpus = base_corpus(round_base)
        added = base_ids(base) if base is not None else set()
        counts = round_counts(before_corpus, bx.read_tsv(DATA / bx.CORPUS_FILE, bx.CORPUS_COLUMNS),
                              {i: r for i, r in before.items() if i not in added}, snapshot,
                              {r["cell"]: r for r in bx.read_tsv(DATA / bx.SKIPPED_FILE, bx.SKIPPED_COLUMNS)})
        out += round_header(round_base, counts)
    if corpus:
        out += corpus_sample(corpus, skips, forms, infinitives, no_skipped, by_risk) + ["## Rows of `ell.tsv`", ""]
    how = (f"drawn by risk against `{round_base}` (0134, \"How the data was made\", 5): rows whose texts did not "
           "change are left ok, rows whose texts changed, other than the first sample's reviewer's (`model`), are "
           "rewritten; each group by one `random.Random(int(sha256, 16))` with the file's sha256 "
           f"`{digest}`, so nobody picks them; in id order within a group." if by_risk else
           f"drawn by `random.Random(int(sha256, 16)).sample(rows, {len(chosen)})` with the file's sha256 "
           f"`{digest}`, so nobody picks them; in id order.")
    out += [f"{len(chosen)} of the {len(rows):,} rows of `Scripts/data/drill-examples/{bx.DATA_FILE}`"
            + (f" that `{base}`'s file does not hold, the rows the ticket adds" if base is not None else "") + " (" +
            ", ".join(f"{source} {by_source[source]:,}" for source in bx.SOURCE_IDS) + "), " + how, ""]
    number = 0
    for name, group in drawn:
        if name:
            wanted = dict(RISK_REREAD)[name]
            out += [f"### {name[0].upper() + name[1:]} ({len(group)}"
                    + (f" of {wanted} asked" if len(group) < wanted else "") + ")", ""]
        out += ["| # | id | Source | Cell | Greek | English | Russian |" + (" Skip it replaces |" if replaced else ""),
                "|---" * (7 + replaced) + "|"]
        for r in group:
            number += 1
            origin = f"Wiktionary ({r['page']})" if r["source"] == "wiktionary" else r["source"]
            out.append(f"| {number} | {r['id']} | {bx.cell(origin)} | {bx.cell(label(r['cell']))} | "
                       f"{highlight(r['text'], r['cell'], forms, infinitives)} | {bx.cell(r['eng'])} | "
                       f"{bx.cell(r['rus'])} |" + (f" {bx.cell(skips.get(r['cell'], '—'))} |" if replaced else ""))
        if name:
            out.append("")
    SAMPLE_REPORT.write_text("\n".join(out).rstrip("\n") + "\n", encoding="utf-8")
    print(f"Wrote {SAMPLE_REPORT} ({len(chosen)} rows, seed from sha256 {digest[:12]}"
          + (f"; {corpus} corpus rows" if corpus else "") + (", by risk" if by_risk else "") + ")")
    return 0


CORPUS_LAST_ID = "ell-corpus-last-id.txt"


def add_corpus(path: Path) -> int:
    """#385: append checked corpus rows to ell-corpus.tsv with new ids and
    their texts hashes; refuse a row whose document is not in the documents
    file, or whose cell has a corpus row already. One import at a time: the
    data folder is locked from the first read to the replacement."""
    lock = os.open(DATA, os.O_RDONLY)
    try:
        fcntl.flock(lock, fcntl.LOCK_EX)
        return _add_corpus(path)
    finally:
        os.close(lock)


def _add_corpus(path: Path) -> int:
    data = bx.read_drill_data(DATA, {}, "")
    lines = path.read_text(encoding="utf-8").split("\n")
    header = lines[0].split("\t")
    lacking = [c for c in bx.CORPUS_COLUMNS if c not in header and c not in ("id", "texts_sha256")]
    if lacking:
        sys.exit(f"{path}: no column {', '.join(lacking)}")
    rows = [r.__dict__ | {"id": str(r.id)} for r in data.corpus]
    cells = {r.cell for r in data.corpus}
    mark = DATA / CORPUS_LAST_ID  # the highest id ever given: a row taken out never frees its id for another sentence
    ever = int(mark.read_text().strip()) if mark.exists() else bx.CORPUS_IDS
    next_id = max([ever] + [r.id for r in data.corpus] + [int(r["sentence_id"]) for r in data.reading_rows
                   if bx.source_of(int(r["sentence_id"])) == bx.CORPUS]) + 1
    added = 0
    for number, line in enumerate(lines[1:], 2):
        if not line:
            continue
        values = line.split("\t")
        if len(values) > len(header):
            sys.exit(f"{path}:{number}: {len(values)} fields, the header has {len(header)}")
        if len(set(header)) != len(header):
            sys.exit(f"{path}: a column name twice in the header")
        fields = dict(zip(header, values))
        # `original` as the document has it, runs of whitespace as one space; the rest NFC.
        row = {c: " ".join(fields.get(c, "").split()) if c == "original" else bx.nfc(fields.get(c, ""))
               for c in bx.CORPUS_COLUMNS}
        if row["doc"] not in data.documents:
            sys.exit(f"{path}:{number}: document {row['doc']!r} is not in {bx.DOCUMENTS_FILE}")
        if not row["cell"] or row["cell"] in cells:
            sys.exit(f"{path}:{number}: no cell, or {bx.CORPUS_FILE} has a row for {row['cell']} already")
        bound = bx.texts_hash(row["text"], row["eng"], row["rus"])
        if row["texts_sha256"] and row["check"] == "ok" and row["texts_sha256"] != bound:
            sys.exit(f"{path}:{number}: the hash is not the texts' (an edit after the check): check the row again")
        if not row["texts_sha256"]:  # every row binds its texts, whatever its `check`: the corpus gate needs it
            row["texts_sha256"] = bound
        row["id"] = str(next_id)
        next_id += 1
        cells.add(row["cell"])
        rows.append(row)
        added += 1
    target = DATA / bx.CORPUS_FILE
    scratch = target.with_name(target.name + ".new")  # the corpus stays whole if the write fails
    with open(scratch, "w", encoding="utf-8", newline="\n") as f:
        f.write("\t".join(bx.CORPUS_COLUMNS) + "\n")
        for r in sorted(rows, key=lambda r: int(r["id"])):
            f.write("\t".join(str(r[c]) for c in bx.CORPUS_COLUMNS) + "\n")
    reserved = mark.with_name(mark.name + ".new")  # the ids are reserved before the rows show, atomically
    reserved.write_text(f"{next_id - 1}\n")
    reserved.replace(mark)
    scratch.replace(target)
    print(f"Added {added} rows to {DATA / bx.CORPUS_FILE}; build_examples.py checks them (the corpus gate)")
    return 0


def pairs(source: Path, out: Path | None) -> int:
    """The cell rows of a built file that no verdict covers (#371): the pair
    gate's misses (`build_examples.unchecked_pairs`), and the twin cells'
    rows with no ok aspect verdict (#390, `build_examples.unread_twin_pairs`),
    as the next batch of the check, in sentence id order."""
    reader = bx.read_only(source)
    found = reader.execute("""
        SELECT w.word, w.sentence_id, w.form_start, w.form_length, s.text,
               (SELECT text FROM example_translation t WHERE t.sentence_id = s.id AND t.lang = 'eng'),
               (SELECT text FROM example_translation t WHERE t.sentence_id = s.id AND t.lang = 'rus')
        FROM example_word w JOIN example_sentence s ON s.id = w.sentence_id
        WHERE w.lang = 'ell' AND instr(w.word, '|') > 0 ORDER BY w.sentence_id, w.word""").fetchall()
    data = bx.read_drill_data(DATA, {}, "")
    texts = {sid: (text, eng or "", rus or "") for _, sid, _, _, text, eng, rus in found}
    verdicts = bx.data_verdicts(data, texts)
    stored = bx.Rows([], [], [("ell", key, 1, sid, start, length) for key, sid, start, length, *_ in found])
    open_ = set(bx.unchecked_pairs(stored, verdicts))
    pool, cells = drill_cells.drill_cells(reader)
    twins = {c.key for pair in bx.twin_pairs(pool, cells) for c in (pair.first, pair.second)}
    open_aspect = set(bx.unread_twin_pairs(stored, twins, bx.aspect_verdicts(data, texts)))
    rows = [(key, str(sid), bx.texts_hash(*texts[sid]), SOURCE_NAMES[bx.source_of(sid)], text[start:start + length],
             text, eng or "", rus or "", "+".join(name for name, group in (("pair", open_), ("aspect", open_aspect))
                                                  if (key, sid) in group))
            for key, sid, start, length, text, eng, rus in found if (key, sid) in open_ | open_aspect]
    text = "\n".join("\t".join(r) for r in [PAIR_COLUMNS, *rows]) + "\n"
    if out is None:
        sys.stdout.write(text)
    else:
        out.mkdir(parents=True, exist_ok=True)
        (out / "pairs.tsv").write_text(text, encoding="utf-8")
    print(f"{len(rows):,} of {len(found):,} cell rows have no verdict ({len(open_):,} pair, {len(open_aspect):,} aspect)"
          + (f": {out / 'pairs.tsv'}" if out is not None else ""), file=sys.stderr)
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--todo", action="store_true", help="List the open cells of a scope.")
    mode.add_argument("--add", type=Path, metavar="FILE", help="Append rows to ell.tsv with new ids.")
    mode.add_argument("--add-corpus", type=Path, metavar="FILE",
                      help="Append checked corpus rows to ell-corpus.tsv with new ids (#385).")
    mode.add_argument("--sample", type=int, metavar="N", help="Write the review sample of N rows.")
    mode.add_argument("--pairs", action="store_true", help="List the cell rows of --source that no verdict covers.")
    parser.add_argument("--scope", default="A2/A2", help="Verb lists up to / tenses up to (default A2/A2: 2.0).")
    parser.add_argument("--source", type=Path, default=DEFAULT_SOURCE,
                        help="A built full file or Greek pack (default: the cache's full file).")
    parser.add_argument("--out", type=Path,
                        help="With --todo: write todo.tsv and words-<level>.tsv here; with --pairs: pairs.tsv.")
    parser.add_argument("--base", metavar="REV",
                        help="With --sample: draw only the rows whose id is not in REV's ell.tsv (a git revision).")
    parser.add_argument("--corpus", type=int, default=0, metavar="M",
                        help="With --sample: first M corpus rows, then the corpus rows of the cells REV skipped.")
    parser.add_argument("--no-skipped", action="store_true",
                        help="With --sample --corpus: leave out the corpus rows of the cells REV skipped (#385).")
    parser.add_argument("--by-risk", action="store_true",
                        help="With --sample --round-base: draw the second sample's groups by risk (#385).")
    parser.add_argument("--round-base", metavar="REV",
                        help="With --sample: the review round's base; the header gives the round's verdict counts "
                             "against it (#385).")
    args = parser.parse_args()
    if (args.base or args.corpus or args.no_skipped or args.by_risk or args.round_base) and not args.sample:
        parser.error("--base, --corpus, --no-skipped, --by-risk and --round-base go with --sample")
    if args.by_risk and not args.round_base:
        parser.error("--by-risk groups the re-read rows against --round-base")
    if args.add:
        return add(args.add)
    if args.add_corpus:
        return add_corpus(args.add_corpus)
    if args.sample:
        return sample(args.sample, args.source, args.base, args.corpus, args.no_skipped, args.by_risk,
                      args.round_base)
    if args.pairs:
        return pairs(args.source, args.out)
    return todo(args.source, args.scope, args.out)


if __name__ == "__main__":
    sys.exit(main())
