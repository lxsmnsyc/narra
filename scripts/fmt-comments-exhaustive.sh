#!/bin/sh
# Try a comment in every token gap of every testdata .nra sample, as a
# block comment and as a line comment, and run the fmt-stable checks on the
# result (a fixed point, the tokens, the comment texts and order, the tree).
# The fmt-comments suite of scripts/test.sh tries every gap of the samples of
# testdata/fmt and of one other file in eight; this tries every gap of every
# file (samples over 3000 bytes or with a non-ASCII byte are skipped). Each
# file is one `narrac fmt-gaps` process, so the full run takes a few minutes.
#
#   NARRAC=out/narrac sh scripts/fmt-comments-exhaustive.sh [runner flags]
#
# NARRA_FMT_COMMENTS_STRIDE=N tries one file in N instead of all of them (a
# quicker partial run); the samples of testdata/fmt are always all tried.
#
# The gaps in KNOWN below are the ones fmt still gets wrong, each with the
# reason. The script passes when exactly those gaps fail. It fails, and lists
# them, when another gap fails (a new bug) or when a known gap passes (remove its
# line from KNOWN).
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# sample line:column style | reason
cat > "$work/known" << 'EOF'
EOF
sed 's/ |.*//' "$work/known" | sort > "$work/want"

status=0
NARRA_FMT_COMMENTS_STRIDE="${NARRA_FMT_COMMENTS_STRIDE:-1}" sh scripts/test.sh --suite fmt-comments "$@" > "$work/out" 2>&1 || status=$?
cat "$work/out"

# A failing gap is a line `sample line:column style kind` (the later ones of a file are indented).
grep -E '^ *testdata/.* [0-9]+:[0-9]+ (block|line) ' "$work/out" | awk '{print $1, $2, $3}' | sort -u > "$work/got"

if [ "$status" -ne 0 ] && [ ! -s "$work/got" ]; then
  echo "fmt-comments-exhaustive: the run failed without a failing gap; see the output above" >&2
  exit 1
fi

new=$(comm -13 "$work/want" "$work/got")
fixed=$(comm -23 "$work/want" "$work/got")
if [ -n "$new" ]; then
  echo "fmt-comments-exhaustive: new failing gaps:" >&2
  echo "$new" >&2
fi
if [ -n "$fixed" ]; then
  echo "fmt-comments-exhaustive: known gaps that now pass (remove them from KNOWN in this script):" >&2
  echo "$fixed" >&2
fi
if [ -n "$new" ] || [ -n "$fixed" ]; then
  exit 1
fi
echo "fmt-comments-exhaustive: PASS, $(wc -l < "$work/want" | tr -d ' ') known gaps fail, no other"
