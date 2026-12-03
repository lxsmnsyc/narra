---
id: fmt-comment-fixed-point
title: "fmt places moved comments so a second run keeps them"
status: todo
priority: could
type: fix
story: 
early: false
outline: false
milestone: p4-packages
target:
ship: auto
land: auto
from:
size: M
risk: medium
spike: false
hypothesis:
verify: sh scripts/test.sh
exclusive: []
fulfilled_by:
gate: false
added: 2026-12-03
spent:
owns:
  - roadmaps/selfhost/nodes/fmt-comment-fixed-point/**
  - selfhost/src/tools/fmt*.nra
  - testdata/fmt/**
shared: [selfhost/tests/src/fmtcomments.nra]
reserves: []
provides: []
depends_on:
  - on: fmt-comment-drops-b
    kind: hard
    why: same fmt printer files and KNOWN_FAILURES list
---

# fmt places moved comments so a second run keeps them

## Goal

fmt keeps these comments but moves them, so the output is not a fixed point or the order changes. Fix groups:

- G3 (29): a line comment moves to the end of a header line (`for`, `uses`, return type, call) on the first run and moves again on the second (`generator_bound_nested.nra 8:35 line`). One shared fix in trailing-comment hoisting is expected.
- G7 (6): a block comment moves across punctuation (`a/* c */[`, `int/* c */>>`).

## Context

- Found by the `fmt-comments` suite (node test-fmt-comment-gaps). Each failing position is an entry in `KNOWN_FAILURES` in `selfhost/tests/src/fmtcomments.nra`, keyed by file, line:column, style and failure kind, with a group label. The suite prints a replay line for each.
- fmt sources: `selfhost/src/tools/fmt*.nra`. Comments follow oxfmt where it has a rule (see `selfhost/CLAUDE.md`).
- Prove first: run `NARRAC=<built narrac> sh scripts/test.sh --suite fmt-comments` with the entries of your groups removed from `KNOWN_FAILURES`; it must fail on them on the batch branch.

## Acceptance

- [ ] Every `KNOWN_FAILURES` entry of the groups above is gone, and `fmt-comments` passes (its `known-failures` case fails on stale entries, so removing them is checked).
- [ ] A `testdata/fmt` golden sample covers each group, so `fmt` suite goldens show the output.
- [ ] `fmt-stable` and the full `sh scripts/test.sh` pass.
- [ ] An entry that cannot be fixed small stays, with its reason in the outcome.
