---
id: test-differential
title: "A kept differential runner: old against new compiler on generated programs"
status: active
priority: should
type: test
story: batch-28
early: false
outline: false
milestone: p4-packages
target:
ship: auto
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
added: 2026-12-02
spent:
owns:
  - roadmaps/selfhost/nodes/test-differential/**
  - scripts/differential.sh
  - scripts/differential/**
shared: [selfhost/tests/src/gendecls.nra]
reserves: []
provides: []
depends_on: 
  - on: test-check-no-panic
    kind: hard
    why: reuses its program generator (gendecls.nra)
---

# A kept differential runner: old against new compiler on generated programs

## Goal

`sh scripts/differential.sh <base-ref> [rounds]` builds narrac at the base ref and at the working tree, runs both on the same generated programs and on the testdata samples, and reports every program where the diagnostics, the emitted C or the program output differ. Batch-7's reviews did this by hand (32,538 and 4,391 inputs, wave-20 report); this keeps it.

## Context

- `roadmaps/selfhost/reviews/wave-20.md` and `CALIBRATION.md`: differential runs were the right review for analyses that gain speed by skipping work.
- Uses the generator from test-check-no-panic, extended with function bodies when that is needed to reach the checker's analyses.

## Design

- Not part of `test.sh` (it builds a second compiler). A perf or analysis node names it in its `verify`.
- Compare: exit code, diagnostics (code, place, message), the C for programs that check, and run output for programs with a `main`.
- A reported difference prints the seed and the shrunk program.

## Acceptance

- [ ] On base `HEAD~0` against itself it reports no difference over 5000 programs.
- [ ] With a planted change (a skipped check in a copy), it reports the difference and a shrunk program. Recorded in the outcome.
- [ ] `roadmaps/selfhost/CLAUDE.md` (or the nested rules file for compiler analyses) says when a node must run it.
