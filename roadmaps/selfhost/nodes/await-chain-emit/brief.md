---
id: await-chain-emit
title: "Linear emit for chains with an await in every link"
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

# Linear emit for chains with an await in every link

## Goal

A chain with an `await` in every link is quadratic in emit (8000 links 3.4 s). chain-iteration (#184) made other chains linear; find why the async path is not and make it linear, or bound it with a coded error. Measure before and after.
