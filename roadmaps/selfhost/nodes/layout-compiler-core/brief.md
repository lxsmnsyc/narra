---
id: layout-compiler-core
title: "Move syntax, check, emit, runtime and std of the compiler"
status: active
priority: should
type: feature
story: file-layout-restructure
early: false
outline: false
milestone: layout
target:
ship: auto
land: auto
from: maintainer request, 2026-12-15
size: L
risk: medium
spike: false
hypothesis:
verify: sh scripts/test.sh && sh scripts/differential.sh main
exclusive: []
fulfilled_by:
gate: false
added: 2026-12-15
spent:
owns:
  - roadmaps/selfhost/nodes/layout-compiler-core/**
  - selfhost/src/syntax/**
  - selfhost/src/check/**
  - selfhost/src/emit/**
  - selfhost/src/runtime/**
  - selfhost/src/std/**
  - scripts/std/**
shared:
  - seed/narrac.c
  - CLAUDE.md
  - selfhost/CLAUDE.md
  - seed/README.md
  - compiler/README.md
  - selfhost/src/tools/**
  - selfhost/src/driver/**
  - selfhost/tests/src/generated.nra
reserves: []
provides: []
depends_on:
  - on: layout-map
    kind: contract
    via: file-layout
---

# Move syntax, check, emit, runtime and std of the compiler

## Goal

Apply `contracts/file-layout.md` to `selfhost/src/{syntax,check,emit,runtime,std}`. Moves with `git mv`, one commit per group with only renames and import lines, so `git log --follow` tracks each file. Update the generator (`scripts/std/generate.nra`) and the `generated` suite for moved generated files. End with a seed commit (`sh scripts/seed-update.sh`).

## Acceptance

- [ ] `sh scripts/test.sh` passes; bootstrap fixed point holds; `sh scripts/differential.sh <base>` reports no difference in diagnostics and only symbol-prefix differences in emitted C.
- [ ] No file of these groups is left at a path the map does not list.
