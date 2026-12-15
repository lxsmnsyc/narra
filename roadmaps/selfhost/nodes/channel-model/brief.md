---
id: channel-model
title: "Model test for std/channel"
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

# Model test for std/channel

## Goal

A model test in `std/tests/models/` for single-thread channel operations (send, receive, tryReceive, close, buffered capacity) against a FIFO array model, with a planted bug the property must catch. Interleavings across threads stay out of scope.
