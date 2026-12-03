---
id: test-fmt-comment-gaps
title: "fmt-stable over comments put in every token gap"
status: active
priority: should
type: test
story: batch-28
early: false
outline: false
milestone: p4-packages
target:
ship: auto
land: auto
from:
size: M
risk: low
spike: false
hypothesis:
verify: sh scripts/test.sh
exclusive: []
fulfilled_by:
gate: false
added: 2026-12-02
spent:
owns:
  - roadmaps/selfhost/nodes/test-fmt-comment-gaps/**
  - selfhost/tests/src/fmtcomments.nra
shared: [selfhost/tests/src/fmtstable.nra, selfhost/tests/src/main.nra, selfhost/tests/src/fmtrun.nra]
reserves: []
provides: []
depends_on: []
---

# fmt-stable over comments put in every token gap

## Goal

A new suite runs the `fmt-stable` invariants on files made by putting one comment into a token gap of an existing sample. Every comment position fmt can meet is tried, so a comment that fmt moves, drops, refuses (`comment not printed`) or prints differently on a second run fails a test.

## Context

- `selfhost/tests/src/fmtstable.nra` already checks, per file: fmt is a fixed point, tokens are kept, comment texts and their attached node kind are kept (except `movingComments`), and the tree is the same. Reuse its checks; do not copy them. Move what both suites need into a shared module if it is private now.
- Issue #164 and PR #169 list the positions that failed: a comment alone in `f( )`, a line comment between a callee and `(`, and others in the PR table.
- fmt sources: `selfhost/src/tools/fmt*.nra`. Comments follow oxfmt where it has a rule.

## Design

- Inputs: the samples in `testdata/fmt` plus a seeded choice of other `testdata/*.nra` files. For each, list the token gaps from the lexer, and for each gap (all of them for small files, a seeded sample for large ones) write two variants: a `/* c */` block comment and a `// c` line comment followed by a line end.
- Skip a gap where the comment changes the meaning: inside a string or template, and line comments where a line end ends the statement. The lexer tells which.
- Check each variant with the fmt-stable invariants. A failure prints the sample, the gap (line:column) and the variant, which is the smallest input.

## Acceptance

- [ ] The suite is in `selfhost/tests` and runs in `scripts/test.sh`.
- [ ] On 836938bd (before PR #169) it fails on the #164 cases; on the branch it passes. Recorded in the outcome.
- [ ] Any new position that fails is fixed in this node when the fix is small, or gets an issue and an entry in `movingComments` with the issue number when it is not.
