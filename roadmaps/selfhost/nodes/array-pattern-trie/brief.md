---
id: array-pattern-trie
title: "Array patterns in the arm trie"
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
  - on: pattern-judge-oracle
    kind: hard
    why: "the oracle proves the new judge agrees"
---

# Array patterns in the arm trie

## Goal

Array-pattern match tables still use the matrix check (3000 arms 0.6 to 0.9 s). Extend the arm trie of `check/patterns.nra` to array patterns (fixed length and rest), keeping verdicts identical (pattern-judge-oracle checks it).
