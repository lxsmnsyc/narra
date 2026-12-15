---
id: if-value-nesting
title: "An if used as a value counts one nesting level, not one per else if"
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
size: S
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

# An if used as a value counts one nesting level, not one per else if

## Goal

E0048 counts real nesting since #184, except an `if` used as a value, which still counts one level per `else if`. Walk its chain the way statement `else if` is walked.
