#!/bin/sh
# Regenerate seed/narrac.c from the current source of selfhost/.
# It runs the bootstrap from the current seed. When the fixed point holds, the stage 2 C
# becomes the new seed, under a fixed header.
# On an unchanged tree the seed stays byte-identical.
# Usage: sh scripts/seed-update.sh [--output path] [--stage2 file]
# With --output, the seed is written to that path instead of seed/narrac.c. The release workflow
# uses it to publish the seed as a release asset.
# With --stage2, the bootstrap is skipped and the given stage 2 C (out/stage2.c of a bootstrap
# run of this commit) becomes the seed, so the release workflow does not bootstrap twice.
# Exit codes: 0 seed written (or already current); 1 the bootstrap failed, the seed is untouched; 2 bad usage.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
target="$root/seed/narrac.c"
stage2=
while [ "$#" -gt 0 ]; do
  case "$1" in
    --output | --stage2)
      if [ "$#" -lt 2 ]; then
        echo "usage: sh scripts/seed-update.sh [--output path] [--stage2 file]" >&2
        exit 2
      fi
      if [ "$1" = --output ]; then target=$2; else stage2=$2; fi
      shift 2
      ;;
    *)
      echo "usage: sh scripts/seed-update.sh [--output path] [--stage2 file]" >&2
      exit 2
      ;;
  esac
done
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

if [ -n "$stage2" ]; then
  mkdir "$work/out"
  cp "$stage2" "$work/out/stage2.c"
else
  sh "$root/selfhost/bootstrap.sh" "$work/out"
fi

{
  cat <<HEADER
/*
 * seed/narrac.c: generated, never edit by hand.
 * It is the C that the self-hosted compiler (selfhost/) emits for itself.
 * Source: selfhost/ in the same commit.
 * Made by: sh scripts/seed-update.sh
 * Build it with: cc -O2 -DNARRA_RELEASE -std=c11 -w -o narrac seed/narrac.c -lm
 * Read seed/README.md before changing how it is made.
 */
HEADER
  cat "$work/out/stage2.c"
} > "$work/narrac.c"

if cmp -s "$work/narrac.c" "$target"; then
  echo "seed unchanged"
else
  cp "$work/narrac.c" "$target"
  echo "seed updated: $target"
fi
