---
id: deep-input-limits
title: "Deep or long source gives a coded error, not a compiler crash"
status: active
priority: must
type: fix
story: 
early: false
outline: false
milestone: p4-packages
target:
ship: pr
land: auto
from:
size: M
risk: medium
spike: false
hypothesis:
verify: 
exclusive: []
fulfilled_by:
gate: false
added: 2026-12-06
spent:
owns:
  - roadmaps/selfhost/nodes/deep-input-limits/**
  - testdata/errors/nesting_*
  - testdata/errors/match_*
shared: [selfhost/src/syntax/parser.nra, selfhost/src/check/**, selfhost/src/tools/fmt*.nra, selfhost/src/driver/diagnostics.nra, docs/reference/errors.md, seed/narrac.c]
reserves: []
provides: []
depends_on: []
---

# Deep or long source gives a coded error, not a compiler crash

## Goal

The parser, fmt and checker recurse once per nesting level with no limit. They segfault (exit 139, no message) on about 5000 nested parens/brackets/`if` blocks, 3000 nested calls, a 6000-term `1+1+...` chain, 10000 `||` or `else if`. The LSP reads the same source. A flat chain also parses in quadratic time (40000 terms: 14 s parse, 18 s fmt). Exhaustiveness checking is exponential on wildcard-heavy tuple matches (22 bool columns: seconds; 30: over 60 s).

## Acceptance

- [ ] A nesting limit in the parser gives a coded diagnostic ("nested too deeply") well before the stack runs out, in every build (debug and sanitize included); checker and fmt never see deeper trees.
- [ ] Flat binary chains and `else if` chains are parsed, checked, formatted and emitted without recursion per element (or with a limit that gives a coded error), and in linear time: 40000 terms well under a second.
- [ ] Exhaustiveness checking has a work budget that gives a coded error, or an algorithm that keeps the 30-column case under a second.
- [ ] Repros from the invariants report (`deep/*`, `p5/*`, `ex/bool*`, `ce/deep_paren_20000.nra`, `ce/b40.nra`) become error or pass samples.
- [ ] Seed regenerated; `sh scripts/test.sh` passes.
