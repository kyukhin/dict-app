#!/usr/bin/env python3
"""
check_repo.py
Repository checks of docs/specs/0017-ci.md ("Repository checks"): the spec index,
the status lines, relative links in the specs, the app's display name and the
pins of the files that the CI runner executes. Standard library only, under 1 s.

Usage (from anywhere):
    python3 Scripts/check_repo.py
    python3 Scripts/check_repo.py --selftest
"""

from __future__ import annotations

import argparse
import hashlib
import re
import sys
import tempfile
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
SPEC_FILE = re.compile(r"^\d{4}-[\w.-]+\.md$")
STATUS = re.compile(r"^> Status: (Draft|Approved|Implemented)\b")
INDEX_ROW = re.compile(r"^\|\s*`(\d{4}-[\w.-]+\.md)`")
PBXPROJ = "DictApp/DictApp.xcodeproj/project.pbxproj"

# sha256 of each file that the runner executes: every workflow and Scripts/ci.sh. A change to one of
# them fails the check until a reviewer reads it against "What CI never does" and updates its pin.
PINS = {
    "Scripts/ci.sh": "833a2cdba1b414205c81620a9341ae0e1587c41fe9f10b5c3fa663579512cc1b",
    ".github/workflows/ci.yml": "d9848aa2241576797db3a4d5f7665376e4bf76e2d8373f67202cd6778eb144e5",
    ".github/workflows/pages.yml": "586a897cf43e8b5240b84226b000fef6204d4f67034aeca53dd9ffb47a85d333",
}


# --- Specs -------------------------------------------------------------------------------

def check_specs(root: Path) -> list[str]:
    specs = root / "docs/specs"
    errors: list[str] = []
    readme = specs / "README.md"
    rows: dict[str, int] = {}
    if not readme.is_file():
        return ["docs/specs/README.md is missing"]
    for line in readme.read_text(encoding="utf-8").splitlines():
        match = INDEX_ROW.match(line)
        if match:
            rows[match.group(1)] = rows.get(match.group(1), 0) + 1
    files = sorted(p.name for p in specs.iterdir() if SPEC_FILE.match(p.name))
    for name in files:
        if rows.get(name, 0) != 1:
            errors.append(f"docs/specs/{name}: {rows.get(name, 0)} README index rows, expected 1")
        head = (specs / name).read_text(encoding="utf-8").splitlines()[:5]
        if not any(STATUS.match(line) for line in head):
            errors.append(f"docs/specs/{name}: no '> Status:' line (Draft, Approved or Implemented) in the first 5 lines")
    for name in rows:
        if name not in files:
            errors.append(f"docs/specs/README.md: the index row `{name}` has no file")
    for path in [readme] + [specs / n for n in files]:
        errors += check_links(root, path)
    return errors


def check_links(root: Path, path: Path) -> list[str]:
    text = path.read_text(encoding="utf-8")
    text = re.sub(r"```.*?```", "", text, flags=re.S)
    text = re.sub(r"`[^`\n]*`", "", text)
    errors = []
    targets = re.findall(r"\]\(([^)\s]+)", text)
    targets += re.findall(r"^ {0,3}\[[^\]^][^\]]*\]:[ \t]*<?([^\s>]+)", text, flags=re.M)  # reference definitions
    for target in targets:
        if re.match(r"^([a-z][a-z0-9+.-]*:|#)", target, re.I):
            continue
        local = target.split("#", 1)[0]
        if local and not (path.parent / local).exists():
            errors.append(f"{path.relative_to(root)}: the link '{target}' points to no file")
    return errors


# --- Display name ------------------------------------------------------------------------

def check_display_name(root: Path) -> list[str]:
    pbx = root / PBXPROJ
    if not pbx.is_file():
        return [f"{PBXPROJ} is missing"]
    text = pbx.read_text(encoding="utf-8")
    app = 0
    errors = []
    for block in re.findall(r"isa = XCBuildConfiguration;.*?\n\t\t\};", text, flags=re.S):
        bundle = re.search(r"PRODUCT_BUNDLE_IDENTIFIER = ([\w.]+);", block)
        if not bundle or bundle.group(1).endswith("Tests"):
            continue
        app += 1
        if "INFOPLIST_KEY_CFBundleDisplayName = LibreDict;" not in block:
            name = re.search(r"\bname = (\w+);", block)
            errors.append(f"{PBXPROJ}: the {name.group(1) if name else '?'} configuration of the app "
                          "does not set INFOPLIST_KEY_CFBundleDisplayName = LibreDict")
    if app < 2:
        errors.append(f"{PBXPROJ}: found {app} app build configurations, expected Debug and Release")
    return errors


# --- Runner files ------------------------------------------------------------------------

def runner_files(root: Path) -> list[str]:
    workflows = root / ".github/workflows"
    found = [str(p.relative_to(root)) for p in workflows.rglob("*") if p.is_file()] if workflows.is_dir() else []
    if (root / "Scripts/ci.sh").is_file():
        found.append("Scripts/ci.sh")
    return sorted(found)


def check_pins(root: Path, pins: dict[str, str]) -> list[str]:
    errors = []
    for name in sorted(set(runner_files(root)) | set(pins)):
        path = root / name
        digest = hashlib.sha256(path.read_bytes()).hexdigest() if path.is_file() else None
        if digest != pins.get(name):
            errors.append(f"{name} changed: check it against 'What CI never does' in docs/specs/0017-ci.md, "
                          "then update its pin in Scripts/check_repo.py")
    return errors


def check(root: Path, pins: dict[str, str] | None = None) -> list[str]:
    return check_specs(root) + check_display_name(root) + check_pins(root, PINS if pins is None else pins)


# --- Self-test ---------------------------------------------------------------------------

GOOD_PBX = "".join(
    f"\t\tX{n} = {{\n\t\t\tisa = XCBuildConfiguration;\n\t\t\tbuildSettings = {{\n"
    "\t\t\t\tINFOPLIST_KEY_CFBundleDisplayName = LibreDict;\n"
    f"\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.example.App;\n\t\t\t}};\n\t\t\tname = {n};\n\t\t}};\n"
    for n in ("Debug", "Release"))
WORKFLOW = ".github/workflows/ci.yml"
CI_SH = "Scripts/ci.sh"


def plant(root: Path, files: dict[str, str]) -> None:
    for name, content in files.items():
        path = root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(content, encoding="utf-8")


def baseline() -> dict[str, str]:
    return {
        "docs/specs/README.md": "| `0001-a.md`: a | Approved | #1 |\n| `0002-b.md`: b | Draft | #2 |\n",
        "docs/specs/0001-a.md": "# A\n\n> Status: Approved by x on 2026-01-01 · Epic: #1\n\n[b](0002-b.md#why)\n",
        "docs/specs/0002-b.md": "# B\n\n> Status: Draft · Epic: #2\n\n`[x](missing.md)` and [web](https://example.com)\n",
        PBXPROJ: GOOD_PBX,
        WORKFLOW: "name: CI\n",
        ".github/workflows/other.yaml": "name: Other\n",
        CI_SH: "#!/bin/bash\necho ci\n",
    }


def selftest() -> int:
    base = baseline()
    pins = {name: hashlib.sha256(base[name].encode()).hexdigest() for name in (WORKFLOW, ".github/workflows/other.yaml", CI_SH)}
    mutations: list[tuple[str, dict[str, str]]] = [
        ("a spec without an index row", {"docs/specs/0003-c.md": "# C\n\n> Status: Draft\n"}),
        ("an index row without a file", {"docs/specs/README.md": base["docs/specs/README.md"] + "| `0009-z.md`: z | Draft | #9 |\n"}),
        ("a second index row", {"docs/specs/README.md": base["docs/specs/README.md"] + "| `0001-a.md`: again | Approved | #1 |\n"}),
        ("a missing status line", {"docs/specs/0002-b.md": "# B\n\nno status\n"}),
        ("a bad status word", {"docs/specs/0002-b.md": "# B\n\n> Status: Maybe\n"}),
        ("a broken relative link", {"docs/specs/0002-b.md": "# B\n\n> Status: Draft\n\n[x](missing.md)\n"}),
        ("a reference definition to a missing file", {"docs/specs/0002-b.md": "# B\n\n> Status: Draft\n\n[x][r]\n\n[r]: missing.md#a\n"}),
        ("an angle-bracket reference definition to a missing file", {"docs/specs/0002-b.md": "# B\n\n> Status: Draft\n\n[r]: <missing.md> \"t\"\n"}),
        ("a wrong display name", {PBXPROJ: GOOD_PBX.replace("= LibreDict;", "= appdict;", 1)}),
        ("a missing display name", {PBXPROJ: GOOD_PBX.replace("\t\t\t\tINFOPLIST_KEY_CFBundleDisplayName = LibreDict;\n", "", 1)}),
        ("an unpinned .yml workflow", {".github/workflows/new.yml": "name: New\n"}),
        ("an unpinned workflow with another extension", {".github/workflows/new.txt": "name: New\n"}),
        ("a changed pinned workflow", {WORKFLOW: "name: CI\n# x\n"}),
        ("a changed pinned ci.sh", {CI_SH: "#!/bin/bash\necho ci\ncodesign -s - A\n"}),
    ]
    ref = "# B\n\n> Status: Draft\n\n[x][r]\n\n[r]: 0001-a.md#why \"t\"\n[w]: https://example.com\n"
    passes: list[tuple[str, dict[str, str]]] = [
        ("the good tree", {}), ("a file outside the runner's set", {"Scripts/other.sh": "x\n"}),
        ("valid reference definitions", {"docs/specs/0002-b.md": ref}),
        ("a reference definition in a code block", {"docs/specs/0002-b.md": "# B\n\n> Status: Draft\n\n```\n[r]: missing.md\n```\n"}),
    ]
    failed = 0
    for what, files in passes:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            plant(root, base)
            plant(root, files)
            problems = check(root, pins)
            if problems:
                failed += 1
                print(f"selftest FAIL: {what} must pass but reports", problems)
    for what, files in mutations:
        with tempfile.TemporaryDirectory() as tmp:
            case = Path(tmp)
            plant(case, base)
            plant(case, files)
            if not check(case, pins):
                failed += 1
                print(f"selftest FAIL: {what} is not found")
    for name in pins:
        with tempfile.TemporaryDirectory() as tmp:
            case = Path(tmp)
            plant(case, base)
            (case / name).unlink()
            if not check(case, pins):
                failed += 1
                print(f"selftest FAIL: a missing pinned file {name} is not found")
            plant(case, base)
            if not check(case, {k: v for k, v in pins.items() if k != name}):
                failed += 1
                print(f"selftest FAIL: the file {name} with no pin is not found")
    if failed:
        return 1
    print(f"selftest ok: {len(passes)} good trees pass and {len(mutations) + 2 * len(pins)} planted faults fail")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Repository checks of docs/specs/0017-ci.md.")
    parser.add_argument("--selftest", action="store_true", help="Plant each fault in a temp tree and expect a failure.")
    args = parser.parse_args()
    if args.selftest:
        return selftest()
    errors = check(REPO)
    for error in errors:
        print("FAIL", error)
    if errors:
        print(f"{len(errors)} problem(s)")
        return 1
    print("check_repo ok")
    return 0


if __name__ == "__main__":
    sys.exit(main())
