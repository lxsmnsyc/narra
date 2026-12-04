#!/bin/sh
# Try a comment in every token gap of every testdata/fmt/comment_* sample, as a
# block comment and as a line comment, and run the fmt-stable checks on the
# result (a fixed point, the tokens, the comment texts and order, the tree).
# The fmt-comments suite of scripts/test.sh tries a seeded pick of gaps; this
# tries all of them. It takes several minutes, so test.sh does not run it.
#
#   NARRAC=out/narrac sh scripts/fmt-comments-exhaustive.sh [runner flags]
#
# Every failing gap is listed as `sample line:column style kind`. The run ends
# with `test.sh: PASS` when no gap fails.
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
NARRA_FMT_COMMENTS_GAPS=-1 sh scripts/test.sh --suite fmt-comments --filter testdata/fmt/comment_ "$@"
