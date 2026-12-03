---
id: fmt-comment-drops-a
title: "fmt keeps comments after declaration keywords, inside parentheses and in empty function types"
status: active
priority: should
type: fix
story: batch-28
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
  - roadmaps/selfhost/nodes/fmt-comment-drops-a/**
  - selfhost/src/tools/fmt*.nra
  - testdata/fmt/**
shared: [selfhost/tests/src/fmtcomments.nra]
reserves: []
provides: []
depends_on: []
---

# fmt keeps comments after declaration keywords, inside parentheses and in empty function types

## Goal

fmt drops these comments or prints output that does not parse. Fix groups:

- G1 (14): a line comment after the `function`, `test` or `export` keyword is dropped, or printed as `function // c` so the output does not parse. Print it where it parses (before the declaration, or after the name), following oxfmt.
- G4 (17): a comment inside parentheses is dropped (`comment_paren_binary.nra 5:3 block`, `paren_conditional`, `paren_expr`).
- G5 (4): a comment in an empty function-type parameter list, `(/* c */) => int`: the #164 fix for empty call arguments, not applied to types.

## Context

- Found by the `fmt-comments` suite (node test-fmt-comment-gaps). Each failing position is an entry in `KNOWN_FAILURES` in `selfhost/tests/src/fmtcomments.nra`, keyed by file, line:column, style and failure kind, with a group label. The suite prints a replay line for each.
- fmt sources: `selfhost/src/tools/fmt*.nra`. Comments follow oxfmt where it has a rule (see `selfhost/CLAUDE.md`).
- Prove first: run `NARRAC=<built narrac> sh scripts/test.sh --suite fmt-comments` with the entries of your groups removed from `KNOWN_FAILURES`; it must fail on them on the batch branch.

## Acceptance

- [ ] Every `KNOWN_FAILURES` entry of the groups above is gone, and `fmt-comments` passes (its `known-failures` case fails on stale entries, so removing them is checked).
- [ ] A `testdata/fmt` golden sample covers each group, so `fmt` suite goldens show the output.
- [ ] `fmt-stable` and the full `sh scripts/test.sh` pass.
- [ ] An entry that cannot be fixed small stays, with its reason in the outcome.
