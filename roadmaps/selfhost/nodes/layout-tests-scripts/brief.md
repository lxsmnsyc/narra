---
id: layout-tests-scripts
title: "Move the test runner and scripts"
status: active
priority: should
type: feature
story: file-layout-restructure
early: false
outline: false
milestone: layout
target:
ship: commit
land: auto
from: maintainer request, 2026-12-15
size: M
risk: low
spike: false
hypothesis:
verify: sh scripts/test.sh
exclusive: []
fulfilled_by:
gate: false
added: 2026-12-15
spent:
owns:
  - roadmaps/selfhost/nodes/layout-tests-scripts/**
  - selfhost/tests/**
  - scripts/**
shared:
  - seed/narrac.c
  - CLAUDE.md
  - selfhost/CLAUDE.md
  - seed/README.md
  - compiler/README.md
reserves: []
provides: []
depends_on:
  - on: layout-compiler-tools
    kind: hard
    why: "tests import compiler modules by path; one moving tree at a time"
---

# Move the test runner and scripts

## Goal

Apply `contracts/file-layout.md` to `selfhost/tests/src` (suites by feature: `fmt/`, `deps/`, `std/`...) and `scripts/` (the `differential` package included). Update `registry.nra` imports, `scripts/test.sh`, `CLAUDE.md` command lines and any doc that names these files.

## Acceptance

- [ ] `sh scripts/test.sh` passes with the same case count as before the move (state both counts in the outcome).
