---
id: property-std-laws
title: "Law and oracle tests for unicode, regex, digest, random and float sort"
status: todo
priority: should
type: feature
story: 
early: false
outline: true
milestone: hardening
target:
ship: auto
land: auto
from: maintainer request, 2026-12-15
size: M
risk: medium
spike: false
hypothesis:
verify: 
exclusive: []
fulfilled_by:
gate: false
added: 2026-12-15
spent:
owns: []
shared: []
reserves: []
provides: []
depends_on:
  - on: file-layout-restructure
    kind: hard
    why: "the files it edits move to new paths in the restructure"
---

# Law and oracle tests for unicode, regex, digest, random and float sort

## Goal

Unicode: normalize idempotent, NFC/NFD/NFKC/NFKD consistent, isNormalized iff unchanged, graphemes concat and count, case maps idempotent (`uni1.nra`). Regex: oracle against a naive backtracking matcher with JS semantics on random patterns, nested nullable loops excluded as the known difference (`rx2.nra`). Digest: a frozen vector table for sha256, sha1, hmac, pbkdf2, lengths 0..300, made once with Python hashlib and committed, so test runs need no Python (`dig.nra`). Random: values in range, shuffle is a permutation. Arrays.sort on f64 with NaN and -0 in the array model: sorted with NaN last, a permutation, stable. From the test-strategy audit (2026-12-15). The invariants probes of 2026-12-07 are in the untracked `.claude/handoff/invariants/std/` of the main checkout; copy what fits, keep the default 100 rounds in `test.sh`, longer runs behind an environment variable, and a `std/tests/models/map.nra`-style planted bug that the property must catch.
