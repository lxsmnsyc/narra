#!/usr/bin/env python3
# Applies the path map of contracts/file-layout.md to selfhost/src/{syntax,check,emit,runtime,std}.
#
#   python3 roadmaps/selfhost/nodes/layout-compiler-core/move.py move <group>
#     git mv every row of the group whose path changes, then rewrites every
#     import specifier "narrac/<group>/<old>" in tracked .nra files.
#   python3 roadmaps/selfhost/nodes/layout-compiler-core/move.py refs
#     rewrites the references that are not import lines: module names
#     narrac/<group>/<old> in comments and the full paths
#     selfhost/src/<group>/<old>.nra, in tracked files outside roadmaps/ and seed/.
#   python3 roadmaps/selfhost/nodes/layout-compiler-core/move.py bare
#     lists the bare file names <old>.nra still named in tracked files.
import re
import subprocess
import sys
from pathlib import Path

GROUPS = ["syntax", "check", "emit", "runtime", "std"]
ROOT = Path(subprocess.check_output(["git", "rev-parse", "--show-toplevel"], text=True).strip())
CONTRACT = ROOT / "roadmaps/selfhost/contracts/file-layout.md"
ROW = re.compile(r"^\| `(selfhost/src/([a-z]+)/[^`]+)\.nra` \| `(selfhost/src/[^`]+)\.nra` \|")


def read_rows():
    rows = []
    for line in CONTRACT.read_text().splitlines():
        match = ROW.match(line)
        if match and match.group(2) in GROUPS and match.group(1) != match.group(3):
            rows.append((match.group(2), match.group(1), match.group(3)))
    return rows


def module_name(path):
    # selfhost/src/check/exprs -> narrac/check/exprs
    return "narrac/" + path[len("selfhost/src/"):]


def tracked(*patterns):
    output = subprocess.check_output(["git", "ls-files", "-z", *patterns], cwd=ROOT, text=True)
    return [name for name in output.split("\0") if name]


def rewrite(files, replacements):
    changed = 0
    for name in files:
        path = ROOT / name
        if not path.is_file():
            continue
        try:
            text = path.read_text()
        except UnicodeDecodeError:
            continue
        new_text = text
        for pattern, replacement in replacements:
            new_text = pattern.sub(replacement, new_text)
        if new_text != text:
            path.write_text(new_text)
            changed += 1
    return changed


def move_group(group):
    rows = [row for row in read_rows() if row[0] == group]
    for _, old, new in rows:
        (ROOT / new).parent.mkdir(parents=True, exist_ok=True)
        subprocess.check_call(["git", "mv", f"{old}.nra", f"{new}.nra"], cwd=ROOT)
    # Import specifiers only: the whole quoted module name, so a prefix never matches.
    replacements = [
        (re.compile(re.escape(f'"{module_name(old)}"')), f'"{module_name(new)}"')
        for _, old, new in rows
    ]
    changed = rewrite(tracked("*.nra"), replacements)
    print(f"{group}: {len(rows)} files moved, imports rewritten in {changed} files")


def rewrite_references():
    rows = read_rows()
    replacements = []
    for _, old, new in rows:
        # A module name or a full path, not followed by more name characters.
        replacements.append((re.compile(re.escape(module_name(old)) + r"(?![A-Za-z0-9_/-])"), module_name(new)))
        replacements.append((re.compile(re.escape(f"{old}.nra")), f"{new}.nra"))
    files = [
        name
        for name in tracked()
        # Generated files are rewritten by their generator, not here.
        if not name.startswith(("roadmaps/", "seed/", "selfhost/src/runtime/", "selfhost/src/std/source/"))
        and not name.endswith((".c", ".h"))
    ]
    changed = rewrite(files, replacements)
    print(f"references rewritten in {changed} files")


def bare_patterns():
    patterns = []
    for _, old, new in read_rows():
        base = old.rsplit("/", 1)[1]
        pattern = re.compile(r"(?<![A-Za-z0-9_/-])" + re.escape(base) + r"\.nra\b")
        patterns.append((base, pattern, new[len("selfhost/src/"):] + ".nra"))
    return patterns


def list_bare_names():
    patterns = bare_patterns()
    for name in tracked():
        if name.startswith(("roadmaps/", "seed/")):
            continue
        try:
            text = (ROOT / name).read_text()
        except (UnicodeDecodeError, OSError):
            continue
        for number, line in enumerate(text.splitlines(), 1):
            for base, pattern, new in patterns:
                if pattern.search(line):
                    print(f"{base}.nra -> {new}\t{name}:{number}")


def rewrite_bare_names():
    # A bare file name becomes its path in selfhost/src (check/body/expressions.nra).
    # Not in the C runtime and its generated text (that would change emitted C), nor in
    # the CLAUDE.md files, whose sentences are edited by hand.
    replacements = [(pattern, new) for _, pattern, new in bare_patterns()]
    files = [
        name
        for name in tracked()
        if not name.startswith(("roadmaps/", "seed/", "selfhost/runtime/", "selfhost/src/runtime/", "selfhost/src/std/source/"))
        and not name.endswith(("CLAUDE.md", ".c", ".h"))
    ]
    changed = rewrite(files, replacements)
    print(f"bare names rewritten in {changed} files")


if __name__ == "__main__":
    command = sys.argv[1]
    if command == "move":
        move_group(sys.argv[2])
    elif command == "refs":
        rewrite_references()
    elif command == "bare":
        list_bare_names()
    elif command == "bare-apply":
        rewrite_bare_names()
    else:
        sys.exit(f"unknown command {command}")
