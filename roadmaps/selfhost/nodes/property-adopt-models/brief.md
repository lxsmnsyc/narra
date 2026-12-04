---
id: property-adopt-models
title: "std model tests on std/test/property"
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
size: S
risk: low
spike: false
hypothesis:
verify: sh scripts/test.sh
exclusive: []
fulfilled_by:
gate: false
added: 2026-12-04
spent:
owns:
  - roadmaps/selfhost/nodes/property-adopt-models/**
  - std/tests/models/**
shared: [selfhost/tests/src/stdtests.nra]
reserves: []
provides: []
depends_on:
  - on: std-property
    kind: contract
    via: std-property
  - on: property-list-shrink
    kind: hard
    why: flat operation lists need list lengths that reach maxLength
---

# std model tests on std/test/property

## Goal

The four programs in `std/tests/models` (array, map, set, string) each carry a copy of the same harness: seed and rounds from env vars, a shrinker that drops operations, a replay line. Move them onto `std/test/property`: an operation list is a `Property.list` of drawn operations, and `Property.search` finds and shrinks a failure. Delete the copied harness.

## Context

- Read `roadmaps/selfhost/nodes/test-std-models/outcome.md` for how the models, the plant (`NARRA_MODEL_PLANT=1`) and the replay line work, and `contracts/std-property.md` for the API.
- Keep the env vars `NARRA_MODEL_SEED` and `NARRA_MODEL_ROUNDS`, or switch to `NARRA_PROPERTY_*` and update `stdtests.nra` and `compiler/README.md` to match. Pick one and say which in the outcome.
- The planted Map bug must still be caught and shrunk to three operations or fewer.

## Acceptance

- [ ] No shrinker or seed loop is left in `std/tests/models`.
- [ ] The models pass; the planted bug is caught and shrunk.
- [ ] `sh scripts/test.sh` passes.
