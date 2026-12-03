#!/bin/sh
# Compare two compilers on one .nra file: exit code, stdout and stderr of
# `check`, of `emit` when the file checks, and of `run` when DIFFERENTIAL_RUN=1
# and the file has `export function run` (the entry). Prints one DIFFERENCE line per
# command that differs.
#   sh compare-file.sh OLD_NARRAC NEW_NARRAC FILE
set -u

old=$1
new=$2
file=$3
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT

last_code=0

compare() {
  command=$1
  shift
  "$old" "$command" "$@" > "$scratch/old.out" 2> "$scratch/old.err" < /dev/null
  old_code=$?
  "$new" "$command" "$@" > "$scratch/new.out" 2> "$scratch/new.err" < /dev/null
  new_code=$?
  last_code=$old_code
  if [ "$old_code" != "$new_code" ]; then
    echo "DIFFERENCE $file: $command exit code $old_code (old) against $new_code (new)"
    return
  fi
  if ! cmp -s "$scratch/old.out" "$scratch/new.out"; then
    echo "DIFFERENCE $file: $command stdout differs"
    diff "$scratch/old.out" "$scratch/new.out" | head -6
    return
  fi
  if ! cmp -s "$scratch/old.err" "$scratch/new.err"; then
    echo "DIFFERENCE $file: $command diagnostics differ"
    diff "$scratch/old.err" "$scratch/new.err" | head -6
  fi
}

compare check "$file"
if [ "$last_code" = 0 ]; then
  compare emit "$file"
  if [ "${DIFFERENTIAL_RUN:-0}" = 1 ] && grep -q '^export function run' "$file"; then
    compare run "$file"
  fi
fi
exit 0
