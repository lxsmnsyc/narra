---
id: nopanic-expressions
title: "nopanic generator draws expressions and nesting"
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

# nopanic generator draws expressions and nesting

## Goal

`selfhost/tests/src/gendecls.nra` draws declarations only, so the deep-input crashes (nesting, long chains) were found outside the suite. Add expression, statement and pattern generators with a nesting draw that reaches past E0048's limit and long `+`/`||`/`else if`/member chains, so `nopanic` and `differential.sh` cover them. Keep the mean program size and runtime of the suite near today's.
