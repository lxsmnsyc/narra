#!/bin/sh
# Try a comment in every token gap of every testdata/fmt/comment_* sample, as a
# block comment and as a line comment, and run the fmt-stable checks on the
# result (a fixed point, the tokens, the comment texts and order, the tree).
# The fmt-comments suite of scripts/test.sh tries a seeded pick of gaps; this
# tries all of them. It takes a few minutes, so test.sh does not run it.
#
#   NARRAC=out/narrac sh scripts/fmt-comments-exhaustive.sh [runner flags]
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
testdata/fmt/comment_known_limits.nra 5:13 block | for await: the head has no node for await, (, of; the comment attaches by position
testdata/fmt/comment_known_limits.nra 5:14 block | for await: the head has no node for await, (, of; the comment attaches by position
testdata/fmt/comment_known_limits.nra 5:20 block | for await: the head has no node for await, (, of; the comment attaches by position
testdata/fmt/comment_known_limits.nra 5:25 block | for await: the head has no node for await, (, of; the comment attaches by position
testdata/fmt/comment_known_limits.nra 9:18 block | block comment before is with a line comment behind the last alternative: the pattern line break differs
testdata/fmt/comment_known_limits.nra 9:21 block | block comment before is with a line comment behind the last alternative: the pattern line break differs
testdata/fmt/comment_paren_expr.nra 20:7 line | a comment after a binary operator trails the left operand, then leads the right operand
EOF
sed 's/ |.*//' "$work/known" | sort > "$work/want"

status=0
NARRA_FMT_COMMENTS_GAPS=-1 sh scripts/test.sh --suite fmt-comments --filter testdata/fmt/comment_ "$@" > "$work/out" 2>&1 || status=$?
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
