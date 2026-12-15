---
id: box-call-chain-cc
title: "Owned box call chains are quadratic in the C compiler"
status: todo
priority: should
type: fix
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

# Owned box call chains are quadratic in the C compiler

## Goal

Long chains of calls on owned boxes make the emitted C quadratic for the C compiler (same on main before #184). Find the emitted shape that costs (nested temporaries, drop scopes) with a diagnose step, then emit a flat form. Measure clang -O0 and -O2 before and after.
