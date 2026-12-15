#!/bin/sh
# Decide what a push to main does for the release workflow.
#   sh scripts/release-mode.sh <narrac>
# Run it at the workspace root, which must be a git checkout with its tags fetched.
# Prints `mode=publish` when a member's version has no git tag, else `mode=version` when
# .changeset/ holds a changeset (any .md but README.md), otherwise `mode=none`. In every case it
# prints `compiler-version=<version>`, empty unless the compiler's tag v<version> is one of the new
# tags. When GITHUB_OUTPUT is set, the lines are appended to that file too.
# An untagged version wins over pending changesets, so no version is left untagged: the run of a
# merged version pull request may have been dropped by the concurrency group, and a later push
# must still publish it.
set -eu
narrac=${1:-}
[ -n "$narrac" ] || {
  echo "usage: sh scripts/release-mode.sh <narrac>" >&2
  exit 2
}

mode=none
compiler_version=

planned=$("$narrac" changeset tag --dry-run)
case "$planned" in
  *"would create tag "*)
    mode=publish
    # The compiler's tag has no member name in front: v<version>
    compiler_version=$(printf '%s\n' "$planned" | sed -n 's/^would create tag v\([0-9][^/]*\)$/\1/p')
    ;;
esac

if [ "$mode" = none ]; then
  for file in .changeset/*.md; do
    [ -f "$file" ] || continue
    [ "$file" = .changeset/README.md ] && continue
    mode=version
  done
fi

emit() {
  echo "$1"
  if [ -n "${GITHUB_OUTPUT:-}" ]; then
    echo "$1" >> "$GITHUB_OUTPUT"
  fi
}
emit "mode=$mode"
emit "compiler-version=$compiler_version"
