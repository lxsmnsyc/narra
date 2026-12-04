---
id: fmt-comment-fixed-point
title: "fmt places moved comments so a second run keeps them"
status: done
priority: should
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

Also, from the fmt-comment-drops-b review, an exhaustive run (`NARRA_FMT_COMMENTS_GAPS=-1`) on its 4 new samples found failures not in `KNOWN_FAILURES` (lower bounds; the whole `testdata/fmt` exhaustive run takes over 7 minutes):

- Dropped (data loss, fix first): a comment between an `@target(...)` attribute and `extern` (`comment_import_lines.nra 9:1`, `printAttribute` in `fmt.nra`); a block comment after `as` (`4:22`); a comment before `,` on its own line (`comment_line_between_parts.nra 4:1`); a ternary then-branch comment (`comment_before_tokens.nra 6:18 line`).
- Not a fixed point (19): block comments inside `@target(...)` followed by a trailing line comment after the brace; `comment_before_tokens.nra` 6:20, 6:55, 12:11, 12:44, 12:45; `comment_line_between_parts.nra` 28:37, 29:1.
- Remaining G3, G7 and the `or_pattern_is.nra 9:39 line` entry in `KNOWN_FAILURES`.
- Nit: wrap the 108-character comment line in `printAttribute`.

Run the exhaustive mode on every `comment_*` sample before finishing and list what remains.

## Context

- Found by the `fmt-comments` suite (node test-fmt-comment-gaps). Each failing position is an entry in `KNOWN_FAILURES` in `selfhost/tests/src/fmtcomments.nra`, keyed by file, line:column, style and failure kind, with a group label. The suite prints a replay line for each.
- fmt sources: `selfhost/src/tools/fmt*.nra`. Comments follow oxfmt where it has a rule (see `selfhost/CLAUDE.md`).
- Prove first: run `NARRAC=<built narrac> sh scripts/test.sh --suite fmt-comments` with the entries of your groups removed from `KNOWN_FAILURES`; it must fail on them on the batch branch.

## Acceptance

- [ ] Every `KNOWN_FAILURES` entry of the groups above is gone, and `fmt-comments` passes (its `known-failures` case fails on stale entries, so removing them is checked).
- [ ] A `testdata/fmt` golden sample covers each group, so `fmt` suite goldens show the output.
- [ ] `fmt-stable` and the full `sh scripts/test.sh` pass.
- [ ] An entry that cannot be fixed small stays, with its reason in the outcome.
