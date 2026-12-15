---
id: args-utf8-boundary
title: "Program arguments are valid text at the boundary"
status: done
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
fulfilled_by: "PR #180: run args go through the Env.get repair"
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

# Program arguments are valid text at the boundary

## Goal

Invariants finding #2 (2026-12-07): the `args` of `run` keep raw bytes, while `Env.get` repairs invalid UTF-8 to U+FFFD and std (regex, Str.length) assumes valid text; regex `.` on arg `\xf0` panicked in `Str.byteAt`. First check whether `std-edge-fixes` (#180) already fixed it. If not, fix at the boundary (repair like `Env.get`, or a type that holds raw bytes) so the bad state cannot reach std, plus one example test.
