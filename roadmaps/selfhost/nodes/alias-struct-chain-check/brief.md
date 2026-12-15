---
id: alias-struct-chain-check
title: "Linear checking of alias chains and chained struct types"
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

# Linear checking of alias chains and chained struct types

## Goal

Type alias chains and chained struct types are superlinear (20000 structs about 95 s to build). Profile which pass (resolve, layout, emit order) and make it linear.
