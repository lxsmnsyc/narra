---
id: import-aliases-compiler
title: "Lowercase import aliases in the compiler and test runner"
status: todo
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
  - roadmaps/selfhost/nodes/import-aliases-compiler/**
  - selfhost/src/**
  - selfhost/tests/src/**
shared:
  - seed/narrac.c
reserves: []
provides: []
depends_on:
  - on: layout-tests-scripts
    kind: hard
    why: "rewrites the same import lines after the last move"
---

# Lowercase import aliases in the compiler and test runner

## Goal

Rewrite every namespace import in `selfhost/src` and `selfhost/tests/src` to the alias rule of `contracts/file-layout.md` (`import * as regex from "std/regex"`), and every use site. Rename clashing locals as the contract says. Mechanical: write the rewrite as a script in the node folder, run it, review the clashes by hand. End with a seed commit.

## Acceptance

- [ ] The type-name alias hint suggests the alias of the contract table (`byteStrings`, not `bytess`).
- [ ] No PascalCase namespace alias left in these folders (`grep -rE 'import \* as [A-Z]'` is empty).
- [ ] `sh scripts/test.sh` passes; fixed point; differential reports no difference.
