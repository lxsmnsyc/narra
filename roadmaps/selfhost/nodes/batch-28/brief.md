---
id: batch-28
title: "Batch 28: generated inputs for the compiler's own invariants"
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
added: 2026-12-02
spent:
owns:
  - roadmaps/selfhost/nodes/batch-28/**
shared: []
reserves: []
provides: []
depends_on: []
---

# Batch 28: generated inputs for the compiler's own invariants

## Goal

Maintainer, 2026-12-02: issues #164, #165 and #166 (fixed in PRs #169, #168, #167) were found only by hand-made mutations of inputs, not by `scripts/test.sh`. The suites already state the right invariants (`fmt-stable`: fmt is a fixed point and keeps tokens, comments and tree; `habits`: a fix leaves a file that checks clean), but they run them only on fixed files. This batch feeds generated and mutated inputs to those invariants, adds a no-panic invariant for the checker, and keeps a differential runner for compiler changes.

Every generator is seeded (`std/random`), prints the seed and the smallest failing input it found, and runs a bounded number of rounds in `test.sh` (target: the whole batch adds under 60 s to a full run on 8 jobs). An environment variable raises the rounds for a long local run.

The branch `feat/batch-28` starts from `main` at 2a16a160. Worktree `../narra-batch-28`, local only until the story pull request opens.

## Children

- test-fmt-comment-gaps
- test-apply-fix-oracle
- test-check-no-panic
- test-differential
- test-std-models
- fmt-comment-drops-a
- fmt-comment-drops-b

## Acceptance

- [ ] Every child is done.
- [ ] `sh scripts/test.sh` passes on the branch, and its time grows by under 60 s.
- [ ] Each new check, run on the commit before its fix PR, fails on the issue it targets: #164 for test-fmt-comment-gaps, #166 for test-apply-fix-oracle, #165 for test-check-no-panic. Record the run in each outcome.
