---
id: fmt-mutation-property
title: "Generated-input fmt and parser property suite"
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

# Generated-input fmt and parser property suite

## Goal

A suite that mutates testdata samples with `std/test/property` (byte edits, token deletes and duplicates, inserted comments, CRLF, `${`, quotes, deep nesting) and checks: `narrac parse|check|fmt` exit 0 or 1, never a signal or a hang; fmt reaches a fixed point in one pass; the tree after fmt equals the tree before (astdump), comments kept. Today `fmt-stable` and `fmt-comments` check only the corpus; the scratch fuzzer of the invariants pass (`.claude/handoff/invariants/` syntax section, `fuzz.py`) found the CRLF-template and idempotence bugs this way. Shrink to the smallest failing source and print the seed. Default rounds sized to keep `test.sh` within its 1 to 3 minutes.
