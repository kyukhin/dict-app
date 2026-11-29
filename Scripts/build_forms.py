#!/usr/bin/env python3
"""
build_forms.py
Greek word forms from Wiktionary, a static data step of
`build_dictionaries.py` (docs/specs/0136-word-forms.md, "Pipeline: Greek
forms (#141)"). It fills `lemma`, `tagset`, `paradigm`, `form_lookup` and
`form_link` (#143) and the forms' `data_source` row, reads `entries` only,
and writes the QA report `Scripts/reports/forms-qa.md`. Its QA gates raise,
so a failing gate fails the dictionary build.

Input: the Greek lines (`lang_code` el) of kaikki.org's raw Wiktextract dump
of the English Wiktionary. kaikki.org keeps only its latest dump, so the
filtered subset `Scripts/data/kaikki-el-<date>.jsonl.gz` (Git LFS) is the pin:
`inputs.json` records it with its sha256 and the dump's URL, date and sha256,
and the step checks it before use. The step works offline; only the
frequency list of the QA report is downloaded (pinned, to the cache).
`Scripts/data/forms-fixes.tsv` fixes typos of Wiktionary's tables cell by
cell (#365), reviews its imperative cells (#362: a past form dropped or
kept, a rare form tagged), adds forms a verb's cell lacks (#378: `add`) and
tags a present form that makes no continuous form (#390: `present-only`);
a fix whose wrong form is no longer in the subset, or an `add` whose form
its cell already holds, fails a gate, and so does an imperative cell spelt
like a past form of its verb (the past-form flag) without a `drop` or
`keep` row, and a present form spelt like the dependent beside another
present form (the aspect flag) without a `present-only` or `keep` row.

Usage (from the repository root):
    python3 Scripts/build_forms.py --self-check
        offline, on Scripts/fixtures/kaikki-el-sample.jsonl: builds twice,
        compares the table hashes and checks the spec's cases
    python3 Scripts/build_forms.py --standalone out.sqlite \\
            --headwords Scripts/.cache/dictionaries-full.sqlite
        the step alone, into its own file, with the QA report; the Greek
        headwords come from the full file of build_dictionaries.py (since
        #237 the bundle holds English only)
    python3 Scripts/build_forms.py --refresh
        streams the current dump (about 3 GB), writes a new dated subset and
        its inputs.json entry; a refresh is a reviewed PR of its own
    python3 Scripts/build_forms.py --make-fixture
        rewrites the self-check fixture from the pinned subset
"""

from __future__ import annotations

import argparse
import collections
import gzip
import hashlib
import io
import json
import os
import re
import sqlite3
import sys
import tempfile
import unicodedata
import urllib.parse
import urllib.request
from dataclasses import dataclass
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import inputs  # noqa: E402
from build_greek import normalize_greek  # noqa: E402  (the one Greek folding, #87)
from drill_cells import verb_slot  # noqa: E402  (`ParadigmLayout.verbSlot`, the tables' slots)

SCRIPTS_DIR = Path(__file__).resolve().parent
REPO = SCRIPTS_DIR.parent
REPORT = SCRIPTS_DIR / "reports" / "forms-qa.md"
FIXTURE = SCRIPTS_DIR / "fixtures" / "kaikki-el-sample.jsonl"
ALLOWLIST = SCRIPTS_DIR / "data" / "forms-allowlist.tsv"
# Typos of Wiktionary's tables that the subset keeps, fixed cell by cell
# (#365), the reviewed imperative cells (#362) and the forms a verb's cell
# lacks (#378).
FIXES = SCRIPTS_DIR / "data" / "forms-fixes.tsv"
FIX_COLUMNS = ("lemma", "tags", "wrong", "right", "kind")
FIX_KINDS = ("replace", "first", "drop", "keep", "rare", "add", "present-only")
# The kinds that name no right form: `-` in its column (#362, #390).
NO_RIGHT_KINDS = frozenset({"drop", "keep", "rare", "present-only"})
NO_RIGHT = "-"
# The kind that names no wrong form: `-` in its column (#378).
NO_WRONG_KINDS = frozenset({"add"})
# The kinds that review a past-form flag (#362).
FLAG_KINDS = frozenset({"drop", "keep"})
# The tag `present-only` puts on a present form that makes no θα / να + present
# form (#390): LibreDict's, never Wiktextract's. The kinds that review an
# aspect flag (#390).
PRESENT_ONLY = "present-only"
ASPECT_FLAG_KINDS = frozenset({PRESENT_ONLY, "keep"})

DUMP_URL = "https://kaikki.org/dictionary/raw-wiktextract-data.jsonl.gz"
DUMP_PAGE = "https://kaikki.org/dictionary/rawdata.html"
SUBSET_PREFIX = "Scripts/data/kaikki-el-"
# hermitdave/FrequencyWords, OpenSubtitles 2018 (CC BY-SA 4.0): a QA input
# only, never shipped.
FREQUENCY_KEY = "frequencywords/el_50k.txt"

LANG = "ell"
GREEK_DICTIONARIES = ("freedict-ell-eng", "wordnet-ell-eng")
DATA_SOURCE = {
    "id": "wiktionary-ell-forms",
    "kind": "word_forms",
    "display_name": "Wiktionary (Greek word forms)",
    "license": "CC BY-SA 4.0",
    "url": "https://kaikki.org/dictionary/",
}

# Gates (spec, "Coverage metric"): `build()` raises below them.
GATE_VERBS = 0.95
GATE_NOUNS = 0.90
GATE_FINDABLE = 0.87
SIZE_BUDGET = 25_000_000  # bytes, the forms tables with their indexes
TOP_LEMMAS = 500
TOP_TOKENS = 5_000

SCHEMA = """
-- Greek word forms (#141). A lemma's text key is (lang, word, pos); user
-- data never stores lemma.id.
CREATE TABLE lemma (
    id              INTEGER PRIMARY KEY,
    lang            TEXT NOT NULL,
    word            TEXT NOT NULL,   -- NFC
    word_normalized TEXT NOT NULL,   -- build_greek.normalize_greek(word)
    pos             TEXT NOT NULL,   -- Wiktextract POS
    UNIQUE (lang, word, pos)
);
CREATE INDEX idx_lemma_word_normalized ON lemma(word_normalized);

-- Wiktextract tags, sorted and space-separated.
CREATE TABLE tagset (
    id   INTEGER PRIMARY KEY,
    tags TEXT NOT NULL UNIQUE
);

-- Inflection table cells in table order.
CREATE TABLE paradigm (
    lemma_id  INTEGER NOT NULL,
    ord       INTEGER NOT NULL,
    form      TEXT    NOT NULL,   -- NFC, one word
    tagset_id INTEGER NOT NULL,
    PRIMARY KEY (lemma_id, ord)
) WITHOUT ROWID;

-- Folded form -> lemma. Every lookup uses the primary-key prefix form_norm.
CREATE TABLE form_lookup (
    form_norm TEXT    NOT NULL,
    lemma_id  INTEGER NOT NULL,
    tagset_id INTEGER NOT NULL,   -- the first cell in table order with this key
    PRIMARY KEY (form_norm, lemma_id)
) WITHOUT ROWID;

-- A link page's own spelling, when it is no cell of its lemma's table
-- (#143): στυλός -> στυλό, βόλε -> βώλος. form_lookup holds links by the
-- folded key only, and another word can fold alike (στύλος, βολέ); with a
-- cell of the table, paradigm already holds the spelling.
CREATE TABLE form_link (
    form     TEXT    NOT NULL,   -- NFC, the link page's word
    lemma_id INTEGER NOT NULL,
    PRIMARY KEY (form, lemma_id)
) WITHOUT ROWID;
"""
TABLES = ("lemma", "tagset", "paradigm", "form_lookup", "form_link")
KEY_ORDER = {"lemma": "id", "tagset": "id", "paradigm": "lemma_id, ord",
             "form_lookup": "form_norm, lemma_id", "form_link": "form, lemma_id"}


# ---------------------------------------------------------------------------
# Rules
# ---------------------------------------------------------------------------

# Table rows that carry no form.
META_TAGS = frozenset({"romanization", "table-tags", "inflection-template", "class"})
OPEN_POS = frozenset({"verb", "noun", "adj", "adv"})
PERSONS = frozenset({"first-person", "second-person", "third-person"})
CASES = frozenset({"nominative", "genitive", "accusative", "vocative"})
# Hidden from tables (#144) but searchable.
HIDDEN = frozenset({"rare", "archaic", "dated"})

# A one-word cell can carry a note: a trailing parenthesised remark, nested
# once at most (`κάνω (κάμνω →)`, `σκέφτομαι (→ σκέπτομαι (sképtomai))`), or
# footnote marks (`έμπαινε²`, `θέλουν² (θένε)`). Both are stripped before the
# one-word test; a cell that is only a note (`(κακίστρες (kakístres))`) stays
# multi-word.
CELL_NOTE = re.compile(r"(?<=\S)\s*\((?:[^()]|\([^()]*\))*\)$")
FOOTNOTE_MARKS = re.compile(r"[⁰¹²³⁴⁵⁶⁷⁸⁹⁺]+$")
# Contracted verbs give both conjugations in one cell: `θυμάμαι - θυμούμαι`,
# `οδηγώ - οδηγάω`. Each variant is a cell of its own.
VARIANT_SEPARATOR = " - "

# Spelling no Greek word has, left by template errors: two accents
# (`γόνιμός`, `εκστρατεύόμαστε`) or a final sigma inside the word
# (`άφυλλοςος`, the whole word given as the stem). Accents are the acute
# (tonos), grave and circumflex; breathings and the diaeresis are not.
ACCENT_MARKS = frozenset("\u0301\u0300\u0342")

# A link's aspect, when its tags have none, comes from its gloss: "first-person
# singular simple past of μεταθέτω" is perfective (#142 captions it as aorist).
ASPECTS = frozenset({"perfective", "imperfective"})

# Closed-class words Wiktionary tables sometimes carry as junk cells (the
# article ο in καλύπτω's table). Compared exactly: NFC and lowercase, never
# folded, which would also block κάνεις → κάνω (κανείς).
STOPLIST = frozenset("""
    ο η το οι τα του της των τον την τη τους τις ένας μία μια ένα ενός μιας έναν
    και κι αν όταν είτε ή ότι πως που αλλά μα ενώ ούτε ουδέ όμως γιατί επειδή αφού ώστε μήπως
    να θα ας δεν δε μην μη
    σε στο στη στην στον στα στους στις στου στης με για από προς χωρίς κατά μετά παρά ως ώς
    μου σου μας σας εγώ εσύ εμείς εσείς
    """.split())

# Pages without form-of markup: "first-person singular dependent active of
# πηγαίνω and πάω". The description must name a grammatical category.
GREEK_LETTER = "Ͱ-Ͽἀ-῿"
GLOSS_RE = re.compile(
    rf"^(?P<desc>[a-z][a-z \-/,]*?) (?:form )?of "
    rf"(?P<targets>[{GREEK_LETTER}][^\s(),:]*(?: \([^)]*\))?"
    rf"(?: (?:and|or) [{GREEK_LETTER}][^\s(),:]*(?: \([^)]*\))?)*)")
GRAMMAR_WORD = re.compile(
    r"person|singular|plural|present|past|imperfect|aorist|dependent|imperative|participle|"
    r"genitive|accusative|vocative|nominative|feminine|neuter|masculine|comparative|"
    r"superlative|alternative|passive|active|perfective|imperfective|subjunctive|future|"
    r"infinitive|diminutive|spelling|form")
# A gloss that names a synonym ("a formal synonym of τσαγκάρης") is a
# meaning, not a form link, though "formal" holds the grammar word "form"
# (#143, Kirill 2026-11-01).
SYNONYM = re.compile(r"\bsynonym\b")
# A sense about a periphrastic form ("θα κάνεις: second-person singular
# perfective future of κάνω") is a "… of X" gloss of a multi-word form.
PERIPHRASTIC = ("θα ", "να ")
# Gloss words → Wiktextract tags; other words are dropped.
GLOSS_TAGS = {word: (word,) for word in (
    "first-person", "second-person", "third-person", "singular", "plural",
    "nominative", "genitive", "accusative", "vocative", "masculine", "feminine", "neuter",
    "present", "past", "perfective", "imperfective", "dependent", "indicative",
    "imperative", "subjunctive", "participle", "infinitive", "nonfinite",
    "active", "passive", "comparative", "superlative", "diminutive", "alternative")}
GLOSS_TAGS.update({
    "imperfect": ("imperfect", "imperfective"),   # as the tables tag it
    "aorist": ("past", "perfective"),
    "simple": ("perfective",),                    # simple past = aorist
    "perfect": ("past",),                         # perfect participle: γραμμένος
    "mediopassive": ("passive",),
    "spelling": ("alternative",),
})


def nfc(s: str) -> str:
    return unicodedata.normalize("NFC", s)


def is_greek_word(s: str) -> bool:
    """One word of Greek letters (with their accents), nothing else."""
    if not s:
        return False
    for ch in unicodedata.normalize("NFD", s):
        category = unicodedata.category(ch)
        if category == "Mn":
            continue
        cp = ord(ch)
        if not (0x0370 <= cp <= 0x03FF or 0x1F00 <= cp <= 0x1FFF) or not category.startswith("L"):
            return False
    return True


def letters(s: str) -> str:
    """`s` folded to bare lowercase letters: `normalize_greek`, then every
    combining mark dropped (also the ones it keeps, such as a caron)."""
    return "".join(ch for ch in unicodedata.normalize("NFD", normalize_greek(s))
                   if unicodedata.category(ch) != "Mn")


def misspelling(form: str) -> str | None:
    """Why `form` cannot be a Greek word, or None."""
    if sum(ch in ACCENT_MARKS for ch in unicodedata.normalize("NFD", form)) > 1:
        return "two accents"
    if "ς" in form[:-1]:
        return "final sigma inside the word"
    return None


def strip_note(form: str) -> str:
    return FOOTNOTE_MARKS.sub("", CELL_NOTE.sub("", form))


def gloss_tags(desc: str) -> tuple:
    return tuple(sorted({tag for word in re.split(r"[ /,]+", desc) for tag in GLOSS_TAGS.get(word, ())}))


def read_allowlist(path: Path = ALLOWLIST) -> set[tuple[str, str, str]]:
    """`form<TAB>lemma<TAB>pos` lines; `#` starts a comment."""
    entries = set()
    for line in path.read_text(encoding="utf-8").splitlines():
        line = line.split("#", 1)[0].strip()
        if line:
            form, lemma, pos = (nfc(part.strip()) for part in line.split("\t"))
            entries.add((form, lemma, pos))
    return entries


@dataclass(frozen=True)
class Fix:
    """A fix of one table cell (forms-fixes.tsv): `replace` puts `right` in
    the place of `wrong`; `first` puts `right` before `wrong`, which stays,
    moving a `right` that follows it. With `-` as `right` (#362): `drop`
    takes `wrong` out of the cell, `keep` changes nothing (a reviewed
    past-form flag), `rare` tags `wrong` rare, which hides it from the
    tables and the drill and keeps it searchable, `present-only` (#390) tags
    the present form `wrong` `present-only`, so θα / να + present leave it
    out and it stays in its cell. With `-` as `wrong`
    (#378): `add` puts `right` in a verb's cell that lacks it, after the
    lemma's last cell."""
    lemma: str
    tags: tuple
    wrong: str
    right: str
    kind: str


def read_fixes(path: Path = FIXES) -> list[Fix]:
    """The header `FIX_COLUMNS`, then one row per cell; `#` starts a comment
    line. The tags are the cell's, space-separated. An `add` row's tags must
    give a shown verb slot (`verb_slot`: no `rare`, `archaic` or `dated`),
    so its form shows in the table and the drill; `collect` also refuses
    one whose tag set no cell of the subset has (#378)."""
    fixes, header = [], False
    for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        fields = tuple(nfc(part.strip()) for part in line.split("\t"))
        if not header:
            if fields != FIX_COLUMNS:
                raise RuntimeError(f"{path.name}:{number}: the header must be {' '.join(FIX_COLUMNS)}")
            header = True
            continue
        if len(fields) != len(FIX_COLUMNS) or not all(fields) or fields[4] not in FIX_KINDS:
            raise RuntimeError(f"{path.name}:{number}: {len(FIX_COLUMNS)} fields, the kind one of {FIX_KINDS}")
        lemma, tags, wrong, right, kind = fields
        if (right == NO_RIGHT) != (kind in NO_RIGHT_KINDS):
            raise RuntimeError(f"{path.name}:{number}: `{NO_RIGHT}` as the right form for "
                               f"{', '.join(sorted(NO_RIGHT_KINDS))} only, a right form for the others")
        if (wrong == NO_RIGHT) != (kind in NO_WRONG_KINDS):
            raise RuntimeError(f"{path.name}:{number}: `{NO_RIGHT}` as the wrong form for "
                               f"{', '.join(sorted(NO_WRONG_KINDS))} only, a wrong form for the others")
        sorted_tags = tuple(sorted(set(tags.split())))
        if kind in NO_WRONG_KINDS and verb_slot(frozenset(sorted_tags)) is None:
            raise RuntimeError(f"{path.name}:{number}: an `{kind}` row's tags must give a shown verb slot "
                               f"(no rare, archaic or dated): {tags}")
        fixes.append(Fix(lemma, sorted_tags, wrong, right, kind))
    if not header:
        # An empty or comment-only file would apply nothing and pass the
        # stale gate as 0 of 0 (CodeRabbit on #370).
        raise RuntimeError(f"{path.name}: no header; the first line that is no comment must be {' '.join(FIX_COLUMNS)}")
    return fixes


def fix_use(fix: Fix, word: str) -> str:
    """The QA report's line for an applied fix."""
    change = (fix.right if fix.kind in NO_WRONG_KINDS else fix.wrong if fix.kind in NO_RIGHT_KINDS
              else f"{fix.wrong} → {fix.right}")
    return f"{change} ({fix.kind}) in the table of {word}: {' '.join(fix.tags)}"


def apply_fixes(word: str, cells: list[tuple], fixes: list[Fix], forms: Forms,
                pos: str = "verb") -> tuple[list[tuple], list[tuple]]:
    """Step 2's table fixes on a lemma's cells, in file order: each fix whose
    (wrong, tags) is a cell of the table, and each `add` whose verb has a
    table without (right, tags). A fix that applies to no table is stale
    (`collect` lists it, `run` fails). Returns the cells and the ones that
    `drop` rows took out."""
    dropped = []
    for fix in fixes:
        if fix.lemma != word:
            continue
        if fix.kind == "add":
            # A form in a cell the subset lacks (#378), after the lemma's last
            # cell, so after the forms its cell holds. Stale when the lemma has
            # no table or the cell holds the form already (a new snapshot).
            added = (fix.right, fix.tags)
            if pos != "verb" or not cells or added in cells:
                continue
            cells = cells + [added]
            forms.fixed.add(fix)
            forms.fix_uses.append(fix_use(fix, word))
            continue
        cell = (fix.wrong, fix.tags)
        if cell not in cells:
            continue
        if fix.kind == "replace":
            cells = [(fix.right, tags) if (form, tags) == cell else (form, tags) for form, tags in cells]
        elif fix.kind == "first":
            # The right form goes before the wrong one; one already before
            # it stays, one after it moves (CodeRabbit on #370; the short
            # imperatives of #362).
            cells, right = list(cells), (fix.right, fix.tags)
            wrong_at = cells.index(cell)
            if right not in cells[:wrong_at]:
                if right in cells:
                    cells.remove(right)
                cells.insert(wrong_at, right)
        elif fix.kind == "drop":
            # A cell left without a form is gone: the table shows "—" (#362).
            cells = [c for c in cells if c != cell]
            dropped.append(cell)
        elif fix.kind == "rare":
            # The rule for rare forms then hides it from the tables and the
            # drill; form_lookup keeps it (#362: ιδές).
            rare = (fix.wrong, tuple(sorted(set(fix.tags) | {"rare"})))
            cells = [rare if c == cell else c for c in cells]
        elif fix.kind == PRESENT_ONLY:
            # The form stays in its present cell, with the tag the generated
            # θα / να + present forms read (#390: πάω).
            tagged = (fix.wrong, tuple(sorted(set(fix.tags) | {PRESENT_ONLY})))
            cells = [tagged if c == cell else c for c in cells]
        # `keep` changes nothing: a reviewed past-form flag (#362).
        forms.fixed.add(fix)
        forms.fix_uses.append(fix_use(fix, word))
    return cells, dropped


def unknown_add_tags(fixes: list[Fix], tag_sets: set[tuple]) -> list[Fix]:
    """The `add` rows whose tag set no cell of the subset has: a typo in the
    tags cannot invent one (#378)."""
    return [fix for fix in fixes if fix.kind in NO_WRONG_KINDS and fix.tags not in tag_sets]


# The imperative tenses and the cells each is compared with by the past-form
# flag (#362): the simple imperative comes from the dependent, the
# continuous one from the present.
IMPERATIVE_REFERENCE = {"imperativeSimple": "dependent", "imperativeContinuous": "present"}
PAST_SLOTS = frozenset({"aorist", "imperfect"})
# A reference form's letters that the imperative may lack at its end.
FLAG_MARGIN = 4


def finite_slot(tags: tuple) -> tuple[str, str] | None:
    """(slot, person) of a shown finite cell (`ParadigmLayout.verbSlot`), else None."""
    match = verb_slot(frozenset(tags))
    return (match[1][1], match[1][2]) if match and match[1][0] == "finite" else None


def past_form_flags(cells: list[tuple], dropped: list[tuple] = ()) -> list[tuple]:
    """The past-form flag (#362), on a verb's cells after the fixes: an
    imperative form (εσύ or εσείς, either voice) spelt (NFC, lowercase) as
    an aorist or imperfect form of the same verb, any person or voice, that
    shares fewer first letters (folded) with every form of its reference
    (the dependent for the simple imperative, the present for the
    continuous one; same person, either voice) than that form's length less
    `FLAG_MARGIN`. διήρκεσε (διαρκέσεις) is flagged; μίλησε (μιλήσεις) and
    έλα are not. The cells that `drop` rows took out are checked too, so
    the report lists every flag with its row. Returns (form, tags) pairs in
    table order, each once."""
    past, references = set(), collections.defaultdict(list)
    for form, tags in cells:
        slot = finite_slot(tags)
        if slot and slot[0] in PAST_SLOTS:
            past.add(nfc(form).lower())
        elif slot and slot[0] in IMPERATIVE_REFERENCE.values():
            references[slot].append(letters(form))
    flags = []
    for form, tags in list(cells) + list(dropped):
        slot = finite_slot(tags)
        if not slot or slot[0] not in IMPERATIVE_REFERENCE or nfc(form).lower() not in past:
            continue
        folded = letters(form)
        if all(len(os.path.commonprefix([folded, ref])) < len(ref) - FLAG_MARGIN
               for ref in references[(IMPERATIVE_REFERENCE[slot[0]], slot[1])]):
            if (form, tags) not in flags:
                flags.append((form, tags))
    return flags


def unreviewed_flags(forms: Forms) -> list[tuple]:
    """The gate of #362: the flags without a `drop` or `keep` row."""
    return [flag for flag in forms.flags if flag[3] not in FLAG_KINDS]


def aspect_flags(cells: list[tuple]) -> list[tuple]:
    """The aspect flag (#390), on a verb's cells after the fixes: a present
    form (either voice) is flagged when the dependent cell of the same voice
    and person holds the same spelling (NFC, lowercase) and the present cell
    holds another form that the dependent cell does not. θα / να + that form
    is then a simple form inside a continuous cell. A one-word verb is not
    flagged (κάνω: the present and the dependent are both κάνω). A
    `present-only` tag is read off, so a form flags before and after its row.
    Returns (form, tags) pairs, tags without `present-only`, in table order,
    each once."""
    present, dependent = {}, collections.defaultdict(set)
    for form, tags in cells:
        plain = tuple(tag for tag in tags if tag != PRESENT_ONLY)
        match = verb_slot(frozenset(plain))
        if not match or match[1][0] != "finite" or match[1][1] not in ("present", "dependent"):
            continue
        key = (match[0], match[1][2])
        if match[1][1] == "present":
            present.setdefault(key, []).append((form, plain))
        else:
            dependent[key].add(nfc(form).lower())
    flags = []
    for key, forms in present.items():
        spelt = [(form, tags) for form, tags in forms if nfc(form).lower() in dependent[key]]
        if len(spelt) < len(forms):
            flags += [flag for flag in spelt if flag not in flags]
    order = {(form, tuple(t for t in tags if t != PRESENT_ONLY)): i for i, (form, tags) in reversed(list(enumerate(cells)))}
    return sorted(flags, key=lambda flag: order[flag])


def unreviewed_aspect_flags(forms: Forms) -> list[tuple]:
    """The gate of #390: the aspect flags without a `present-only` or `keep` row."""
    return [flag for flag in forms.aspect_flags if flag[3] not in ASPECT_FLAG_KINDS]


# ---------------------------------------------------------------------------
# The step
# ---------------------------------------------------------------------------

@dataclass(frozen=True)
class Link:
    form: str     # the page's word
    pos: str      # the page's POS
    target: str
    tags: tuple
    kind: str     # form_of, alt_of, gloss


class Forms:
    """The forms tables in memory, with what every rule caught."""

    def __init__(self):
        self.pages = self.lemma_pages = self.form_pages = 0
        self.junk = collections.Counter()
        self.samples = collections.defaultdict(list)   # rule -> examples
        self.stop_hits: list[str] = []
        self.other_tables: list[str] = []              # tables declined from another word
        self.bare_endings: list[str] = []
        self.allow_uses: list[str] = []
        self.allowed: set[tuple] = set()               # the allowlist entries used
        self.fixed: set = set()                        # the table fixes applied (Fix)
        self.fix_uses: list[str] = []
        self.stale_fixes: list = []                    # fixes whose wrong form is in no table
        self.flags: list[tuple] = []                   # #362: (lemma, form, tags, the reviewing row's kind or None)
        self.aspect_flags: list[tuple] = []            # #390: the same, for the aspect flag
        self.unresolved = collections.Counter()
        self.link_kinds = collections.Counter()
        self.link_aspects = 0                          # links whose aspect comes from the gloss
        self.lemmas: list[tuple] = []                  # (id, word, word_normalized, pos)
        self.cells: dict[int, list[tuple]] = {}        # lemma id -> [(form, tags)]
        self.lookup: dict[tuple, tuple] = {}           # (form_norm, lemma id) -> (rank, tags)
        self.link_forms: list[tuple] = []              # (form, lemma id) of the kept links
        self.spelled_links: list[tuple] = []           # form_link: (form, lemma id), sorted

    def catch(self, rule: str, example: str, keep: int = 20) -> None:
        self.junk[rule] += 1
        if len(self.samples[rule]) < keep:
            self.samples[rule].append(example)


def table_cells(entry: dict, forms: Forms, word: str) -> list[tuple]:
    """The entry's table cells (forms with a `source`) that pass the
    per-cell rules, in table order."""
    cells = []
    for item in entry.get("forms", []):
        if not item.get("source"):
            continue  # head-template forms: the table has them
        tags = tuple(sorted(set(item.get("tags", []))))
        if META_TAGS & set(tags):
            continue
        raw = nfc(item.get("form", "").strip())
        variants = [part.strip() for part in raw.split(VARIANT_SEPARATOR)]
        if len(variants) > 1 and any(is_greek_word(strip_note(part)) for part in variants):
            forms.catch("cell split into its ' - ' variants (kept)", f"{raw}@{word}")
        else:
            variants = [raw]
        for form in variants:
            bare = strip_note(form)
            if bare != form and is_greek_word(bare):
                forms.catch("note or footnote mark stripped (kept)", f"{form}@{word}")
                form = bare
            if any(ch.isspace() for ch in form):
                forms.catch("multi-word cell", f"{form}@{word}")
            elif not is_greek_word(form):
                forms.catch("placeholder or non-Greek cell", f"{form}@{word}")
            elif reason := misspelling(form):
                forms.catch(f"misspelt cell: {reason}", f"{form}@{word}")
            elif any(tag.startswith("error-") for tag in tags):
                forms.catch("cell tagged error-*", f"{form}@{word}")
            elif "future" in tags:
                forms.catch("single-word future cell", f"{form}@{word}")
            else:
                cells.append((form, tags))
    return cells


def sense_links(entry: dict, word: str, pos: str, forms: Forms) -> tuple[list[Link], bool]:
    """The links of every sense, and whether the entry is a lemma page (a
    sense without form-of or alt-of markup and without a "… of X" gloss)."""
    links, is_lemma = [], False
    for sense in entry.get("senses", []):
        tags = tuple(sorted(set(sense.get("tags", [])) - {"form-of", "alt-of"}))
        gloss = (sense.get("glosses") or [""])[0]
        if sense.get("form_of") or sense.get("alt_of"):
            # The cell rules for markup links: `error-*` (γάτος → γάτα) and a
            # single-word `future` (πέρδεσαι, "present/future of πέρδομαι").
            if any(tag.startswith("error-") for tag in tags) or "future" in tags:
                forms.catch("link tagged error-* or future", f"{word} → {gloss[:60]}")
                continue
            found = GLOSS_RE.match(gloss)
            aspect = ASPECTS & set(gloss_tags(found.group("desc"))) if found else set()
            if ASPECTS & set(tags) or len(aspect) != 1:
                aspect = set()
            tags = tuple(sorted(set(tags) | aspect))
        targets = [(t, tags, "form_of") for t in sense.get("form_of") or []]
        targets += [(t, tuple(sorted(set(tags) | {"alternative"})), "alt_of")
                    for t in sense.get("alt_of") or []]
        if targets:
            found_links = [Link(word, pos, nfc(t["word"]), tg, kind) for t, tg, kind in targets if t.get("word")]
            forms.link_aspects += len(found_links) if aspect else 0
            links += found_links
            continue
        if gloss.startswith(PERIPHRASTIC):
            continue  # "θα κάνεις: … future of κάνω": a multi-word form, no link
        found = GLOSS_RE.match(gloss)
        if found and GRAMMAR_WORD.search(found.group("desc")):
            if not SYNONYM.search(found.group("desc")):
                for target in re.split(r" (?:and|or) ", found.group("targets")):
                    links.append(Link(word, pos, nfc(target.split(" (")[0]), gloss_tags(found.group("desc")), "gloss"))
                continue
            forms.catch("synonym gloss: a meaning, no link", f"{word}: {gloss[:60]}")
        is_lemma = True
    return links, is_lemma


def stopped(form: str, lemma_word: str, lemma_pos: str) -> bool:
    return (lemma_pos in OPEN_POS and form.lower() in STOPLIST
            and form.lower() != lemma_word.lower())


def stem(word: str) -> str:
    """The headword's letters without its ending, as the table checks use
    it: without the last two letters, or the last four in -μαι (θυμάμαι →
    θυμ). Too short a headword gives an empty stem, which every cell has."""
    folded = letters(word)
    return folded[:-4] if folded.endswith("μαι") else folded[:-2]


def another_words_table(word: str, cells: list[tuple]) -> bool:
    """Step 3: no cell is the headword or begins with its stem. Wiktionary
    declined another word there (κρεατομηχανή holds μηχανή's forms) or
    gave the template no stem (αισώπειος holds ος, α, ου). A suppletive
    table keeps its headword (βλέπω holds βλέπω and είδα, δω)."""
    head, start = letters(word), stem(word)
    return all(letters(form) != head and not letters(form).startswith(start) for form, _ in cells)


def slot_endings(tables) -> set[tuple]:
    """(tags, ending): what follows the stem in the cells of the tables
    ((headword, cells) pairs), slot by slot (γραφόμαστε gives όμαστε)."""
    endings = set()
    for word, cells in tables:
        head, start = letters(word), stem(word)
        for form, tags in cells:
            folded = letters(form)
            shared = len(os.path.commonprefix([head, folded]))
            if shared >= max(len(start), 2) and len(folded) > shared:
                endings.add((tags, folded[shared:]))
    return endings


def bare_ending(form: str, tags: tuple, word: str, endings: set) -> bool:
    """Step 3: the cell is only the ending that other tables give the same
    slot, and does not begin like its headword (σαλπάρω: όμαστε, ούν). Not
    checked for a stem of one letter or none, whose forms are almost
    endings themselves (είμαι: όντας)."""
    folded = letters(form)
    return (len(stem(word)) >= 2 and folded[:1] != letters(word)[:1]
            and (tags, folded) in endings)


def collect(lines, allowlist: set, fixes: list[Fix] = ()) -> Forms:
    """Steps 1 to 6 of the spec on the subset's lines, in memory, with the
    table fixes (`fixes`) applied to the cells of step 2."""
    forms = Forms()
    fixes_of: dict[str, list[Fix]] = collections.defaultdict(list)
    for fix in fixes:
        fixes_of[fix.lemma].append(fix)
    pages: dict[tuple, list] = {}  # (word, pos) of lemma pages -> their entries
    links: list[Link] = []
    for raw in lines:
        entry = json.loads(raw)
        if entry.get("lang_code") != "el":
            continue
        forms.pages += 1
        word, pos = nfc(entry.get("word", "")), entry.get("pos", "")
        page_links, is_lemma = sense_links(entry, word, pos, forms)
        links += page_links
        if is_lemma:
            forms.lemma_pages += 1
            pages.setdefault((word, pos), []).append(entry)
        else:
            forms.form_pages += 1

    # 1. Lemmas: one per (word, pos), ids in (word, pos) order.
    lemma_ids: dict[str, list[tuple]] = collections.defaultdict(list)  # word -> [(pos, id)]
    lemma_info: dict[int, tuple] = {}
    tables: dict[int, list[tuple]] = {}
    subset_cells: dict[int, list[tuple]] = {}
    for word, pos in sorted(pages):
        if not is_greek_word(word):
            forms.catch("multi-word or non-Greek lemma", f"{word}/{pos}")
            continue
        lemma_id = len(forms.lemmas) + 1
        forms.lemmas.append((lemma_id, word, normalize_greek(word), pos))
        lemma_ids[word].append((pos, lemma_id))
        lemma_info[lemma_id] = (word, pos)
        # 2. Cells, as the subset gives them after the cell rules.
        subset_cells[lemma_id] = [cell for entry in pages[(word, pos)] for cell in table_cells(entry, forms, word)]

    # An `add` row takes a tag set that some cell of the subset has (#378).
    unknown = unknown_add_tags(list(fixes), {tags for cells in subset_cells.values() for _, tags in cells})
    if unknown:
        raise RuntimeError(f"{FIXES.name}: an `add` row's tag set is no cell's of the subset: "
                           + "; ".join(f"{f.right} of {f.lemma} ({' '.join(f.tags)})" for f in unknown))

    # The tag `present-only` is LibreDict's: a subset cell that has it fails (#390).
    carrying = sorted({f"{form}@{lemma_info[i][0]}" for i, cells in subset_cells.items()
                       for form, tags in cells if PRESENT_ONLY in tags})
    if carrying:
        raise RuntimeError(f"the subset has cells tagged `{PRESENT_ONLY}`, LibreDict's own tag: " + ", ".join(carrying))

    for lemma_id, cells in subset_cells.items():
        word, pos = lemma_info[lemma_id]
        # 2-3. The table fixes, the pronoun template guard, tables of another word.
        cells, dropped = apply_fixes(word, cells, fixes_of.get(word, []), forms, pos)
        if pos == "verb":
            # The past-form flag (#362), with the row that reviewed each.
            flagged = past_form_flags(cells, dropped)
            reviews = {(f.wrong, f.tags): f.kind for f in fixes_of.get(word, []) if f.kind in FLAG_KINDS}
            forms.flags += [(word, form, tags, reviews.get((form, tags))) for form, tags in flagged]
            # The aspect flag (#390), with the row that reviewed each.
            aspected = aspect_flags(cells)
            aspect_reviews = {(f.wrong, f.tags): f.kind for f in fixes_of.get(word, [])
                              if f.kind in ASPECT_FLAG_KINDS and f in forms.fixed}
            forms.aspect_flags += [(word, form, tags, aspect_reviews.get((form, tags))) for form, tags in aspected]
            # A `keep` reviews either flag; one whose cell neither catches (a
            # fix ended it, #378) is stale, like a fix that finds no cell,
            # and so is a `present-only` row its flag no longer fires on.
            for fix in fixes_of.get(word, []):
                at = (fix.wrong, fix.tags)
                if fix in forms.fixed and ((fix.kind == "keep" and at not in flagged and at not in aspected)
                                           or (fix.kind == PRESENT_ONLY and at not in aspected)):
                    forms.fixed.discard(fix)
                    forms.fix_uses.remove(fix_use(fix, word))
        if pos == "pron" and len(PERSONS & {t for _, tags in cells for t in tags}) > 1:
            for form, _ in cells:
                forms.catch("cell of a pronoun table that mixes persons", f"{form}@{word}")
            cells = []
        if cells and another_words_table(word, cells):
            forms.other_tables.append(f"{word} ({pos}): {cells[0][0]}, …")
            forms.junk["cell of a table declined from another word"] += len(set(cells))
            cells = []
        tables[lemma_id] = cells

    # 5. Repeats, the stoplist; 3. bare endings, against the endings of
    # every table; 6. lookup rows.
    endings = slot_endings((lemma_info[i][0], cells) for i, cells in tables.items())
    for lemma_id, cells in tables.items():
        word, pos = lemma_info[lemma_id]
        kept, seen = [], set()
        for form, tags in cells:
            if (form, tags) in seen:
                continue
            seen.add((form, tags))
            if stopped(form, word, pos):
                if (form, word, pos) in allowlist:
                    forms.allowed.add((form, word, pos))
                    forms.allow_uses.append(f"{form} in the table of {word} ({pos})")
                else:
                    forms.stop_hits.append(f"{form} in the table of {word} ({pos})")
                    forms.junk["stoplisted form"] += 1
                    continue
            elif bare_ending(form, tags, word, endings):
                forms.bare_endings.append(f"{form}@{word}")
                forms.junk["bare ending"] += 1
                continue
            kept.append((form, tags))
        forms.cells[lemma_id] = kept
        for order, (form, tags) in enumerate(kept, 1):
            key = (normalize_greek(form), lemma_id)
            if key not in forms.lookup:
                forms.lookup[key] = ((0, order), tags)
        # 6. The head form, when no cell has its key.
        forms.lookup.setdefault((normalize_greek(word), lemma_id), ((2, 0), ()))

    # 4. Links, following form pages for up to 2 steps.
    targets_of: dict[str, list[str]] = collections.defaultdict(list)
    for link in links:
        if link.target not in targets_of[link.form]:
            targets_of[link.form].append(link.target)

    def resolve(target: str, depth: int = 0) -> list[str]:
        if target in lemma_ids:
            return [target]
        if depth >= 2:
            return []
        found = []
        for step in targets_of.get(target, ()):
            found += [w for w in resolve(step, depth + 1) if w not in found]
        return found

    for index, link in enumerate(links):
        forms.link_kinds[link.kind] += 1
        if not is_greek_word(link.form):
            forms.catch("link from a multi-word or non-Greek page", f"{link.form} → {link.target}")
            continue
        candidates = [c for w in resolve(link.target) for c in lemma_ids[w]]
        if not candidates:
            forms.unresolved[link.target] += 1
            continue
        chosen = [i for p, i in candidates if p == link.pos] or [i for _, i in candidates]
        for lemma_id in chosen:
            word, pos = lemma_info[lemma_id]
            if stopped(link.form, word, pos):
                if (link.form, word, pos) in allowlist:
                    forms.allowed.add((link.form, word, pos))
                    forms.allow_uses.append(f"{link.form} → {word} ({pos}, {link.kind})")
                else:
                    forms.stop_hits.append(f"{link.form} → {word} ({pos}, {link.kind})")
                    forms.junk["stoplisted form"] += 1
                    continue
            forms.link_forms.append((link.form, lemma_id))
            key = (normalize_greek(link.form), lemma_id)
            if key not in forms.lookup or forms.lookup[key][0] > (1, index):
                forms.lookup[key] = ((1, index), link.tags)

    forms.stale_fixes = [fix for fix in fixes if fix not in forms.fixed]
    # 6. Link spellings: a link page that is no cell of its lemma's table.
    cell_forms = {i: {form for form, _ in cells} for i, cells in forms.cells.items()}
    forms.spelled_links = sorted({(form, i) for form, i in forms.link_forms if form not in cell_forms.get(i, ())})
    return forms


def write_tables(conn: sqlite3.Connection, forms: Forms, version: str) -> None:
    """Step 7: the tables in key order, plus the data_source row."""
    tag_strings = sorted({" ".join(tags) for cells in forms.cells.values() for _, tags in cells}
                         | {" ".join(tags) for _, tags in forms.lookup.values()})
    tagset_id = {tags: i for i, tags in enumerate(tag_strings, 1)}
    with conn:
        conn.executemany("INSERT INTO tagset(id, tags) VALUES (?, ?)",
                         [(i, tags) for tags, i in tagset_id.items()])
        conn.executemany("INSERT INTO lemma(id, lang, word, word_normalized, pos) VALUES (?, ?, ?, ?, ?)",
                         [(i, LANG, word, norm, pos) for i, word, norm, pos in forms.lemmas])
        conn.executemany("INSERT INTO paradigm(lemma_id, ord, form, tagset_id) VALUES (?, ?, ?, ?)",
                         [(i, order, form, tagset_id[" ".join(tags)])
                          for i in sorted(forms.cells)
                          for order, (form, tags) in enumerate(forms.cells[i], 1)])
        conn.executemany("INSERT INTO form_lookup(form_norm, lemma_id, tagset_id) VALUES (?, ?, ?)",
                         [(norm, i, tagset_id[" ".join(tags)])
                          for (norm, i), (_, tags) in sorted(forms.lookup.items())])
        conn.executemany("INSERT INTO form_link(form, lemma_id) VALUES (?, ?)", forms.spelled_links)
        conn.execute("INSERT INTO data_source(id, kind, display_name, version, license, url) "
                     "VALUES (:id, :kind, :display_name, :version, :license, :url)",
                     {**DATA_SOURCE, "version": version})


def table_hashes(conn: sqlite3.Connection) -> dict[str, tuple[int, str]]:
    """Rows and the sha256 of each forms table's rows in key order."""
    result = {}
    for table in TABLES:
        digest, rows = hashlib.sha256(), 0
        for row in conn.execute(f"SELECT * FROM {table} ORDER BY {KEY_ORDER[table]}"):
            digest.update(json.dumps(row, ensure_ascii=False, separators=(",", ":")).encode() + b"\n")
            rows += 1
        result[table] = (rows, digest.hexdigest())
    return result


def table_size(conn: sqlite3.Connection) -> dict[str, int]:
    """Bytes per forms table with its indexes (dbstat)."""
    sizes = dict.fromkeys(TABLES, 0)
    for table, size in conn.execute(f"""
            SELECT m.tbl_name, SUM(d.pgsize) FROM dbstat AS d JOIN sqlite_master AS m ON m.name = d.name
            WHERE m.tbl_name IN ({",".join("?" * len(TABLES))}) GROUP BY m.tbl_name""", TABLES):
        sizes[table] = size
    return sizes


def shipped_size(conn: sqlite3.Connection) -> dict[str, int]:
    """`table_size` as the file ships. The build VACUUMs last, which packs
    the pages; measured on a `VACUUM INTO` copy, so the gate sees that."""
    with tempfile.TemporaryDirectory() as folder:
        copy = Path(folder) / "sizing.sqlite"
        conn.execute("VACUUM INTO ?", (str(copy),))
        sizing = sqlite3.connect(copy)
        try:
            return table_size(sizing)
        finally:
            sizing.close()


# ---------------------------------------------------------------------------
# QA: coverage, findability, report, gates
# ---------------------------------------------------------------------------

def has_table(pos: str, cells: list[tuple]) -> bool:
    """What a learner sees as a table: a verb with a finite cell, or a noun or
    adjective with two case cells. Hidden (rare, archaic, dated) cells do
    not count."""
    shown = [set(tags) for _, tags in cells if not HIDDEN & set(tags)]
    if pos == "verb":
        return any(PERSONS & tags and "participle" not in tags for tags in shown)
    return sum(1 for tags in shown if CASES & tags) >= 2


def coverage(forms: Forms, headwords: set[str], frequency: list[tuple[str, int]]) -> dict:
    lemma = {i: (word, norm, pos) for i, word, norm, pos in forms.lemmas}
    by_norm = collections.defaultdict(set)
    for i, (_, norm, _) in lemma.items():
        by_norm[norm].add(i)
    lookup = collections.defaultdict(set)
    for norm, i in forms.lookup:
        lookup[norm].add(i)
    tables = {i: has_table(lemma[i][2], forms.cells.get(i, [])) for i in lemma}

    tokens = [(normalize_greek(nfc(token.lower())), count) for token, count in frequency]
    classes = collections.Counter()
    examples = collections.defaultdict(list)
    for (token, _), (raw, _) in zip(tokens[:TOP_TOKENS], frequency[:TOP_TOKENS]):
        if not any(0x0370 <= ord(ch) <= 0x03FF or 0x1F00 <= ord(ch) <= 0x1FFF for ch in token):
            kind = "not Greek"
        elif token in headwords:
            kind = "headword"
        elif any(lemma[i][1] in headwords for i in lookup.get(token, ())):
            kind = "via forms"
        elif lookup.get(token):
            kind = "lemma missing from the dictionaries"
        else:
            kind = "unknown"
        classes[kind] += 1
        if len(examples[kind]) < 40:
            examples[kind].append(raw)

    score = collections.Counter()
    for token, count in tokens:
        for i in lookup.get(token, set()) | by_norm.get(token, set()):
            score[i] += count
    top = {}
    for pos in ("verb", "noun", "adj"):
        ranked = sorted((i for i in score if lemma[i][2] == pos), key=lambda i: (-score[i], lemma[i][0]))
        ranked = ranked[:TOP_LEMMAS]
        own = [i for i in ranked if tables[i]]
        linked = [i for i in ranked if not tables[i] and any(
            j != i and lemma[j][2] == pos and tables[j] for j in lookup.get(lemma[i][1], ()))]
        missing = [lemma[i][0] for i in ranked if not tables[i] and i not in linked]
        top[pos] = {"ranked": len(ranked), "own": len(own), "linked": len(linked), "missing": missing}

    lemmas_by_pos = collections.Counter(pos for _, _, _, pos in forms.lemmas)
    tables_by_pos = collections.Counter(lemma[i][2] for i, shown in tables.items() if shown)
    keys = collections.Counter(norm for norm, _ in forms.lookup)
    return {"classes": classes, "examples": examples, "top": top,
            "lemmas_by_pos": lemmas_by_pos, "tables_by_pos": tables_by_pos,
            "keys": len(keys), "ambiguous": sum(1 for n in keys.values() if n > 1)}


def stop_violations(forms: Forms, allowlist: set) -> list[str]:
    """Stoplisted forms that still map to a verb (the gate; 0 by the filter)."""
    lemma = {i: (word, pos) for i, word, _, pos in forms.lemmas}
    found = [(form, i) for i, cells in forms.cells.items() for form, _ in cells] + forms.link_forms
    return sorted({f"{form} → {lemma[i][0]}" for form, i in found
                   if lemma[i][1] == "verb" and stopped(form, *lemma[i])
                   and (form, *lemma[i]) not in allowlist})


def percent(part: int, whole: int) -> str:
    return f"{100 * part / whole:.1f}%" if whole else "n/a"


def report(forms: Forms, qa: dict, hashes: dict, sizes: dict, pins: dict, gates: list, allowlist: set) -> str:
    subset_key = pins["subset_key"]
    subset, frequency = pins["subset"], pins["frequency"]
    paradigm_rows = hashes["paradigm"][0]
    lines = [
        "# Greek word forms: QA report",
        "",
        "Written by `Scripts/build_forms.py` on every build of the forms step "
        "([0136-word-forms.md](../../docs/specs/0136-word-forms.md)). Do not edit by hand.",
        "",
        "## Snapshot",
        "",
        "| Input | Pin |",
        "|---|---|",
        f"| Greek subset | `{subset_key}`, sha256 `{subset['sha256']}`, {subset.get('lines', 0):,} lines |",
        f"| Dump | enwiktionary {subset['dump_date']}, {subset['dump_url']}, {subset['dump_bytes']:,} bytes, "
        f"{subset['dump_lines']:,} lines, sha256 `{subset['dump_sha256']}` |",
        f"| Frequency list (QA only) | {frequency['url']}, sha256 `{frequency['sha256']}` |",
        "",
        "## Counts",
        "",
        f"- Pages: {forms.pages:,} ({forms.lemma_pages:,} lemma pages, {forms.form_pages:,} form pages)",
        f"- Lemmas: {len(forms.lemmas):,} ("
        + ", ".join(f"{pos} {n:,}" for pos, n in sorted(qa["lemmas_by_pos"].items(), key=lambda x: (-x[1], x[0])))
        + ")",
        f"- Lemmas with a table: {sum(qa['tables_by_pos'].values()):,} ("
        + ", ".join(f"{pos} {n:,}" for pos, n in sorted(qa["tables_by_pos"].items(), key=lambda x: (-x[1], x[0])))
        + ")",
        f"- Table cells: {paradigm_rows:,}; lookup rows: {hashes['form_lookup'][0]:,}; lookup keys: {qa['keys']:,}, "
        f"of which ambiguous (more than one lemma): {qa['ambiguous']:,}; tag sets: {hashes['tagset'][0]:,}",
        "- Links: " + ", ".join(f"{kind} {n:,}" for kind, n in sorted(forms.link_kinds.items()))
        + f"; aspect taken from the gloss: {forms.link_aspects:,}"
        + f"; unresolved targets: {len(forms.unresolved):,} ({sum(forms.unresolved.values()):,} links)"
        + f"; link spellings that are no cell of their lemma's table (`form_link`): {hashes['form_link'][0]:,}",
        "",
        "## Junk caught",
        "",
        "| Rule | Caught | Samples |",
        "|---|---|---|",
    ]
    for rule, count in sorted(forms.junk.items()):
        sample = "" if rule == "stoplisted form" else ", ".join(forms.samples[rule][:12])
        lines.append(f"| {rule} | {count:,} | {sample} |")
    lines += ["", f"### Tables declined from another word ({len(forms.other_tables)}, all)", ""]
    lines += [", ".join(forms.other_tables) or "None."]
    lines += ["", f"### Bare endings ({len(forms.bare_endings)}, all)", ""]
    lines += [", ".join(forms.bare_endings) or "None."]
    lines += ["", f"### Stoplist hits ({len(forms.stop_hits)}, all)", ""]
    lines += [f"- {hit}" for hit in forms.stop_hits] or ["None."]
    unused = sorted(f"{f} → {lemma} ({pos})" for f, lemma, pos in allowlist - forms.allowed)
    lines += ["", f"### Allowlist uses ({len(forms.allow_uses)}, all)", ""]
    lines += [f"- {use}" for use in forms.allow_uses] or ["None."]
    if unused:
        lines += ["", "Unused allowlist entries: " + ", ".join(unused)]
    lines += ["", f"### Table fixes ({len(forms.fix_uses)}, all; `{FIXES.relative_to(REPO)}`)", ""]
    lines += [f"- {use}" for use in forms.fix_uses] or ["None."]
    lines += ["", f"### Imperative cells spelt like a past form ({len(forms.flags)}, all; #362)", "",
              "The past-form flag and the row of `forms-fixes.tsv` that reviewed it; a flag without a "
              "`drop` or `keep` row fails the build.", ""]
    lines += [f"- {form} in the table of {word}: {' '.join(tags)}: {kind or 'NO ROW'}"
              for word, form, tags, kind in forms.flags] or ["None."]
    lines += ["", f"### Present forms spelt like the dependent beside another present form ({len(forms.aspect_flags)}, all; #390)",
              "", "The aspect flag and the row of `forms-fixes.tsv` that reviewed it: θα / να + such a form is a "
              "simple form in a continuous cell. A flag without a `present-only` or `keep` row fails the build.", ""]
    lines += [f"- {form} in the table of {word}: {' '.join(tags)}: {kind or 'NO ROW'}"
              for word, form, tags, kind in forms.aspect_flags] or ["None."]
    lines += ["", "### Unresolved link targets (top 50)", ""]
    top_unresolved = sorted(forms.unresolved.items(), key=lambda x: (-x[1], x[0]))[:50]
    lines += [", ".join(f"{target} ({n})" for target, n in top_unresolved) or "None."]

    lines += ["", "## Coverage", "", "| Gate | Measured | Needed | Result |", "|---|---|---|---|"]
    lines += [f"| {name} | {measured} | {needed} | {'pass' if ok else 'FAIL'} |" for name, measured, needed, ok in gates]
    for pos, label in (("verb", "verbs"), ("noun", "nouns"), ("adj", "adjectives (reported, not gated)")):
        t = qa["top"][pos]
        lines += ["", f"**Top-{TOP_LEMMAS} {label}**: covered {t['own'] + t['linked']} of {t['ranked']} "
                  f"({percent(t['own'] + t['linked'], t['ranked'])}): own table {t['own']}, via a linked lemma "
                  f"{t['linked']}. Missing ({len(t['missing'])}): " + (", ".join(t["missing"]) or "none") + "."]
    classes = qa["classes"]
    lines += ["", f"**Top-{TOP_TOKENS:,} subtitle tokens**:", ""]
    for kind in ("headword", "via forms", "lemma missing from the dictionaries", "unknown", "not Greek"):
        sample = "" if kind in ("headword", "via forms") else ": " + ", ".join(qa["examples"][kind][:25])
        lines.append(f"- {kind}: {classes[kind]:,} ({percent(classes[kind], TOP_TOKENS)}){sample}")

    lines += ["", "## Size and table hashes", "", "| Table | Rows | Bytes (dbstat) | sha256 of the rows in key order |",
              "|---|---|---|---|"]
    for table in TABLES:
        lines.append(f"| `{table}` | {hashes[table][0]:,} | {sizes[table]:,} | `{hashes[table][1]}` |")
    lines.append(f"| total | | {sum(sizes.values()):,} | |")
    return "\n".join(lines) + "\n"


def load_frequency(path: Path) -> list[tuple[str, int]]:
    rows = []
    for line in path.read_text(encoding="utf-8").splitlines():
        token, count = line.split()
        rows.append((token, int(count)))
    return rows


def run(conn: sqlite3.Connection, cache_dir: Path, headwords_db: sqlite3.Connection,
        report_path: Path = REPORT) -> Forms:
    """Build the forms tables into `conn`, write the QA report, then raise
    if a gate fails."""
    key = subset_key()
    subset = inputs.committed(key)
    pins = inputs.pins()
    allowlist = read_allowlist()
    fixes = read_fixes()
    with gzip.open(subset, "rt", encoding="utf-8") as lines:
        forms = collect(lines, allowlist, fixes)
    write_tables(conn, forms, f"enwiktionary {pins[key]['dump_date']}")

    headwords = {row[0] for row in headwords_db.execute(
        f"SELECT word_normalized FROM entries WHERE source IN ({','.join('?' * len(GREEK_DICTIONARIES))})",
        GREEK_DICTIONARIES)}
    if not headwords:
        raise RuntimeError("No Greek headwords in entries: the forms step runs after the dictionaries")
    qa = coverage(forms, headwords, load_frequency(inputs.fetch(FREQUENCY_KEY, cache_dir)))
    hashes = table_hashes(conn)
    try:
        sizes = shipped_size(conn)
    except sqlite3.OperationalError as error:
        raise RuntimeError(f"The size gate needs SQLite with dbstat: {error}") from error

    violations = stop_violations(forms, allowlist)
    unreviewed = unreviewed_flags(forms)
    unaspected = unreviewed_aspect_flags(forms)
    verbs, nouns = qa["top"]["verb"], qa["top"]["noun"]
    findable = qa["classes"]["headword"] + qa["classes"]["via forms"]
    gates = [
        (f"Top-{TOP_LEMMAS} verbs covered", percent(verbs["own"] + verbs["linked"], verbs["ranked"]),
         f"≥ {GATE_VERBS:.0%}", verbs["own"] + verbs["linked"] >= GATE_VERBS * verbs["ranked"]),
        (f"Top-{TOP_LEMMAS} nouns covered", percent(nouns["own"] + nouns["linked"], nouns["ranked"]),
         f"≥ {GATE_NOUNS:.0%}", nouns["own"] + nouns["linked"] >= GATE_NOUNS * nouns["ranked"]),
        (f"Top-{TOP_TOKENS:,} findable", percent(findable, TOP_TOKENS), f"≥ {GATE_FINDABLE:.0%}",
         findable >= GATE_FINDABLE * TOP_TOKENS),
        ("Stoplisted forms mapping to a verb", f"{len(violations)}" + (": " + ", ".join(violations) if violations else ""),
         "0", not violations),
        ("Forms tables", f"{sum(sizes.values()) / 1e6:.1f} MB", f"≤ {SIZE_BUDGET / 1e6:.0f} MB",
         sum(sizes.values()) <= SIZE_BUDGET),
        (f"Table fixes ({FIXES.name}) that apply: the wrong form in its cell of the subset; an `add`'s "
         "verb with a table, its cell without the form (#378); a `keep` on a flag; a `present-only` on the aspect flag",
         f"{len(fixes) - len(forms.stale_fixes)} of {len(fixes)}" + "".join(
             f"; stale: {fix_use(f, f.lemma)}" for f in forms.stale_fixes),
         "all", not forms.stale_fixes),
        ("Imperative cells spelt like a past form (#362) with a drop or keep row",
         f"{len(forms.flags) - len(unreviewed)} of {len(forms.flags)}" + "".join(
             f"; no row: {form} of {word} ({' '.join(tags)})" for word, form, tags, _ in unreviewed),
         "all", not unreviewed),
        ("Present forms spelt like the dependent beside another present form (#390) with a present-only or keep row",
         f"{len(forms.aspect_flags) - len(unaspected)} of {len(forms.aspect_flags)}" + "".join(
             f"; no row: {form} of {word} ({' '.join(tags)})" for word, form, tags, _ in unaspected),
         "all", not unaspected),
    ]
    report_pins = {"subset_key": key, "subset": pins[key], "frequency": pins[FREQUENCY_KEY]}
    report_path.parent.mkdir(parents=True, exist_ok=True)
    report_path.write_text(report(forms, qa, hashes, sizes, report_pins, gates, allowlist), encoding="utf-8")

    print(f"  {len(forms.lemmas):,} lemmas, {hashes['paradigm'][0]:,} cells, {hashes['form_lookup'][0]:,} "
          f"lookup rows, {hashes['tagset'][0]:,} tag sets; {len(forms.stop_hits)} stoplist hits, "
          f"{len(forms.unresolved):,} unresolved link targets")
    for name, measured, needed, ok in gates:
        print(f"  {'ok  ' if ok else 'FAIL'} {name}: {measured} (needs {needed})")
    print(f"  QA report: {report_path}")
    failed = [name for name, _, _, ok in gates if not ok]
    if failed:
        raise RuntimeError("Forms QA gates failed: " + "; ".join(failed) + f" (see {report_path})")
    return forms


def build(conn: sqlite3.Connection, cache_dir: Path) -> None:
    """The `STEPS` entry point of build_dictionaries.py: runs after the
    dictionaries and reads their Greek headwords from `entries`."""
    run(conn, Path(cache_dir), conn)


def subset_key() -> str:
    """The one `inputs.json` key of the Greek subset."""
    keys = [k for k in inputs.pins() if k.startswith(SUBSET_PREFIX)]
    if len(keys) != 1:
        raise RuntimeError(f"inputs.json must pin exactly one {SUBSET_PREFIX}*.jsonl.gz, found {keys}")
    return keys[0]


# ---------------------------------------------------------------------------
# Standalone, self-check, fixture
# ---------------------------------------------------------------------------

def new_database(path: str) -> sqlite3.Connection:
    """A file with the dictionary file's core schema plus `SCHEMA`."""
    from build_dictionaries import SCHEMA as CORE_SCHEMA
    conn = sqlite3.connect(path)
    conn.execute("PRAGMA page_size = 4096")
    conn.execute("PRAGMA journal_mode = DELETE")
    conn.executescript(CORE_SCHEMA)
    conn.executescript(SCHEMA)
    return conn


def read_only(path: Path) -> sqlite3.Connection:
    return sqlite3.connect(f"file:{urllib.parse.quote(str(path.resolve()))}?mode=ro", uri=True)


def standalone(output: Path, headwords: Path, cache_dir: Path) -> int:
    output.unlink(missing_ok=True)
    conn = new_database(str(output))
    try:
        run(conn, cache_dir, read_only(headwords))
        conn.execute("VACUUM")
        sizes = table_size(conn)
        print(f"  after VACUUM: forms tables {sum(sizes.values()):,} bytes, file {output.stat().st_size:,} bytes")
    finally:
        conn.close()
    return 0


# The pages of the self-check fixture: (word, pos), cut from the pinned subset.
FIXTURE_PAGES = [
    ("γράφω", "verb"), ("έγραψα", "verb"), ("ξέρω", "verb"), ("ξέρεις", "verb"),
    ("πηγαίνω", "verb"), ("πάω", "verb"), ("αγαπάω", "verb"), ("αγαπώ", "verb"),
    ("καλύπτω", "verb"), ("σαλπάρω", "verb"), ("διαβαίνω", "verb"), ("βλέπω", "verb"),
    ("δω", "verb"), ("έχω", "verb"), ("κάνω", "verb"), ("τα", "pron"), ("σπίτι", "noun"),
    ("καλός", "adj"), ("θα", "particle"), ("παράς", "noun"),
    ("θυμάμαι", "verb"), ("μεταθέτω", "verb"), ("μετέθεσα", "verb"), ("γόνιμος", "adj"),
    ("κρεατομηχανή", "noun"), ("αισώπειος", "adj"),
]
FIXTURE_KEYS = ("word", "pos", "lang_code", "senses", "forms")
SENSE_KEYS = ("glosses", "tags", "form_of", "alt_of")
FORM_KEYS = ("form", "tags", "source")


def make_fixture() -> int:
    """Write the fixture: the FIXTURE_PAGES lines of the pinned subset, cut
    to the keys the step reads, in subset order."""
    wanted = set(FIXTURE_PAGES)
    out = []
    with gzip.open(inputs.committed(subset_key()), "rt", encoding="utf-8") as lines:
        for raw in lines:
            entry = json.loads(raw)
            if (entry.get("word"), entry.get("pos")) not in wanted:
                continue
            entry = {k: entry[k] for k in FIXTURE_KEYS if k in entry}
            entry["senses"] = [{k: s[k] for k in SENSE_KEYS if k in s} for s in entry.get("senses", [])]
            entry["forms"] = [{k: f[k] for k in FORM_KEYS if k in f} for f in entry.get("forms", [])]
            out.append(json.dumps(entry, ensure_ascii=False, separators=(",", ":")))
    FIXTURE.parent.mkdir(parents=True, exist_ok=True)
    FIXTURE.write_text("\n".join(out) + "\n", encoding="utf-8")
    print(f"Wrote {len(out)} lines to {FIXTURE.relative_to(REPO)}")
    return 0


def synthetic_checks() -> list[tuple[str, bool]]:
    """Each rule on its own, on made-up pages: the edge cases the real
    fixture does not isolate (empty input, link depth, every cell rule, the
    allowlist file format, the table test, line order)."""
    def page(word, pos, forms=(), senses=({"glosses": ["a meaning"]},), lang="el"):
        return json.dumps({"word": word, "pos": pos, "lang_code": lang, "senses": list(senses),
                           "forms": [{"form": f, "tags": list(t), "source": "conjugation"} for f, t in forms]},
                          ensure_ascii=False)

    def form_of(target):
        return {"glosses": [f"form of {target}"], "form_of": [{"word": target}], "tags": ["form-of"]}

    present1 = ("active", "first-person", "imperfective", "indicative", "present", "singular")
    imperative = ("active", "imperative", "perfective", "second-person", "singular")
    lines = [
        page("λύνω", "verb", [
            ("λύνω", present1), ("λύνω", present1),            # a repeat is stored once
            ("-", ("plural",)), ("λύνoυμε", ("plural",)),      # placeholder; Latin o
            ("θα λύσω", ("future",)), ("λύσω", ("future", "singular")),  # multi-word; single-word future
            ("έλυνα", ("error-unknown-tag",)),                 # error-*
            ("Ο", ("singular",)),                              # stoplisted, compared lowercased
            ("el-conjug-1st", ("inflection-template",)),       # meta row
            ("λύσε", imperative)]),
        page("μετά", "adv", [("μετά", ("positive",))]),        # a stoplisted lemma keeps its own headword
        page("λύνει", "verb", senses=[{"glosses": ["third-person singular present of λύνω"]}]),
        page("λύσεις", "verb", senses=[{"glosses": ["θα λύσεις: second-person singular perfective future of λύνω"]}]),
        page("λυνάκι", "noun", senses=[{"glosses": ["a small thing of λύνω"]}]),  # no grammar word: a lemma
        # Form pages followed for up to 2 steps: λυα → λυβ → λυγ → λύνω resolves,
        # λυδ → λυε → λυζ → λυη → λύνω does not (λυε is then unresolved).
        page("λυα", "verb", senses=[form_of("λυβ")]), page("λυβ", "verb", senses=[form_of("λυγ")]),
        page("λυγ", "verb", senses=[form_of("λύνω")]),
        page("λυδ", "verb", senses=[form_of("λυε")]), page("λυε", "verb", senses=[form_of("λυζ")]),
        page("λυζ", "verb", senses=[form_of("λυη")]), page("λυη", "verb", senses=[form_of("λύνω")]),
        page("λυθ", "verb", senses=[form_of("ανύπαρκτο")]),   # a target with no page
        page("καλή μέρα", "intj"),                             # multi-word lemma
        page("λύνω", "verb", [("λύνομε", present1)], lang="en"),  # another language's line
    ]

    def lemma_words(forms):
        return {word for _, word, _, _ in forms.lemmas}

    def cells_of(forms, word):
        ids = [i for i, w, _, _ in forms.lemmas if w == word]
        return [cell for i in ids for cell in forms.cells.get(i, [])]

    def lookup_targets(forms, form):
        words = {i: w for i, w, _, _ in forms.lemmas}
        return {words[i]: tags for (norm, i), (_, tags) in forms.lookup.items() if norm == normalize_greek(form)}

    forms = collect(lines, set())
    allowed = collect(lines, {("Ο", "λύνω", "verb")})
    shuffled = collect(list(reversed(lines)), set())
    empty = collect([], set())

    # Table fixes (#365): a typo replaced, a right form put first, a stale fix.
    plural2 = ("active", "imperative", "perfective", "plural", "second-person")
    present2 = ("active", "imperfective", "indicative", "present", "second-person", "singular")
    typos = [page("δένω", "verb", [("δένω", present1), ("δήνεις", present2), ("δέσε", imperative),
                                    ("δέστε", plural2)])]
    fixes = [Fix("δένω", present2, "δήνεις", "δένεις", "replace"), Fix("δένω", plural2, "δέστε", "δέσετε", "first"),
             Fix("δένω", present1, "δήνω", "δένω", "replace")]
    fixed = collect(typos, set(), fixes)
    first = [Fix("δένω", plural2, "δέστε", "δέσετε", "first")]
    moved = collect([page("δένω", "verb", [("δένω", present1), ("δέστε", plural2), ("δέσετε", plural2)])], set(), first)
    kept = collect([page("δένω", "verb", [("δένω", present1), ("δέσετε", plural2), ("δέστε", plural2)])], set(), first)

    with tempfile.TemporaryDirectory() as folder:
        allowlist = Path(folder) / "allowlist.tsv"
        allowlist.write_text("# form\tlemma\tpos\n\n"
                             + unicodedata.normalize("NFD", "παρά") + "\tπαράς\tnoun  # reviewed\n", encoding="utf-8")
        parsed = read_allowlist(allowlist)
        fix_file = Path(folder) / "fixes.tsv"
        fix_file.write_text("# a comment\n\n" + "\t".join(FIX_COLUMNS) + "\n"
                            + unicodedata.normalize("NFD", "δένω\tsingular present\tδήνω\tδένω\treplace") + "\n",
                            encoding="utf-8")
        parsed_fixes = read_fixes(fix_file)
        def fixes_refused(text: str) -> bool:
            fix_file.write_text(text, encoding="utf-8")
            try:
                read_fixes(fix_file)
                return False
            except RuntimeError:
                return True
        bad_kind_refused = fixes_refused("\t".join(FIX_COLUMNS) + "\nδένω\tpresent\tδήνω\tδένω\tswap\n")
        empty_refused = fixes_refused("")
        comments_refused = fixes_refused("# only a comment\n\n# and another\n")

    return [
        ("synthetic: empty input gives empty tables", not empty.lemmas and not empty.lookup and not empty.cells),
        ("synthetic: lines of another language are skipped", forms.pages == len(lines) - 1
         and ("λύνομε", present1) not in cells_of(forms, "λύνω")),
        ("synthetic: λύνω keeps only its real cells, a repeat once",
         cells_of(forms, "λύνω") == [("λύνω", present1), ("λύσε", imperative)]),
        ("synthetic: every cell rule counts what it caught",
         forms.junk["placeholder or non-Greek cell"] == 2 and forms.junk["multi-word cell"] == 1
         and forms.junk["single-word future cell"] == 1 and forms.junk["cell tagged error-*"] == 1
         and forms.junk["stoplisted form"] == 1 and forms.stop_hits == ["Ο in the table of λύνω (verb)"]),
        ("synthetic: the allowlist re-admits a reviewed stoplist hit",
         ("Ο", ("singular",)) in cells_of(allowed, "λύνω") and allowed.allowed == {("Ο", "λύνω", "verb")}
         and not allowed.stop_hits),
        ("synthetic: a stoplisted lemma keeps its own headword", cells_of(forms, "μετά") == [("μετά", ("positive",))]),
        ("synthetic: a gloss without markup links with its tags",
         lookup_targets(forms, "λύνει") == {"λύνω": ("present", "singular", "third-person")}),
        ("synthetic: a periphrastic sense is no lemma and no link",
         "λύσεις" not in lemma_words(forms) and not lookup_targets(forms, "λύσεις")),
        ("synthetic: a gloss without a grammar word is a lemma", "λυνάκι" in lemma_words(forms)),
        ("synthetic: form pages are followed for 2 steps, not 3",
         "λύνω" in lookup_targets(forms, "λυα") and not lookup_targets(forms, "λυδ")
         and all("λύνω" in lookup_targets(forms, w) for w in ("λυε", "λυζ", "λυη"))),
        ("synthetic: unresolved targets are counted", forms.unresolved == {"λυε": 1, "ανύπαρκτο": 1}),
        ("synthetic: a multi-word lemma is dropped and counted",
         "καλή μέρα" not in lemma_words(forms) and forms.junk["multi-word or non-Greek lemma"] == 1),
        ("synthetic: lemma ids do not depend on line order",
         forms.lemmas == shuffled.lemmas and forms.cells == shuffled.cells),
        ("synthetic: is_greek_word", is_greek_word("δω") and is_greek_word("ΐ") and is_greek_word("Ἀθῆναι")
         and not any(is_greek_word(s) for s in ("", "Αναξιμένoυς", "γράφ'", "θα γράψω", "‑η", "➤", "λύσω²"))),
        ("synthetic: a table needs a shown finite cell or two shown case cells",
         has_table("verb", [("λύνω", present1)])
         and not has_table("verb", [("λύνω", ("first-person", "present", "rare", "singular"))])
         and not has_table("verb", [("λύνοντας", ("participle", "present"))])
         and has_table("noun", [("x", ("nominative", "singular")), ("y", ("genitive", "singular"))])
         and not has_table("noun", [("x", ("nominative", "singular")), ("y", ("archaic", "genitive", "singular"))])),
        ("synthetic: the allowlist file skips comments and blank lines and NFCs its words",
         parsed == {("παρά", "παράς", "noun")}),
        ("synthetic: a table fix replaces a typo, and the typo is no lookup key any more",
         ("δένεις", present2) in cells_of(fixed, "δένω") and ("δήνεις", present2) not in cells_of(fixed, "δένω")
         and "δένω" in lookup_targets(fixed, "δένεις") and not lookup_targets(fixed, "δήνεις")),
        ("synthetic: a `first` fix puts the right form before the wrong one, which stays",
         cells_of(fixed, "δένω") == [("δένω", present1), ("δένεις", present2), ("δέσε", imperative),
                                     ("δέσετε", plural2), ("δέστε", plural2)]),
        ("synthetic: a `first` fix moves a right form that follows the wrong one before it, and keeps one that precedes",
         cells_of(moved, "δένω") == cells_of(kept, "δένω") == [("δένω", present1), ("δέσετε", plural2), ("δέστε", plural2)]),
        ("synthetic: a fix whose wrong form is in no table is stale (the build fails)",
         fixed.stale_fixes == [fixes[2]] and fixed.fixed == set(fixes[:2]) and len(fixed.fix_uses) == 2),
        ("synthetic: the fix file has a header, skips comments, NFCs, sorts the tags and refuses an unknown kind",
         parsed_fixes == [Fix("δένω", ("present", "singular"), "δήνω", "δένω", "replace")] and bad_kind_refused),
        ("synthetic: an empty or comment-only fix file has no header and is refused",
         empty_refused and comments_refused),
    ]


def synthetic_imperative_checks() -> list[tuple[str, bool]]:
    """The imperative cells of #362, on made-up pages shaped like the real
    ones: the kinds `drop`, `keep` and `rare`, `first` on a form the cell
    holds, stale rows of every kind, the past-form flag and its gate."""
    def page(word, pos, forms=()):
        return json.dumps({"word": word, "pos": pos, "lang_code": "el", "senses": [{"glosses": ["a meaning"]}],
                           "forms": [{"form": f, "tags": list(t), "source": "conjugation"} for f, t in forms]},
                          ensure_ascii=False)

    def tags(*words):
        return tuple(sorted(words))

    present1 = tags("active", "first-person", "imperfective", "indicative", "present", "singular")
    present2 = tags("active", "imperfective", "indicative", "present", "second-person", "singular")
    dependent2 = tags("active", "dependent", "indicative", "perfective", "second-person", "singular")
    aorist3 = tags("active", "indicative", "past", "perfective", "singular", "third-person")
    imperfect3 = tags("active", "imperfect", "imperfective", "indicative", "singular", "third-person")
    simple2 = tags("active", "imperative", "perfective", "second-person", "singular")
    continuous2 = tags("active", "imperative", "imperfective", "second-person", "singular")
    informal2 = tags("active", "imperative", "imperfective", "informal", "second-person", "singular")
    seen2 = tags("active", "imperative", "informal", "perfective", "second-person", "singular")
    passive1 = tags("first-person", "imperfective", "indicative", "passive", "present", "singular")
    passive_dependent2 = tags("dependent", "indicative", "passive", "perfective", "second-person", "singular")
    lines = [
        # A past form the cell's only form (διαρκώ) and one after the right form (προτείνω).
        page("διαρκώ", "verb", [("διαρκώ", present1), ("διαρκέσεις", dependent2), ("διήρκεσε", aorist3),
                                ("διήρκεσε", simple2)]),
        page("προτείνω", "verb", [("προτείνω", present1), ("προτείνεις", dependent2), ("προέτεινε", aorist3),
                                  ("πρότεινε", simple2), ("προέτεινε", simple2)]),
        # A past form that is also an informal imperative (μπαίνω: έμπαινε, kept).
        page("μπαίνω", "verb", [("μπαίνω", present1), ("μπαίνεις", present2), ("έμπαινε", imperfect3),
                                ("μπαίνε", continuous2), ("έμπαινε", informal2)]),
        # μίλησε shares its stem with μιλήσεις; μίλα is the short form.
        page("μιλάω", "verb", [("μιλάω", present1), ("μιλάς", present2), ("μιλήσεις", dependent2), ("μίλησε", aorist3),
                               ("μίλα", continuous2), ("μίλησε", simple2), ("μίλα", simple2)]),
        # έλα is no past form.
        page("έρχομαι", "verb", [("έρχομαι", passive1), ("έρθεις", passive_dependent2), ("ήρθε", aorist3),
                                 ("έλα", simple2)]),
        page("βλέπω", "verb", [("βλέπω", present1), ("δεις", dependent2), ("είδε", aorist3), ("δες", simple2),
                               ("ιδές", seen2)]),
    ]
    rows = [Fix("διαρκώ", simple2, "διήρκεσε", "-", "drop"), Fix("προτείνω", simple2, "προέτεινε", "-", "drop"),
            Fix("μπαίνω", informal2, "έμπαινε", "-", "keep"), Fix("βλέπω", seen2, "ιδές", "-", "rare"),
            Fix("μιλάω", simple2, "μίλησε", "μίλα", "first")]
    plain = collect(lines, set())
    fixed = collect(lines, set(), rows)
    unkept = collect(lines, set(), [row for row in rows if row.kind != "keep"])
    stale_rows = [Fix("μιλάω", simple2, "μίλησες", "μίλα", kind) if kind in ("replace", "first")
                  else Fix("μιλάω", simple2, "-", "μίλησε", kind) if kind in NO_WRONG_KINDS
                  else Fix("μιλάω", simple2, "μίλησες", "-", kind) for kind in FIX_KINDS]
    stale = collect(lines, set(), stale_rows)
    words = {i: w for i, w, _, _ in fixed.lemmas}

    def cells_of(forms, word):
        ids = [i for i, w, _, _ in forms.lemmas if w == word]
        return [cell for i in ids for cell in forms.cells.get(i, [])]

    def lookup(forms, form):
        return {words[i] for (norm, i) in forms.lookup if norm == normalize_greek(form)}

    def flagged(forms):
        return {(word, form): kind for word, form, _, kind in forms.flags}

    with tempfile.TemporaryDirectory() as folder:
        fix_file = Path(folder) / "fixes.tsv"
        def refused(row: str) -> bool:
            fix_file.write_text("\t".join(FIX_COLUMNS) + "\n" + row + "\n", encoding="utf-8")
            try:
                read_fixes(fix_file)
                return False
            except RuntimeError:
                return True
        dash_checks = (refused("διαρκώ\tsimple\tδιήρκεσε\tδιάρκεσε\tdrop")
                       and refused("μιλάω\tsimple\tμίλησε\t-\tfirst")
                       and not refused("διαρκώ\tsimple\tδιήρκεσε\t-\tdrop"))

    return [
        ("synthetic #362: the flag catches διήρκεσε (διαρκέσεις) and προέτεινε, and έμπαινε (μπαίνεις)",
         set(flagged(plain)) == {("διαρκώ", "διήρκεσε"), ("προτείνω", "προέτεινε"), ("μπαίνω", "έμπαινε")}),
        ("synthetic #362: the flag spares μίλησε (μιλήσεις), the short form μίλα, έλα and ιδές",
         not {"μιλάω", "έρχομαι", "βλέπω"} & {word for word, _ in flagged(plain)}),
        ("synthetic #362: a `drop` takes its form out; a cell left without a form is gone",
         cells_of(fixed, "προτείνω") == [("προτείνω", present1), ("προτείνεις", dependent2), ("προέτεινε", aorist3),
                                         ("πρότεινε", simple2)]
         and not [c for c in cells_of(fixed, "διαρκώ") if c[1] == simple2]
         and "διαρκώ" in lookup(fixed, "διήρκεσε") and fixed.lookup[(normalize_greek("διήρκεσε"),
             next(i for i, w in words.items() if w == "διαρκώ"))][1] == aorist3),
        ("synthetic #362: a `keep` changes nothing", cells_of(fixed, "μπαίνω") == cells_of(plain, "μπαίνω")),
        ("synthetic #362: a `rare` tags its form, which stays searchable",
         ("ιδές", tuple(sorted(seen2 + ("rare",)))) in cells_of(fixed, "βλέπω")
         and ("ιδές", seen2) not in cells_of(fixed, "βλέπω") and "βλέπω" in lookup(fixed, "ιδές")),
        ("synthetic #362: `first` moves a form the cell holds before the one named (μίλα / μίλησε)",
         [f for f, t in cells_of(fixed, "μιλάω") if t == simple2] == ["μίλα", "μίλησε"]),
        ("synthetic #362: the flags list their rows, a dropped form among them",
         flagged(fixed) == {("διαρκώ", "διήρκεσε"): "drop", ("προτείνω", "προέτεινε"): "drop",
                            ("μπαίνω", "έμπαινε"): "keep"} and not unreviewed_flags(fixed)),
        ("synthetic #362: a flag without a drop or keep row fails the gate",
         [(w, f) for w, f, _, _ in unreviewed_flags(plain)] == [("διαρκώ", "διήρκεσε"), ("μπαίνω", "έμπαινε"),
                                                                ("προτείνω", "προέτεινε")]
         and [(w, f) for w, f, _, _ in unreviewed_flags(unkept)] == [("μπαίνω", "έμπαινε")]),
        ("synthetic #362: a stale row of every kind fails",
         stale.stale_fixes == stale_rows and not stale.fixed),
        ("synthetic #362: `-` is the right form of drop, keep and rare only", dash_checks),
    ]


def synthetic_add_checks() -> list[tuple[str, bool]]:
    """The kind `add` of #378, on made-up pages shaped like the real ones
    and spelt as the spec's rows: a form put in a cell the table lacks, a
    form moved between cells, a second form after the cell's own, the
    stale `add`, the file's read checks, and an `add` before or after the
    `keep` of its flag."""
    def page(word, pos, forms=()):
        return json.dumps({"word": word, "pos": pos, "lang_code": "el", "senses": [{"glosses": ["a meaning"]}],
                           "forms": [{"form": f, "tags": list(t), "source": "conjugation"} for f, t in forms]},
                          ensure_ascii=False)

    def tags(*words):
        return tuple(sorted(words))

    present1 = tags("active", "first-person", "imperfective", "indicative", "present", "singular")
    present2 = tags("active", "imperfective", "indicative", "present", "second-person", "singular")
    dependent1 = tags("active", "dependent", "first-person", "indicative", "perfective", "singular")
    dependent2 = tags("active", "dependent", "indicative", "perfective", "second-person", "singular")
    imperfect1 = tags("active", "first-person", "imperfect", "imperfective", "indicative", "singular")
    imperfect3 = tags("active", "imperfect", "imperfective", "indicative", "singular", "third-person")
    aorist1 = tags("active", "first-person", "indicative", "past", "perfective", "singular")
    simple2 = tags("active", "imperative", "perfective", "second-person", "singular")
    continuous2 = tags("active", "imperative", "imperfective", "second-person", "singular")
    rare2 = tags("active", "imperative", "perfective", "rare", "second-person", "singular")
    lines = [
        # επιμένω: the aorist in the dependent's cell (Wiktionary tags it dependent).
        page("επιμένω", "verb", [("επιμένω", present1), ("επιμείνω", dependent1), ("επέμεινα", dependent1),
                                 ("επιμείνεις", dependent2), ("επέμενα", imperfect1), ("επίμεινε", simple2)]),
        # προβάλλω: the aorist's typo, and its formal second form.
        page("προβάλλω", "verb", [("προβάλλω", present1), ("προβάλω", dependent1), ("πρέβαλα", aorist1)]),
        # περιμένω: no dependent and no aorist; the imperfect αυτός is spelt as the imperative.
        page("περιμένω", "verb", [("περιμένω", present1), ("περιμένεις", present2), ("περίμενε", imperfect3),
                                  ("περίμενε", continuous2)]),
        # συλλέγω: the simple imperative tagged rare.
        page("συλλέγω", "verb", [("συλλέγω", present1), ("σύλλεξε", rare2)]),
        # τεμπελιάζω: a page with no table.
        page("τεμπελιάζω", "verb"),
    ]
    moved = [Fix("επιμένω", dependent1, "επέμεινα", "-", "drop"), Fix("επιμένω", aorist1, "-", "επέμεινα", "add")]
    second = [Fix("προβάλλω", aorist1, "πρέβαλα", "πρόβαλα", "replace"), Fix("προβάλλω", aorist1, "-", "προέβαλα", "add")]
    unrare = [Fix("συλλέγω", rare2, "σύλλεξε", "-", "drop"), Fix("συλλέγω", simple2, "-", "σύλλεξε", "add")]
    stale_adds = [Fix("επιμένω", dependent1, "-", "επιμείνω", "add"), Fix("τεμπελιάζω", aorist1, "-", "τεμπέλιασα", "add")]
    add_simple = Fix("περιμένω", simple2, "-", "περίμενε", "add")
    keep_simple = Fix("περιμένω", simple2, "περίμενε", "-", "keep")
    add_dependent = Fix("περιμένω", dependent2, "-", "περιμένεις", "add")
    fixed = collect(lines, set(), moved + second + unrare + stale_adds)
    kept_after = collect(lines, set(), [add_simple, keep_simple])
    kept_before = collect(lines, set(), [keep_simple, add_simple])
    unflagged = collect(lines, set(), [add_simple, keep_simple, add_dependent])
    words = {i: w for i, w, _, _ in fixed.lemmas}

    def cells_of(forms, word):
        ids = [i for i, w, _, _ in forms.lemmas if w == word]
        return [cell for i in ids for cell in forms.cells.get(i, [])]

    def caption(forms, form, word):
        lemma_id = next(i for i, w in words.items() if w == word)
        return forms.lookup.get((normalize_greek(form), lemma_id), (None, None))[1]

    def flagged(forms):
        return [(word, form, kind) for word, form, _, kind in forms.flags]

    try:
        collect(lines, set(), [Fix("επιμένω", tags("active", "first-person", "indicative", "past", "perfective",
                                                   "plural"), "-", "επιμείναμε", "add")])
        unknown_refused = False
    except RuntimeError:
        unknown_refused = True

    with tempfile.TemporaryDirectory() as folder:
        fix_file = Path(folder) / "fixes.tsv"
        def refused(row: str) -> bool:
            fix_file.write_text("\t".join(FIX_COLUMNS) + "\n" + row + "\n", encoding="utf-8")
            try:
                read_fixes(fix_file)
                return False
            except RuntimeError:
                return True
        read_checks = (refused(f"επιμένω\t{' '.join(aorist1)}\t-\t-\tadd")
                       and refused(f"επιμένω\t{' '.join(aorist1)}\tεπέμεινα\tεπέμεινα\tadd")
                       and refused(f"συλλέγω\t{' '.join(rare2)}\t-\tσύλλεξε\tadd")
                       and refused("επιμένω\tactive participle past\t-\tεπιμένοντας\tadd")
                       and refused(f"προβάλλω\t{' '.join(aorist1)}\t-\tπρόβαλα\treplace")
                       and not refused(f"επιμένω\t{' '.join(aorist1)}\t-\tεπέμεινα\tadd"))

    return [
        ("synthetic #378: an `add` fills a cell its table lacks, and the lookup caption follows that cell",
         ("επέμεινα", aorist1) in cells_of(fixed, "επιμένω") and caption(fixed, "επέμεινα", "επιμένω") == aorist1),
        ("synthetic #378: a `drop` plus an `add` moves a form between cells (επέμεινα: dependent → aorist)",
         cells_of(fixed, "επιμένω") == [("επιμένω", present1), ("επιμείνω", dependent1), ("επιμείνεις", dependent2),
                                        ("επέμενα", imperfect1), ("επίμεινε", simple2), ("επέμεινα", aorist1)]),
        ("synthetic #378: an `add` to a cell with forms puts it after them (πρόβαλα, προέβαλα)",
         [f for f, t in cells_of(fixed, "προβάλλω") if t == aorist1] == ["πρόβαλα", "προέβαλα"]),
        ("synthetic #378: a `drop` plus an `add` takes a form's rare tag off (σύλλεξε)",
         cells_of(fixed, "συλλέγω") == [("συλλέγω", present1), ("σύλλεξε", simple2)]),
        ("synthetic #378: an `add` whose form its cell holds, or whose verb has no table, is stale (the build fails)",
         fixed.stale_fixes == stale_adds and set(moved + second + unrare) == fixed.fixed),
        ("synthetic #378: an `add` row with `-` as right, a wrong form, a hidden or slotless tag set is refused, "
         "and `-` as wrong is for `add` only", read_checks),
        ("synthetic #378: an `add` whose tag set no cell of the subset has is refused", unknown_refused),
        ("synthetic #378: a `keep` on a cell that an `add` fills applies after it",
         flagged(kept_after) == [("περιμένω", "περίμενε", "keep")] and not kept_after.stale_fixes
         and not unreviewed_flags(kept_after)),
        ("synthetic #378: a `keep` before the `add` that fills its cell is stale (the build fails)",
         kept_before.stale_fixes == [keep_simple] and flagged(kept_before) == [("περιμένω", "περίμενε", "keep")]
         and kept_before.fixed == {add_simple}),
        ("synthetic #378: a `keep` whose flag an `add` ends (the dependent) is stale",
         not unflagged.flags and unflagged.stale_fixes == [keep_simple]
         and unflagged.fixed == {add_simple, add_dependent}
         and not any("(keep)" in use for use in unflagged.fix_uses)),
    ]


def synthetic_aspect_checks() -> list[tuple[str, bool]]:
    """The kind `present-only` and the aspect flag of #390, on made-up pages
    shaped like πηγαίνω's, σερβίρω's and κάνω's: the tag, the form kept in
    its cell and its lookup row, the flag and its reviews, the stale rows and
    a subset cell that carries the tag."""
    def page(word, pos, forms=()):
        return json.dumps({"word": word, "pos": pos, "lang_code": "el", "senses": [{"glosses": ["a meaning"]}],
                           "forms": [{"form": f, "tags": list(t), "source": "conjugation"} for f, t in forms]},
                          ensure_ascii=False)

    def tags(*words):
        return tuple(sorted(words))

    present1 = tags("active", "first-person", "imperfective", "indicative", "present", "singular")
    present2 = tags("active", "imperfective", "indicative", "present", "second-person", "singular")
    dependent1 = tags("active", "dependent", "first-person", "indicative", "perfective", "singular")
    dependent2 = tags("active", "dependent", "indicative", "perfective", "second-person", "singular")
    passive1 = tags("first-person", "imperfective", "indicative", "passive", "present", "singular")
    passive_dependent1 = tags("dependent", "first-person", "indicative", "passive", "perfective", "singular")
    lines = [
        # πηγαίνω: πάω is a present variant and the dependent.
        page("πηγαίνω", "verb", [("πηγαίνω", present1), ("πάω", present1), ("πάω", dependent1),
                                 ("πηγαίνεις", present2), ("πας", present2), ("πας", dependent2)]),
        # σερβίρω: the dependent is σερβίρω / σερβιρίσω beside σερβιρίζω.
        page("σερβίρω", "verb", [("σερβίρω", present1), ("σερβιρίζω", present1), ("σερβίρω", dependent1),
                                 ("σερβιρίσω", dependent1)]),
        # κάνω: one form for both aspects.
        page("κάνω", "verb", [("κάνω", present1), ("κάνω", dependent1), ("κάνεις", present2), ("κάνεις", dependent2)]),
        # γράφω: the dependent is another spelling.
        page("γράφω", "verb", [("γράφω", present1), ("γράψω", dependent1)]),
        # ρέω: a passive present spelt as its dependent beside another one.
        page("ρέω", "verb", [("ρέομαι", passive1), ("ρέομαι", passive_dependent1), ("ρέγομαι", passive1)]),
    ]
    rows = [Fix("πηγαίνω", present1, "πάω", "-", PRESENT_ONLY), Fix("πηγαίνω", present2, "πας", "-", PRESENT_ONLY),
            Fix("σερβίρω", present1, "σερβίρω", "-", "keep")]
    reviewed = rows + [Fix("ρέω", passive1, "ρέομαι", "-", PRESENT_ONLY)]
    fixed = collect(lines, set(), reviewed)
    bare = collect(lines, set())
    kept_only = collect(lines, set(), [Fix("πηγαίνω", present1, "πάω", "-", "keep")])
    gone = Fix("πηγαίνω", present1, "πάτε", "-", PRESENT_ONLY)
    no_flag = Fix("γράφω", present1, "γράφω", "-", PRESENT_ONLY)
    wrong_keep = Fix("γράφω", present1, "γράφω", "-", "keep")
    stale = collect(lines, set(), [gone, no_flag, wrong_keep])
    own_tag = [json.loads(line) for line in lines[:1]]
    own_tag[0]["forms"][0]["tags"] = list(present1) + [PRESENT_ONLY]
    try:
        collect([json.dumps(entry, ensure_ascii=False) for entry in own_tag], set(), [])
        own_tag_refused = False
    except RuntimeError:
        own_tag_refused = True

    def cells_of(forms, word):
        ids = [i for i, w, _, _ in forms.lemmas if w == word]
        return [cell for i in ids for cell in forms.cells.get(i, [])]

    def caption(forms, form, word):
        lemma_id = next(i for i, w, _, _ in forms.lemmas if w == word)
        return forms.lookup.get((normalize_greek(form), lemma_id), (None, None))[1]

    def flagged(forms):
        return [(word, form, kind) for word, form, _, kind in forms.aspect_flags]

    tagged1 = tuple(sorted(set(present1) | {PRESENT_ONLY}))
    with tempfile.TemporaryDirectory() as folder:
        fix_file = Path(folder) / "fixes.tsv"
        def refused(row: str) -> bool:
            fix_file.write_text("\t".join(FIX_COLUMNS) + "\n" + row + "\n", encoding="utf-8")
            try:
                read_fixes(fix_file)
                return False
            except RuntimeError:
                return True
        read_checks = (refused(f"πηγαίνω\t{' '.join(present1)}\tπάω\tπάω\t{PRESENT_ONLY}")
                       and not refused(f"πηγαίνω\t{' '.join(present1)}\tπάω\t-\t{PRESENT_ONLY}"))

    return [
        ("synthetic #390: `present-only` tags its form in its present cell, which keeps it, and its lookup row",
         ("πάω", tagged1) in cells_of(fixed, "πηγαίνω") and ("πάω", dependent1) in cells_of(fixed, "πηγαίνω")
         and ("πηγαίνω", present1) in cells_of(fixed, "πηγαίνω") and caption(fixed, "πάω", "πηγαίνω") == tagged1
         and caption(fixed, "πηγαίνω", "πηγαίνω") == present1),
        ("synthetic #390: the flag catches a present form spelt as the dependent beside another present form, "
         "of either voice, and not a one-word verb's single form or another spelling",
         flagged(bare) == [("πηγαίνω", "πάω", None), ("πηγαίνω", "πας", None), ("ρέω", "ρέομαι", None),
                           ("σερβίρω", "σερβίρω", None)]),
        ("synthetic #390: a flag without a `present-only` or `keep` row fails the gate; with one it passes",
         len(unreviewed_aspect_flags(bare)) == 4 and not unreviewed_aspect_flags(fixed)
         and flagged(fixed) == [("πηγαίνω", "πάω", PRESENT_ONLY), ("πηγαίνω", "πας", PRESENT_ONLY),
                                ("ρέω", "ρέομαι", PRESENT_ONLY), ("σερβίρω", "σερβίρω", "keep")]),
        ("synthetic #390: a `keep` reviews an aspect flag, and changes nothing",
         cells_of(fixed, "σερβίρω") == cells_of(bare, "σερβίρω") and not fixed.stale_fixes),
        ("synthetic #390: a `keep` is no `present-only`: the cell stays untagged",
         ("πάω", present1) in cells_of(kept_only, "πηγαίνω") and not kept_only.stale_fixes),
        ("synthetic #390: a `present-only` row whose form left its cell, or whose flag does not fire, is stale; "
         "a `keep` that reviews no flag too",
         stale.stale_fixes == [gone, no_flag, wrong_keep] and not stale.fixed),
        ("synthetic #390: the tag is LibreDict's: a subset cell that carries it fails the build", own_tag_refused),
        ("synthetic #390: `-` is the right form of `present-only`", read_checks),
    ]


def synthetic_template_checks() -> list[tuple[str, bool]]:
    """The rules for Wiktionary template errors and links, on made-up pages:
    notes and ' - ' variants, misspellings, another word's table, bare
    endings, link tags."""
    def page(word, pos, forms=(), senses=({"glosses": ["a meaning"]},)):
        return json.dumps({"word": word, "pos": pos, "lang_code": "el", "senses": list(senses),
                           "forms": [{"form": f, "tags": list(t), "source": "conjugation"} for f, t in forms]},
                          ensure_ascii=False)

    def link(gloss, target, *tags):
        return {"glosses": [gloss], "form_of": [{"word": target}], "tags": ["form-of", *tags]}

    present1 = ("active", "first-person", "imperfective", "indicative", "present", "singular")
    present2 = ("active", "imperfective", "indicative", "present", "second-person", "singular")
    aorist1 = ("active", "first-person", "indicative", "past", "perfective", "singular")
    aorist2 = ("active", "indicative", "past", "perfective", "second-person", "singular")
    dependent1 = ("active", "dependent", "first-person", "indicative", "perfective", "singular")
    passive1pl = ("first-person", "imperfective", "indicative", "passive", "plural", "present")
    passive2 = ("imperfective", "indicative", "passive", "present", "second-person", "singular")
    imperative = ("active", "imperative", "perfective", "second-person", "singular")
    participle = ("participle", "present")
    nominative, genitive = ("masculine", "nominative", "singular"), ("genitive", "masculine", "singular")
    lines = [
        page("δένω", "verb", [
            ("δένω (δέω →)", present1), ("δένεις - δένες", present2),   # a note; two variants
            ("δέσε²", imperative), ("(δέσες (déses))", aorist2),         # a footnote mark; only a note
            ("δενόμαστε", passive1pl), ("δένοντας", participle)]),        # endings όμαστε, οντας
        page("πλένω", "verb", [("πλένω", present1), ("όμαστε", passive1pl)]),        # a bare ending
        page("είμαι", "verb", [("είμαι", present1), ("όντας", participle)]),         # a one-letter stem
        page("αντιδρώ", "verb", [("αντιδρώ", present1), ("αντίδρασε", imperative)]),  # ending ασε
        page("αφήνω", "verb", [("αφήνω", present1), ("άσε", imperative)]),           # begins like αφήνω
        page("τρώω", "verb", [("τρώω", present1), ("έφαγα", aorist1), ("φάω", dependent1)]),
        page("φοβάμαι", "verb", [("φοβάσαι", passive2)]),                            # no headword, its stem
        page("κρεατομηχανή", "noun", [("μηχανή", nominative), ("μηχανής", genitive)]),
        page("αισώπειος", "adj", [("ος", nominative), ("ου", genitive)]),
        page("γόνιμος", "adj", [("γόνιμος", nominative), ("γόνιμός", nominative), ("γόνιμοςου", genitive)]),
        page("δεμένο", "verb", senses=[link("masculine form of of δένω", "δένω", "error-lua-exec")]),
        page("δέσει", "verb", senses=[link("third-person singular perfective future of δένω", "δένω",
                                            "future", "perfective", "singular", "third-person")]),
        page("έδεσα", "verb", senses=[link("first-person singular simple past of δένω", "δένω",
                                            "first-person", "past", "singular")]),
        page("έδενα", "verb", senses=[link("first-person singular imperfect of δένω", "δένω",
                                            "first-person", "imperfect", "singular")]),
        page("δέστε", "verb", senses=[link("second-person plural imperfect active perfective imperative of δένω",
                                            "δένω", "imperative", "perfective", "plural", "second-person")]),
        page("δέσατε", "verb", senses=[link("second-person plural simple past of δένω", "δένω",   # the tag wins
                                             "imperfective", "plural", "second-person")]),
    ]
    forms = collect(lines, set())
    words = {i: w for i, w, _, _ in forms.lemmas}

    def cells_of(word):
        return [cell for i, w in words.items() if w == word for cell in forms.cells.get(i, [])]

    def lookup(form):
        return {words[i]: tags for (norm, i), (_, tags) in forms.lookup.items() if norm == normalize_greek(form)}

    return [
        ("synthetic: a note or footnote mark is stripped, ' - ' variants are cells of their own",
         cells_of("δένω")[:4] == [("δένω", present1), ("δένεις", present2), ("δένες", present2), ("δέσε", imperative)]
         and forms.junk["note or footnote mark stripped (kept)"] == 2
         and forms.junk["cell split into its ' - ' variants (kept)"] == 1
         and forms.junk["multi-word cell"] == 1),
        ("synthetic: two accents or a final sigma inside the word is no Greek word",
         cells_of("γόνιμος") == [("γόνιμος", nominative)] and forms.junk["misspelt cell: two accents"] == 1
         and forms.junk["misspelt cell: final sigma inside the word"] == 1
         and misspelling("εκστρατεύόμαστε") == "two accents"
         and misspelling("άφυλλοςος") == "final sigma inside the word"
         and not any(misspelling(word) for word in ("Ἀθῆναι", "ΐ", "δω", "γράφω", "ταὐτός"))),
        ("synthetic: a table without its headword or stem is dropped (another word's, bare endings)",
         not cells_of("κρεατομηχανή") and not cells_of("αισώπειος") and "κρεατομηχανή" not in lookup("μηχανή")
         and forms.junk["cell of a table declined from another word"] == 4),
        ("synthetic: a suppletive table and a table with only its stem stay",
         len(cells_of("τρώω")) == 3 and cells_of("φοβάμαι") == [("φοβάσαι", passive2)]),
        ("synthetic: a bare ending is dropped; a one-letter stem and a form that begins like its headword are not",
         cells_of("πλένω") == [("πλένω", present1)] and ("όντας", participle) in cells_of("είμαι")
         and ("άσε", imperative) in cells_of("αφήνω") and forms.junk["bare ending"] == 1),
        ("synthetic: links tagged error-* or future are dropped",
         not lookup("δεμένο") and not lookup("δέσει") and forms.junk["link tagged error-* or future"] == 2),
        ("synthetic: a link without an aspect takes its gloss's, a link with one keeps it",
         lookup("έδεσα") == {"δένω": ("first-person", "past", "perfective", "singular")}
         and lookup("έδενα") == {"δένω": ("first-person", "imperfect", "imperfective", "singular")}
         and lookup("δέστε") == {"δένω": ("imperative", "perfective", "plural", "second-person")}
         and lookup("δέσατε") == {"δένω": ("imperfective", "plural", "second-person")}
         and forms.link_aspects == 2),
    ]


def synthetic_link_checks() -> list[tuple[str, bool]]:
    """The link rules of #143, on made-up pages shaped like the real ones:
    a link page's own spelling (στυλός, βόλε) and synonym glosses."""
    def page(word, pos, forms=(), senses=({"glosses": ["a meaning"]},)):
        return json.dumps({"word": word, "pos": pos, "lang_code": "el", "senses": list(senses),
                           "forms": [{"form": f, "tags": list(t), "source": "declension"} for f, t in forms]},
                          ensure_ascii=False)

    nominative, genitive = ("nominative", "singular"), ("genitive", "singular")
    vocative = ("singular", "vocative")
    lines = [
        page("στυλό", "noun", [("στυλό", nominative), ("στυλού", genitive)]),
        page("στυλός", "noun", senses=[{"glosses": ["alternative form of στυλό (styló)"],
                                         "alt_of": [{"word": "στυλό"}], "tags": ["alt-of", "alternative"]}]),
        page("βώλος", "noun", [("βώλος", nominative), ("βώλου", genitive), ("βώλε", vocative)]),
        page("βόλος", "noun", senses=[{"glosses": ["alternative form of βώλος (vólos)"],
                                        "alt_of": [{"word": "βώλος"}], "tags": ["alt-of", "alternative"]}]),
        page("βόλε", "noun", senses=[{"glosses": ["vocative singular of βόλος (vólos)"],
                                       "form_of": [{"word": "βόλος"}], "tags": ["form-of", *vocative]}]),
        page("βώλου", "noun", senses=[{"glosses": ["genitive singular of βώλος (vólos)"],
                                        "form_of": [{"word": "βώλος"}], "tags": ["form-of", *genitive]}]),
        page("τσαγκάρης", "noun", [("τσαγκάρης", nominative), ("τσαγκάρη", genitive)]),
        page("υποδηματοποιός", "noun", [("υποδηματοποιός", nominative), ("υποδηματοποιού", genitive)],
             senses=[{"glosses": ["a formal synonym of of τσαγκάρης (tsagkáris): shoemaker, cobbler"]}]),
        page("μιλώ", "verb", senses=[{"glosses": ["a more formal variant of μιλάω (miláo)"]}]),
        page("μιλάω", "verb", [("μιλάω", ("first-person", "present", "singular"))]),
    ]
    forms = collect(lines, set())
    words = {i: w for i, w, _, _ in forms.lemmas}
    spelled = {(form, words[i]) for form, i in forms.spelled_links}

    def lookup(form):
        return {words[i] for (norm, i) in forms.lookup if norm == normalize_greek(form)}

    return [
        ("synthetic: a link page keeps its own spelling when it is no cell of its lemma's table",
         spelled == {("στυλός", "στυλό"), ("βόλε", "βώλος"), ("βόλος", "βώλος"), ("μιλώ", "μιλάω")}
         and forms.spelled_links == sorted(forms.spelled_links)),
        ("synthetic: a link page that is a cell of its lemma's table (βώλου) needs no spelling",
         "βώλος" in lookup("βώλου") and not any(form == "βώλου" for form, _ in spelled)),
        ("synthetic: a word that only folds like a link page has no spelling of its own (στύλος, βολέ)",
         "στυλό" in lookup("στύλος") and not any(form in ("στύλος", "βολέ") for form, _ in spelled)),
        ("synthetic: a synonym gloss is a meaning, not a link: υποδηματοποιός keeps its own table",
         "υποδηματοποιός" in words.values() and "τσαγκάρης" not in lookup("υποδηματοποιός")
         and len([c for i, w in words.items() if w == "υποδηματοποιός" for c in forms.cells[i]]) == 2
         and forms.junk["synonym gloss: a meaning, no link"] == 1),
        ("synthetic: a formal variant is still a link (μιλώ → μιλάω)", "μιλάω" in lookup("μιλώ")),
    ]


def self_check() -> int:
    """Build the fixture twice, compare the table hashes, check the cases."""
    lines = FIXTURE.read_text(encoding="utf-8").splitlines()
    allowlist = read_allowlist()
    runs = []
    for _ in range(2):
        conn = new_database(":memory:")
        forms = collect(lines, allowlist)
        write_tables(conn, forms, "self-check")
        runs.append((conn, forms, table_hashes(conn)))
    conn, forms, hashes = runs[0]
    assert hashes == runs[1][2], "two builds of the fixture differ"
    for table, (rows, digest) in hashes.items():
        print(f"  {table:<12} {rows:>5} rows  {digest}")

    def lemmas_of(form: str, pos: str | None = None) -> set[str]:
        rows = conn.execute("SELECT l.word, l.pos FROM form_lookup f JOIN lemma l ON l.id = f.lemma_id "
                            "WHERE f.form_norm = ?", (normalize_greek(form),))
        return {word for word, p in rows if pos is None or p == pos}

    def caption(form: str, lemma: str) -> str:
        return conn.execute("SELECT t.tags FROM form_lookup f JOIN lemma l ON l.id = f.lemma_id "
                            "JOIN tagset t ON t.id = f.tagset_id WHERE f.form_norm = ? AND l.word = ?",
                            (normalize_greek(form), lemma)).fetchone()[0]

    def cells(lemma: str, pos: str) -> list[str]:
        return [form for (form,) in conn.execute(
            "SELECT p.form FROM paradigm p JOIN lemma l ON l.id = p.lemma_id WHERE l.word = ? AND l.pos = ? "
            "ORDER BY p.ord", (lemma, pos))]

    checks = [
        ("ο is not a cell or form of καλύπτω", "ο" not in cells("καλύπτω", "verb") and "καλύπτω" not in lemmas_of("ο")),
        ("αν is not a form of διαβαίνω", "αν" not in cells("διαβαίνω", "verb") and "διαβαίνω" not in lemmas_of("αν")),
        ("όταν and είτε are not forms of σαλπάρω",
         not {"όταν", "είτε"} & set(cells("σαλπάρω", "verb")) and "σαλπάρω" not in lemmas_of("όταν") | lemmas_of("είτε")),
        ("θα does not map to έχω", "έχω" not in lemmas_of("θα")),
        ("no stoplisted form maps to a verb", not stop_violations(forms, allowlist)),
        ("δω (2 letters) is kept: δω → βλέπω", "βλέπω" in lemmas_of("δω", "verb")),
        ("κάνεις → κάνω is kept", "κάνω" in lemmas_of("κάνεις", "verb")),
        ("έγραψα, εγραψα → γράφω, aorist 1sg active",
         "γράφω" in lemmas_of("εγραψα") and caption("έγραψα", "γράφω") == "active first-person indicative past perfective singular"),
        ("no future, multi-word or non-Greek cell (γραφώ, θα γράψω, γράφ')",
         not {"γράφ'", "θα γράψω", "‑η"} & set(cells("γράφω", "verb")) and not conn.execute(
             "SELECT 1 FROM paradigm p JOIN tagset t ON t.id = p.tagset_id WHERE ' ' || t.tags || ' ' LIKE '% future %'"
         ).fetchall()),
        ("ξέρεις → ξέρω (form_of)", "ξέρω" in lemmas_of("ξέρεις", "verb")),
        ("πάω → πηγαίνω (alt_of, and a gloss link without markup)", "πηγαίνω" in lemmas_of("πάω", "verb")),
        ("gloss words map to tags, unknown words are dropped",
         gloss_tags("first-person singular dependent active") == ("active", "dependent", "first-person", "singular")
         and gloss_tags("third-person singular simple past") == ("past", "perfective", "singular", "third-person")
         and gloss_tags("accusative/vocative singular") == ("accusative", "singular", "vocative")
         and gloss_tags("a less formal variant") == ()),
        ("αγαπώ → αγαπάω (alt_of); its cell there sets the caption",
         caption("αγαπώ", "αγαπάω") == "active first-person imperfective indicative present singular"),
        ("σας does not map to the pronoun τα (template guard)", "τα" not in lemmas_of("σας") and not cells("τα", "pron")),
        ("σπιτιού → σπίτι, genitive singular", caption("σπιτιού", "σπίτι") == "genitive singular"),
        ("καλός has 24 cells", len(cells("καλός", "adj")) == 24),
        ("παρά → παράς through the allowlist", "παράς" in lemmas_of("παρά", "noun")),
        ("the data_source row", conn.execute("SELECT id, kind, license FROM data_source").fetchall()
         == [("wiktionary-ell-forms", "word_forms", "CC BY-SA 4.0")]),
        ("κάνω (κάμνω →) is κάνω's present 1sg; θυμάμαι - θυμούμαι gives both",
         caption("κάνω", "κάνω") == "active first-person imperfective indicative present singular"
         and {"θυμάμαι", "θυμούμαι"} <= set(cells("θυμάμαι", "verb"))),
        ("γόνιμος keeps no two-accent cell (γόνιμός), its comparatives stay",
         "γόνιμός" not in cells("γόνιμος", "adj") and "γονιμότερος" in cells("γόνιμος", "adj")),
        ("κρεατομηχανή (μηχανή's forms) and αισώπειος (bare endings) keep no table",
         not cells("κρεατομηχανή", "noun") and not cells("αισώπειος", "adj")
         and "κρεατομηχανή" not in lemmas_of("μηχανή") and "αισώπειος" not in lemmas_of("ου")),
        ("suppletive tables stay: βλέπω (είδα, δω), πηγαίνω (πήγα, πάω)",
         {"είδα", "δω"} <= set(cells("βλέπω", "verb")) and {"πήγα", "πάω"} <= set(cells("πηγαίνω", "verb"))),
        ("σαλπάρω and διαβαίνω keep no bare ending (όμαστε, όμουν, ηκα; ανε)",
         not {"όμαστε", "όμουν", "ηκα"} & set(cells("σαλπάρω", "verb")) and "σάλπαρα" in cells("σαλπάρω", "verb")
         and "ανε" not in cells("διαβαίνω", "verb") and "διάβηκαν" in cells("διαβαίνω", "verb")
         and "σαλπάρω" not in lemmas_of("όμαστε")),
        ("μετέθεσα → μεταθέτω takes perfective from its gloss",
         caption("μετέθεσα", "μεταθέτω") == "first-person past perfective singular"),
    ]
    checks += synthetic_checks()
    checks += synthetic_template_checks()
    checks += synthetic_imperative_checks()
    checks += synthetic_add_checks()
    checks += synthetic_aspect_checks()
    checks += synthetic_link_checks()
    failed = [name for name, ok in checks if not ok]
    for name, ok in checks:
        print(f"  {'ok  ' if ok else 'FAIL'} {name}")

    # A subset whose sha256 differs from its pin fails the step.
    real_pins = inputs.pins
    key = "Scripts/fixtures/kaikki-el-sample.jsonl"
    try:
        inputs.pins = lambda: {key: {"sha256": "0" * 64}}
        try:
            inputs.committed(key)
            failed.append("a tampered subset is refused")
            print("  FAIL a tampered subset is refused")
        except RuntimeError:
            print("  ok   a tampered subset is refused")
        inputs.pins = lambda: {key: {"sha256": inputs.sha256(FIXTURE)}}
        inputs.committed(key)
    finally:
        inputs.pins = real_pins

    if failed:
        print("FAILED: " + "; ".join(failed))
        return 1
    print("OK: forms self-check passed.")
    return 0


# ---------------------------------------------------------------------------
# Refresh: a new pinned subset from the current dump
# ---------------------------------------------------------------------------

class _HashingReader(io.RawIOBase):
    """Passes a response through, hashing and counting every byte."""

    def __init__(self, raw):
        self.raw, self.digest, self.size = raw, hashlib.sha256(), 0

    def readable(self) -> bool:
        return True

    def readinto(self, buffer) -> int:
        data = self.raw.read(len(buffer))
        buffer[:len(data)] = data
        self.digest.update(data)
        self.size += len(data)
        return len(data)


def refresh() -> int:
    """Stream the current dump and write its Greek lines, byte for byte and
    in dump order, to a new dated subset; then point inputs.json at it."""
    page = urllib.request.urlopen(DUMP_PAGE, timeout=60).read().decode("utf-8")
    found = re.search(r"enwiktionary\s+dump\s+dated\s+(\d{4})-(\d{2})-(\d{2})",
                      re.sub(r"<[^>]+>", " ", page))
    if not found:
        sys.exit(f"No dump date found on {DUMP_PAGE}")
    date = "-".join(found.groups())
    key = f"{SUBSET_PREFIX}{''.join(found.groups())}.jsonl.gz"
    target = REPO / key
    partial = target.with_name(target.name + ".part")
    target.parent.mkdir(parents=True, exist_ok=True)
    print(f"Streaming {DUMP_URL} (enwiktionary {date})")

    lines = kept = 0
    with urllib.request.urlopen(DUMP_URL, timeout=600) as resp:
        expected_size = int(resp.headers.get("Content-Length") or 0)
        hashing = _HashingReader(resp)
        with gzip.GzipFile(fileobj=io.BufferedReader(hashing, 1 << 20)) as dump, \
                open(partial, "wb") as raw_out, \
                gzip.GzipFile(filename="", mode="wb", fileobj=raw_out, mtime=0) as out:
            for line in dump:
                lines += 1
                if (b'"lang_code": "el"' in line or b'"lang_code":"el"' in line) \
                        and json.loads(line).get("lang_code") == "el":
                    out.write(line)
                    kept += 1
        while hashing.read(1 << 20):  # anything after the last gzip member
            pass
    if expected_size and hashing.size != expected_size:
        partial.unlink()
        sys.exit(f"Read {hashing.size:,} bytes, the server announced {expected_size:,}")
    os.replace(partial, target)

    pins = inputs.pins()
    for old in [k for k in pins if k.startswith(SUBSET_PREFIX)]:
        del pins[old]
        if old != key and (REPO / old).exists():
            (REPO / old).unlink()
            print(f"Removed {old}")
    pins[key] = {
        "sha256": inputs.sha256(target),
        "dump_url": DUMP_URL,
        "dump_date": date,
        "dump_bytes": hashing.size,
        "dump_sha256": hashing.digest.hexdigest(),
        "dump_lines": lines,
        "lines": kept,
    }
    inputs.write_pins(pins)
    print(f"{lines:,} lines, {kept:,} Greek; dump sha256 {hashing.digest.hexdigest()}")
    print(f"Wrote {key} ({target.stat().st_size:,} bytes, sha256 {pins[key]['sha256']})")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--self-check", action="store_true", help="Offline check on the fixture.")
    mode.add_argument("--standalone", type=Path, metavar="OUT",
                      help="Build the forms tables alone into OUT, with the QA report.")
    mode.add_argument("--refresh", action="store_true",
                      help="Stream the current dump and write a new dated subset.")
    mode.add_argument("--make-fixture", action="store_true",
                      help="Rewrite the self-check fixture from the pinned subset.")
    parser.add_argument("--headwords", type=Path,
                        help="With --standalone: the dictionary file whose Greek headwords the QA report uses "
                             "(default: the full file of build_dictionaries.py in the cache folder).")
    parser.add_argument("--cache-dir", type=Path, default=inputs.DEFAULT_CACHE_DIR,
                        help="Where the frequency list is downloaded (default: Scripts/.cache).")
    args = parser.parse_args()
    if args.self_check:
        return self_check()
    if args.refresh:
        return refresh()
    if args.make_fixture:
        return make_fixture()
    headwords = args.headwords or args.cache_dir / "dictionaries-full.sqlite"
    return standalone(args.standalone.resolve(), headwords, args.cache_dir.resolve())


if __name__ == "__main__":
    sys.exit(main())
