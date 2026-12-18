#!/bin/sh
# Regenerate seed/narrac.c from the current source of selfhost/.
# It runs the bootstrap from the current seed. When the fixed point holds, the stage 2 C
# becomes the new seed, under a fixed header.
# On an unchanged tree the seed stays byte-identical.
# Usage: sh scripts/seed-update.sh [--output path]
# With --output, the seed is written to that path instead of seed/narrac.c. The release workflow
# uses it to publish the seed as a release asset.
# Exit codes: 0 seed written (or already current); 1 the bootstrap failed, the seed is untouched; 2 bad usage.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
target="$root/seed/narrac.c"
case "$#" in
  0) ;;
  2)
    if [ "$1" != "--output" ]; then
      echo "usage: sh scripts/seed-update.sh [--output path]" >&2
      exit 2
    fi
    target=$2
    ;;
  *)
    echo "usage: sh scripts/seed-update.sh [--output path]" >&2
    exit 2
    ;;
esac
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

sh "$root/selfhost/bootstrap.sh" "$work/out"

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
