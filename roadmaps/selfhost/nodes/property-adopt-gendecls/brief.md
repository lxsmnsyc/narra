---
id: property-adopt-gendecls
title: "nopanic and the differential runner on std/test/property"
status: active
priority: should
type: refactor
story: batch-29
early: false
outline: false
milestone: p4-packages
target:
ship: auto
land: auto
from:
size: M
risk: medium
spike: false
hypothesis:
verify: sh scripts/test.sh
exclusive: []
fulfilled_by:
gate: false
added: 2026-12-04
spent:
owns:
  - roadmaps/selfhost/nodes/property-adopt-gendecls/**
  - selfhost/tests/src/gendecls.nra
  - selfhost/tests/src/nopanic.nra
  - scripts/differential/**
  - scripts/differential.sh
shared: [compiler/README.md]
reserves: []
provides: []
depends_on:
  - on: std-property
    kind: contract
    via: std-property
---

# nopanic and the differential runner on std/test/property

## Goal

`selfhost/tests/src/gendecls.nra` builds a `GenProgram` from a `Random` and shrinks it with `shrinkProgram`, a structural shrinker of about 150 lines. Rewrite the generator as a `Property.Draw` generator and use `Property.search` in `nopanic` and in `scripts/differential/src/main.nra`, so shrinking comes from the tape. Delete `shrinkProgram` and its helpers.

## Context

- Read the outcomes of `test-check-no-panic` and `test-differential` and `contracts/std-property.md`.
- nopanic's shrink keeps the crash signature (exit code, and the raising place for a panic) so a shrink does not slide to another crash. Keep that: the property is "not this crash signature" for the signature of the first failure, through a `search` on the failing seed, or a second search with that predicate.
- `scripts/differential.sh` copies `gendecls.nra` into a scratch package; it now needs `std/test/property` only, which every package has.
- Proof: `nopanic` must still fail on f5f7fda1 (before #165) and print a shrunk program no larger than today's. Build the base as the earlier outcomes describe.

## Acceptance

- [ ] `shrinkProgram` and its helpers are gone.
- [ ] `nopanic` fails on f5f7fda1 with shrunk programs and passes on the branch; `sh scripts/differential.sh HEAD 200` reports no difference and a planted `emit` change is still caught and shrunk.
- [ ] `sh scripts/test.sh` passes.
