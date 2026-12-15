---
id: fmt-sweep-gaps
title: "fmt comment sweep: strided files, two comments, comments in strings"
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
  - on: fmt-mutation-property
    kind: hard
    why: "shares the mutation and shrink code"
---

# fmt comment sweep: strided files, two comments, comments in strings

## Goal

Gaps left in the fmt comment checks: the sweep skips files over 20000 bytes and strides the rest; it never puts two comments in one file; it does not try comment-like text inside strings and templates. Cover each (sampled for large files) and fix what they find.
