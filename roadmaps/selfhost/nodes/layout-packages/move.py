#!/usr/bin/env python3
# Applies the path map of contracts/file-layout.md to packages/<name>/src.
#
#   python3 roadmaps/selfhost/nodes/layout-packages/move.py move <package>
#     git mv every row of the package whose path changes, rewrites each quoted import
#     specifier "<package>/<old>" in tracked .nra files, and sets the manifest entry
#     to check/main.run.
#   python3 roadmaps/selfhost/nodes/layout-packages/move.py refs
#     lists the old file names still named in tracked files outside roadmaps/ and seed/.
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(subprocess.check_output(["git", "rev-parse", "--show-toplevel"], text=True).strip())
CONTRACT = ROOT / "roadmaps/selfhost/contracts/file-layout.md"
ROW = re.compile(r"^\| `(packages/([a-z]+)/src/[^`]+)\.nra` \| `(packages/[^`]+)\.nra` \|")


def read_rows(package=None):
    rows = []
    for line in CONTRACT.read_text().splitlines():
        match = ROW.match(line)
        if match and match.group(1) != match.group(3) and package in (None, match.group(2)):
            rows.append((match.group(2), match.group(1), match.group(3)))
    return rows


def module_name(package, path):
    return package + "/" + path[len(f"packages/{package}/src/"):]


def tracked():
    output = subprocess.check_output(["git", "ls-files", "-z"], cwd=ROOT, text=True)
    return [name for name in output.split("\0") if name]


def move_package(package):
    rows = read_rows(package)
    for _, old, new in rows:
        (ROOT / new).parent.mkdir(parents=True, exist_ok=True)
        subprocess.check_call(["git", "mv", f"{old}.nra", f"{new}.nra"], cwd=ROOT)
    replacements = [
        (f'"{module_name(package, old)}"', f'"{module_name(package, new)}"') for _, old, new in rows
    ]
    changed = 0
    for name in tracked():
        if not name.endswith(".nra"):
            continue
        path = ROOT / name
        text = path.read_text()
        new_text = text
        for old, new in replacements:
            new_text = new_text.replace(old, new)
        if new_text != text:
            path.write_text(new_text)
            changed += 1
    manifest = ROOT / f"packages/{package}/narra.toml"
    text = manifest.read_text()
    manifest.write_text(text.replace('entry = "checks.run"', 'entry = "check/main.run"'))
    print(f"{package}: {len(rows)} files moved, imports rewritten in {changed} files")


def list_refs():
    for package, old, new in read_rows():
        base = old.rsplit("/", 1)[1]
        pattern = re.compile(r"(?<![A-Za-z0-9_/-])" + re.escape(base) + r"\.nra\b|" + re.escape(module_name(package, old)) + r"(?![A-Za-z0-9_-])")
        for name in tracked():
            if name.startswith(("roadmaps/", "seed/")) or name.endswith(".nra"):
                continue
            try:
                text = (ROOT / name).read_text()
            except (UnicodeDecodeError, OSError):
                continue
            for number, line in enumerate(text.splitlines(), 1):
                if pattern.search(line):
                    print(f"{base} -> {new[len('packages/'):]}\t{name}:{number}")


if __name__ == "__main__":
    if sys.argv[1] == "move":
        move_package(sys.argv[2])
    else:
        list_refs()
