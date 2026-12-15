#!/bin/sh
# Decide what a push to main does for the release workflow.
#   sh scripts/release-mode.sh <narrac>
# Run it at the workspace root, which must be a git checkout with its tags fetched.
# Prints `mode=version` when .changeset/ holds a changeset (any .md but README.md), `mode=publish`
# when a member's version has no git tag, otherwise `mode=none`. In every case it prints
# `compiler-version=<version>`, empty unless the compiler's tag v<version> is one of the new tags.
# When GITHUB_OUTPUT is set, the lines are appended to that file too.
# Pending changesets win over an untagged version: the version pull request goes first.
set -eu
narrac=${1:-}
[ -n "$narrac" ] || {
  echo "usage: sh scripts/release-mode.sh <narrac>" >&2
  exit 2
}

mode=none
compiler_version=
for file in .changeset/*.md; do
  [ -f "$file" ] || continue
  [ "$file" = .changeset/README.md ] && continue
  mode=version
done

if [ "$mode" = none ]; then
  planned=$("$narrac" changeset tag --dry-run)
  case "$planned" in
    *"would create tag "*)
      mode=publish
      # The compiler's tag has no member name in front: v<version>
      compiler_version=$(printf '%s\n' "$planned" | sed -n 's/^would create tag v\([0-9][^/]*\)$/\1/p')
      ;;
  esac
fi

emit() {
  echo "$1"
  if [ -n "${GITHUB_OUTPUT:-}" ]; then
    echo "$1" >> "$GITHUB_OUTPUT"
  fi
}
emit "mode=$mode"
emit "compiler-version=$compiler_version"
