#!/bin/sh
# Run the compiler at a base ref and the compiler of the working tree on the same
# inputs and report every input where they differ.
#
#   sh scripts/differential.sh <base-ref> [rounds]
#
# Inputs: `rounds` generated programs (default 5000, selfhost/tests/src/suites/no-panic/declaration-generator.nra)
# and every .nra file under testdata/. For each input the script compares the exit
# code, stdout and stderr of `narrac check` and, for what checks clean, `narrac emit`
# (the C code). Most generated programs have invalid types on purpose and stop at
# `check`; about one in seven checks clean and is also emitted. DIFFERENTIAL_RUN=1
# also compares `narrac run` on the testdata files that have `export function run`
# (slow: a C build each); generated programs are never run. A generated program that
# differs is shrunk and printed with its seed.
#
# Not part of test.sh: it builds a second compiler and takes minutes. Exit 0 when
# nothing differs, 1 when something does, 2 for a failed setup.
#
# Environment:
#   JOBS                  parallel processes (default: the number of CPUs)
#   SEED                  first generated seed (default 1)
#   OLD_NARRAC            use this compiler as the old one and skip building the base ref
#   NEW_NARRAC            use this compiler as the new one and skip building the tree
#   DIFFERENTIAL_RUN      1 to compare program output too
#   DIFFERENTIAL_SAMPLES  0 to skip the testdata files
set -eu

if [ $# -lt 1 ]; then
  echo "usage: sh scripts/differential.sh <base-ref> [rounds]" >&2
  exit 2
fi
base=$1
case "$base" in
  -*)
    echo "differential: the base ref must not start with -" >&2
    exit 2
    ;;
esac
rounds=${2:-5000}
seed=${SEED:-1}
root=$(cd "$(dirname "$0")/.." && pwd)
jobs=${JOBS:-$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 4)}
work=$(mktemp -d)
pids=""
cleanup() {
  for pid in $pids; do
    kill "$pid" 2>/dev/null || true
  done
  rm -rf "$work"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

absolute() {
  (cd "$(dirname "$1")" && echo "$(pwd)/$(basename "$1")")
}

if [ -n "${OLD_NARRAC:-}" ]; then
  old=$(absolute "$OLD_NARRAC")
else
  echo "differential: building the compiler at $base"
  mkdir "$work/base"
  git -C "$root" archive "$base" -- | tar -x -C "$work/base"
  sh "$work/base/selfhost/bootstrap.sh" "$work/base/out" > "$work/base-build.log" 2>&1 || {
    cat "$work/base-build.log" >&2
    echo "differential: the bootstrap of $base failed" >&2
    exit 2
  }
  old=$work/base/out/narrac
fi

if [ -n "${NEW_NARRAC:-}" ]; then
  new=$(absolute "$NEW_NARRAC")
else
  echo "differential: building the compiler of the working tree"
  sh "$root/selfhost/bootstrap.sh" "$work/tree" > "$work/tree-build.log" 2>&1 || {
    cat "$work/tree-build.log" >&2
    echo "differential: the bootstrap of the working tree failed" >&2
    exit 2
  }
  new=$work/tree/narrac
fi

echo "differential: building the generator"
mkdir -p "$work/tool/src"
cp "$root/scripts/differential/narra.toml" "$work/tool/narra.toml"
cp "$root/scripts/differential/src/main.nra" "$work/tool/src/main.nra"
cp "$root/selfhost/tests/src/suites/no-panic/declaration-generator.nra" "$work/tool/src/gendecls.nra"
if ! "$old" build -release -o "$work/differential" "$work/tool" > "$work/tool-build-old.log" 2>&1; then
  # Only a base ref from before std/test/property may fall back to the new compiler
  if grep -q 'std/test/property' "$work/tool-build-old.log"; then
    "$new" build -release -o "$work/differential" "$work/tool" > "$work/tool-build-new.log" 2>&1 || {
      cat "$work/tool-build-new.log" >&2
      echo "differential: the generator failed to build with the new compiler" >&2
      exit 2
    }
  else
    cat "$work/tool-build-old.log" >&2
    echo "differential: the generator failed to build with the old compiler" >&2
    exit 2
  fi
fi

status=0

echo "differential: $rounds generated programs on $jobs jobs"
per_job=$(( (rounds + jobs - 1) / jobs ))
job=0
while [ "$job" -lt "$jobs" ]; do
  first=$(( job * per_job ))
  count=$per_job
  if [ $(( first + count )) -gt "$rounds" ]; then
    count=$(( rounds - first ))
  fi
  if [ "$count" -gt 0 ]; then
    mkdir -p "$work/job$job"
    "$work/differential" "$old" "$new" "$work/job$job" $(( seed + first )) "$count" > "$work/job$job.log" 2>&1 &
    pids="$pids $!"
  fi
  job=$(( job + 1 ))
done
wait || true
job=0
while [ "$job" -lt "$jobs" ]; do
  if [ -f "$work/job$job.log" ]; then
    cat "$work/job$job.log"
    if ! tail -n 1 "$work/job$job.log" | grep -q ' 0 differences$'; then
      status=1
    fi
  fi
  job=$(( job + 1 ))
done

if [ "${DIFFERENTIAL_SAMPLES:-1}" = 1 ]; then
  echo "differential: the .nra files under testdata"
  cd "$root"
  find testdata -name '*.nra' | sort > "$work/samples.txt"
  xargs -P "$jobs" -n 1 sh "$root/scripts/differential/compare-file.sh" "$old" "$new" < "$work/samples.txt" > "$work/samples.log" 2>&1
  cat "$work/samples.log"
  echo "samples: $(wc -l < "$work/samples.txt" | tr -d ' ') files, $(grep -c '^DIFFERENCE' "$work/samples.log" || true) differences"
  if grep -q '^DIFFERENCE' "$work/samples.log"; then
    status=1
  fi
fi

if [ "$status" = 0 ]; then
  echo "differential: no difference"
else
  echo "differential: DIFFERENCES FOUND"
fi
exit "$status"
