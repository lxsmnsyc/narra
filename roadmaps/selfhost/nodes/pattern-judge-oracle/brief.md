---
id: pattern-judge-oracle
title: "Arm trie and matrix check agree on generated matches"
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

# Arm trie and matrix check agree on generated matches

## Goal

The exhaustiveness check has two judges: the arm trie (literal, constructor, wildcard, or-pattern arms) and the matrix check. A property draws match statements both can judge and requires the same verdict (exhaustive or not, unreachable arms, missing-case text). The matrix check is the reference.
