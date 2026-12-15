---
id: differential-in-tests
title: "Run a small differential check in test.sh and CI"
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

# Run a small differential check in test.sh and CI

## Goal

`scripts/differential.sh` is an oracle against the previous compiler, but only roadmap nodes run it by hand. Run a short version (fixed count, base `origin/main` or the merge base) in `scripts/test.sh` or the check workflow, so every PR gets it. Keep the added time under 30 s.
