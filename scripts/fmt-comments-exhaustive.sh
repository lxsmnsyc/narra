#!/bin/sh
# Put a comment in the token gaps of every .nra file of the repository, as a
# block comment and as a line comment, and run the fmt-stable checks on each
# result (a fixed point, the tokens, the comment texts and order, the tree).
# `narrac fmt-gaps` does one file in one process: every gap, and the gap after
# the last token (with and without the final line end).
#
# Files: every .nra under testdata, and every tracked .nra elsewhere (selfhost,
# std, packages, examples, scripts). A file under testdata gets every gap. Any
# other file gets every gap when that fits SECONDS_PER_FILE of CPU, else the
# first GAPS gaps' worth of variants at a fixed stride (every k-th gap, k =
# ceil(gaps / GAPS)). One variant costs about 0.022 s * (bytes / 9700) ^ 1.4
# (measured), which is why a large file cannot get every gap in a reasonable time.
# The totals list the strided files. A file that does not parse has no gaps and
# is counted apart.
#
#   NARRAC=out/narrac sh scripts/fmt-comments-exhaustive.sh
#
# JOBS sets how many files run at once (default 8), SECONDS_PER_FILE the budget
# of a file outside testdata (default 12). FILES names a file with the paths to
# run instead of all of them. The script fails when any variant fails.
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"

narrac="${NARRAC:-out/narrac}"
jobs="${JOBS:-8}"
seconds_per_file="${SECONDS_PER_FILE:-12}"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/out"

if [ -n "${FILES:-}" ]; then
  cp "$FILES" "$work/files"
else
  {
    find testdata -type f -name '*.nra'
    git ls-files '*.nra' | grep -v '^testdata/' || true
  } | sort -u > "$work/files"
fi

# One file: the report, stderr (with the CPU seconds) and the size go to $work/out/<number>.
cat > "$work/one.sh" << 'SCRIPT'
#!/bin/sh
number="$1"
shift
file="$*"
out="$WORK/out/$number"
bytes=$(wc -c < "$file" | tr -d ' ')
echo "$(echo "$file" | tr ' ' '_') $bytes" > "$out.name"
limit=""
case "$file" in
  testdata/*) ;;
  *) limit="--limit $(awk -v bytes="$bytes" -v seconds="$SECONDS_PER_FILE" 'BEGIN { c = 0.022 * (bytes / 9700) ^ 1.4; g = int(seconds / (2 * c)); if (g < 20) g = 20; print g }')" ;;
esac
# shellcheck disable=SC2086
/usr/bin/time -p "$NARRAC" fmt-gaps $limit "$file" > "$out.report" 2> "$out.err" || true
SCRIPT

export WORK="$work" NARRAC="$narrac" SECONDS_PER_FILE="$seconds_per_file"
start=$(date +%s)
awk '{print NR, $0}' "$work/files" | xargs -P "$jobs" -L 1 sh "$work/one.sh"
end=$(date +%s)

# One row per file: name, bytes, cpu seconds, then the summary line or a marker.
for name in "$work"/out/*.name; do
  base="${name%.name}"
  set -- $(cat "$name")
  file="$1"
  bytes="$2"
  cpu=$(awk '/^(user|sys) /{t += $2} END{printf "%.2f", t}' "$base.err")
  summary=$(grep '^gaps ' "$base.report" || true)
  if [ -n "$summary" ]; then
    echo "$file $bytes $cpu $summary"
  elif grep -q 'does not \(lex\|parse\)' "$base.err"; then
    echo "$file $bytes $cpu unparsed"
  else
    echo "$file $bytes $cpu crashed"
  fi
done > "$work/table"

# Columns of a summary row: 4 gaps, 5 G, 6 swept, 7 S, 8 stride, 9 K, 10 variants,
# 11 V, 12 skipped, 13 S, 14 (block, 15 B, 16 line, 17 L), 18 failed, 19 F.
awk '
  $4 == "unparsed" { unparsed++; cpu += $3; next }
  $4 == "crashed" { crashed++; cpu += $3; next }
  {
    files++; cpu += $3
    gaps += $5; swept += $7; variants += $11; skipped += $13; failed += $19
    if ($9 > 1) { strided++; untried += $5 - $7 }
  }
  END {
    printf "files %d (unparsed %d, crashed %d)\n", files, unparsed, crashed
    printf "gaps %d, swept %d (%d files strided, %d gaps not tried)\n", gaps, swept, strided, untried
    printf "variants %d, skipped %d, checked %d, failed %d\n", variants, skipped, variants - skipped, failed
    printf "cpu %.0f s\n", cpu
  }' "$work/table"
echo "wall $((end - start)) s with $jobs jobs"
echo "strided files:"
awk '$4 == "gaps" && $9 > 1 {print "  " $1 ", " $2 " bytes, " $5 " gaps, stride " $9}' "$work/table"
echo "unparsed files:"
awk '$4 == "unparsed" {print "  " $1}' "$work/table"

if grep -q ' crashed$' "$work/table"; then
  echo "fmt-comments-exhaustive: a run crashed:" >&2
  awk '$4 == "crashed" {print $1}' "$work/table" >&2
  exit 1
fi
failed=$(awk '$4 == "gaps" {n += $19} END {print n + 0}' "$work/table")
if [ "$failed" -ne 0 ]; then
  echo "fmt-comments-exhaustive: $failed failing variants:" >&2
  for report in "$work"/out/*.report; do
    if grep -q 'failed [1-9]' "$report"; then
      cat "${report%.report}.name" >&2
      cat "$report" >&2
    fi
  done
  exit 1
fi
echo "fmt-comments-exhaustive: PASS"
