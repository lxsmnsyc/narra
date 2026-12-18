#!/usr/bin/env python3
"""Check the path table of contracts/file-layout.md against `git ls-files`.

Run from anywhere inside the repository:

    python3 roadmaps/selfhost/nodes/layout-map/check-map.py

It reads every table row of the "### Path map" section, of the form

    | `old/path.nra` | `new/path.nra` | note |

and checks, for the folders selfhost/src, selfhost/tests/src, scripts and
packages/*/src:

- every tracked file of those folders has exactly one row;
- every row names a tracked file of those folders;
- no two rows have the same new path;
- a new path stays in the folder group of its old path (src, tests/src,
  scripts, packages/<name>/src), is kebab-case and ends in the old extension.
"""
import collections
import os
import re
import subprocess
import sys

ROW = re.compile(r"^\| `([^`]+)` \| `([^`]+)` \|")
KEBAB = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")


def repository_root():
    return subprocess.check_output(["git", "rev-parse", "--show-toplevel"], text=True).strip()


def in_scope(path):
    if path.startswith("selfhost/src/") or path.startswith("selfhost/tests/src/") or path.startswith("scripts/"):
        return True
    return re.match(r"^packages/[^/]+/src/", path) is not None


def group_of(path):
    if path.startswith("selfhost/src/"):
        return "selfhost/src/"
    if path.startswith("selfhost/tests/src/"):
        return "selfhost/tests/src/"
    if path.startswith("scripts/"):
        return "scripts/"
    return re.match(r"^(packages/[^/]+/src/)", path).group(1)


def main():
    root = repository_root()
    contract = os.path.join(root, "roadmaps/selfhost/contracts/file-layout.md")
    tracked = [
        line
        for line in subprocess.check_output(["git", "ls-files"], cwd=root, text=True).split("\n")
        if line and in_scope(line)
    ]
    rows = []
    with open(contract) as handle:
        inside = False
        for line in handle:
            if line.startswith("### "):
                inside = line.strip() == "### Path map"
                continue
            if not inside:
                continue
            match = ROW.match(line)
            if match:
                rows.append((match.group(1), match.group(2)))

    problems = []
    olds = collections.Counter(old for old, _ in rows)
    news = collections.defaultdict(list)
    for old, new in rows:
        news[new].append(old)

    for old, count in olds.items():
        if count > 1:
            problems.append("old path listed %d times: %s" % (count, old))
    tracked_set = set(tracked)
    for path in tracked:
        if path not in olds:
            problems.append("tracked file missing from the table: %s" % path)
    for old, new in rows:
        if old not in tracked_set:
            problems.append("row names an untracked or out-of-scope file: %s" % old)
            continue
        if group_of(old) != group_of(new) if in_scope(new) else True:
            problems.append("new path leaves the folder group of %s: %s" % (old, new))
        if os.path.splitext(old)[1] != os.path.splitext(new)[1]:
            problems.append("extension changes: %s -> %s" % (old, new))
        # kebab-case check on the part below the group folder
        if old.endswith(".nra") and in_scope(new):
            below = new[len(group_of(new)):]
            for part in below[: -len(".nra")].split("/"):
                if not KEBAB.match(part):
                    problems.append("not kebab-case (%s): %s" % (part, new))
    for new, sources in news.items():
        if len(sources) > 1:
            problems.append("two old paths map to %s: %s" % (new, ", ".join(sources)))

    per_group = collections.Counter(group_of(old) for old, _ in rows if old in tracked_set)
    for group in sorted(per_group):
        print("%-28s %d files" % (group, per_group[group]))
    print("rows %d, tracked in scope %d" % (len(rows), len(tracked)))
    if problems:
        for problem in problems:
            print("FAIL", problem)
        return 1
    print("OK")
    return 0


sys.exit(main())
