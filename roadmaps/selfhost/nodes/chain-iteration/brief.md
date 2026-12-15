---
id: chain-iteration
title: "Walk long chains in a loop, so chains leave the nesting limit"
status: done
priority: should
type: fix
story:
early: false
outline: false
milestone:
target:
ship: auto
land: auto
from: deep-input-limits
size: L
risk: medium
spike: false
hypothesis:
verify: sh scripts/test.sh && sh scripts/differential.sh main
exclusive: []
fulfilled_by:
gate: false
added: 2026-12-06
spent:
owns:
  - roadmaps/selfhost/nodes/chain-iteration/**
shared: []
reserves: []
provides: []
depends_on:
  - on: deep-input-limits
    kind: hard
    why: "builds on the nesting limit E0048"
---

# Walk long chains in a loop, so chains leave the nesting limit

## Goal

Binary and logical chains (`a + b + ...`, `a || b || ...`), `else if` chains, and call and member chains of any length pass `check`, `fmt` and `build`. Only real nesting counts toward E0048.

## Context

deep-input-limits (PR #182) counts a chain link as one unit against a limit of 1600, so a chain of more than about 1600 links gives E0048. On main, those chains built up to about 3900 links before the stack overflowed. Generated code, such as dispatch tables, long concatenations and long `||` tests, can be longer.

About 30 walkers recurse over `BinaryExpr`, `CallExpr`, `FieldExpr` and `else if`: in the checker (effects, closures, shared writes and results, operands, contracts), the emitter, trivia, query and audit. Only `fmt` already handles a flat chain in a loop. deep-input-limits/outcome.md lists the shapes and the measured crash depths.

## Acceptance

- 100000-term `+`, `||` and `&&` chains and 100000-branch `else if` chains pass `check`, `fmt` and `build -sanitize`, in time linear in the chain length.
- The E0048 message and `docs/reference/errors.md` count only nesting.
- `scripts/differential.sh main` reports no difference.
