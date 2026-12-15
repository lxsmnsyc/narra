#!/bin/sh
# The build on Cloudflare Pages. The code samples get their hovers from narrac, which the site
# compiles once from the C seed of the repository (the seed is current, so no bootstrap stages are
# needed). Without a C compiler the site still builds, with plain highlighted samples.
set -eu

out=${TMPDIR:-/tmp}/narra-site-narrac
if command -v cc >/dev/null 2>&1 && cc -O2 -DNARRA_RELEASE -std=c11 -w -o "$out" ../seed/narrac.c -lm; then
  export NARRAC="$out"
else
  echo "pages-build: no narrac, the samples build without hovers"
fi
pnpm build
