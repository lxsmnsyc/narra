#!/bin/sh
# Print the section of one version from a CHANGELOG.md written by `narrac changeset version`.
#   sh scripts/release/changelog-section.sh <changelog> <version>
#   sh scripts/release/changelog-section.sh --member <name> <version>
# The section is the lines under the heading `## <version>`, up to the next `## ` heading, without
# the heading and without blank lines around it. With --member, the changelog is the tracked
# CHANGELOG.md outside testdata/ whose first line is `# <name>`. Run it at the workspace root. It fails, and prints
# why on stderr, when the changelog, the member or the version section is missing or empty.
set -eu
usage() {
  echo "usage: sh scripts/release/changelog-section.sh [--member <name>] <changelog|version> [<version>]" >&2
  exit 2
}

if [ "${1:-}" = --member ]; then
  [ $# -eq 3 ] || usage
  name=$2
  version=$3
  changelog=
  for candidate in $(git ls-files '*CHANGELOG.md' ':!:testdata/**'); do
    if [ "$(head -n 1 "$candidate")" = "# $name" ]; then
      changelog=$candidate
      break
    fi
  done
  [ -n "$changelog" ] || {
    echo "no CHANGELOG.md starts with '# $name'" >&2
    exit 1
  }
else
  [ $# -eq 2 ] || usage
  changelog=$1
  version=$2
fi

[ -f "$changelog" ] || {
  echo "missing changelog: $changelog" >&2
  exit 1
}

section=$(awk -v heading="## $version" '
  $0 == heading { inside = 1; next }
  inside && /^## / { exit }
  inside { lines[++count] = $0 }
  END {
    first = 1
    while (first <= count && lines[first] == "") first++
    last = count
    while (last >= first && lines[last] == "") last--
    for (index_ = first; index_ <= last; index_++) print lines[index_]
  }
' "$changelog")

[ -n "$section" ] || {
  echo "no section '## $version' with notes in $changelog" >&2
  exit 1
}
printf '%s\n' "$section"
