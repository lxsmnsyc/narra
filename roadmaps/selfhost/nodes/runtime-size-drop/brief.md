---
id: runtime-size-drop
title: "Array sizes cannot wrap and deep arrays free without recursion"
status: done
priority: must
type: fix
story: 
early: false
outline: false
milestone: p4-packages
target:
ship: pr
land: auto
from:
size: M
risk: medium
spike: false
hypothesis:
verify: 
exclusive: []
fulfilled_by: PR #178
gate: false
added: 2026-12-06
spent:
owns:
  - roadmaps/selfhost/nodes/runtime-size-drop/**
  - selfhost/src/emit/**
  - selfhost/runtime/**
  - selfhost/src/runtime/**
shared: [seed/narrac.c, testdata/**]
reserves: []
provides: []
depends_on: []
---

# Array sizes cannot wrap and deep arrays free without recursion

## Goal

- `Arrays.filled(v, count)` allocates `sizeof(T) * count` with no overflow check: count 2^61 with 8-byte items allocates 1 byte, ASan reports a heap overflow, a release build returns a 2^61-length array over it. Every emitted size product (`_new`, `_filled`, growth, concat, join, replace, repeat-like sums) must be checked.
- Dropping `struct Tree { kids: Array<Tree> }` 300000 deep segfaults: emitted `A_Array_*_release` and `release_S_*` call each other on the C stack. Box and enum chains already use the `narra_drop` worklist. Map values likely do the same.

## Acceptance

- [ ] Every allocation size computed from a count or length is overflow-checked (`__builtin_mul_overflow`/`add_overflow`); `filled` with a wrapping count returns `None` or panics out of memory as documented, never under-allocates.
- [ ] Dropping a 1,000,000-deep tree through Array and through Map values passes with the default stack, in debug and release.
- [ ] Samples for both under `-sanitize`; seed regenerated; `sh scripts/test.sh` passes.
