---
id: batch-29
title: "Batch 29: std/test/property, property-based testing"
status: active
priority: should
type: story
story: 
early: false
outline: false
milestone: p4-packages
target:
ship: pr
land: auto
from:
size: M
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
  - roadmaps/selfhost/nodes/batch-29/**
shared: []
reserves: []
provides: []
depends_on: []
---

# Batch 29: std/test/property, property-based testing

## Goal

Maintainer, 2026-12-04: "we need one" (a property-based testing API). Batch-28 wrote the same seed, rounds, shrink and replay loop five times (`gendecls.nra` and `nopanic.nra`, four `std/tests/models` programs, `fmt-comments`, `fix-oracle`). This batch adds `std/test/property` (contract `contracts/std-property.md`) and moves the generator-and-shrink users onto it, deleting their hand-written shrinkers.

The branch `feat/batch-29` starts from `feat/batch-28` at 0d83d780 (PR #170, not merged yet). Rebase onto `main` after #170 merges. Worktree `../narra-batch-29`.

## Children

- std-property
- property-list-shrink
- property-adopt-models
- property-adopt-gendecls

## Acceptance

- [ ] Every child is done.
- [ ] `sh scripts/test.sh` passes, and its time does not grow.
- [ ] No hand-written shrinker is left in `std/tests/models` or `selfhost/tests/src/gendecls.nra`.
- [ ] `fmt-comments` and `fix-oracle` are left as they are: neither generates values to shrink (one samples gaps, the other runs every fix), so `std/test/property` does not fit them. Record that in the wave report.
