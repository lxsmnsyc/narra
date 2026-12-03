---
id: fmt-comment-drops-b
title: "fmt keeps comments in import clauses, before match and ternary, and between arguments"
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
  - roadmaps/selfhost/nodes/fmt-comment-drops-b/**
  - selfhost/src/tools/fmt*.nra
  - testdata/fmt/**
shared: [selfhost/tests/src/fmtcomments.nra]
reserves: []
provides: []
depends_on:
  - on: fmt-comment-drops-a
    kind: hard
    why: same fmt printer files and KNOWN_FAILURES list
---

# fmt keeps comments in import clauses, before match and ternary, and between arguments

## Goal

fmt drops these comments. Fix groups:

- G2 (11): a line comment inside an `import`, `from` or `extern` clause (`comment_import.nra 2:10 line`).
- G6 (7): a comment before a token that has no gap holder: `match`, ternary, or-pattern, `{` (`stmt_ternary.nra 2:10 block`).
- G8 (7): a line comment after a comma or between arguments, or near `else`/`else if` (`comment_else.nra 15:8 line`).

Also, from the fmt-comment-drops-a review: a lone block comment in a declaration header (`export /* c */ function f() {}`) prints after the parameters (`export function f() /* c */ {}`). Keep it before `function`, as oxfmt does, or move it above the declaration like header line comments.

fmt-comment-drops-a fixed some G2 and G8 entries already (see its outcome); work from the `KNOWN_FAILURES` list as it stands.

## Context

- Found by the `fmt-comments` suite (node test-fmt-comment-gaps). Each failing position is an entry in `KNOWN_FAILURES` in `selfhost/tests/src/fmtcomments.nra`, keyed by file, line:column, style and failure kind, with a group label. The suite prints a replay line for each.
- fmt sources: `selfhost/src/tools/fmt*.nra`. Comments follow oxfmt where it has a rule (see `selfhost/CLAUDE.md`).
- Prove first: run `NARRAC=<built narrac> sh scripts/test.sh --suite fmt-comments` with the entries of your groups removed from `KNOWN_FAILURES`; it must fail on them on the batch branch.

## Acceptance

- [ ] Every `KNOWN_FAILURES` entry of the groups above is gone, and `fmt-comments` passes (its `known-failures` case fails on stale entries, so removing them is checked).
- [ ] A `testdata/fmt` golden sample covers each group, so `fmt` suite goldens show the output.
- [ ] `fmt-stable` and the full `sh scripts/test.sh` pass.
- [ ] An entry that cannot be fixed small stays, with its reason in the outcome.
