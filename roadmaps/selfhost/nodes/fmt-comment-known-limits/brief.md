---
id: fmt-comment-known-limits
title: "fmt keeps the last 7 comment positions in place on a second run"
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
verify: sh scripts/fmt-comments-exhaustive.sh
exclusive: []
fulfilled_by: PR #176
gate: false
added: 2026-12-05
spent:
owns:
  - roadmaps/selfhost/nodes/fmt-comment-known-limits/**
  - selfhost/src/tools/fmt*.nra
  - testdata/fmt/comment_known_limits*
  - testdata/fmt/comment_for_await_head*
  - testdata/fmt/comment_is_pattern*
  - testdata/fmt/comment_operator_shapes*
shared: [selfhost/src/syntax/trivia.nra, selfhost/src/syntax/parser.nra, scripts/fmt-comments-exhaustive.sh]
reserves: []
provides: []
depends_on: []
---

# fmt keeps the last 7 comment positions in place on a second run

## Goal

After PR #174, `scripts/fmt-comments-exhaustive.sh` lists 7 known gaps where fmt keeps the comment but a second run moves it. Make each a fixed point and remove it from the script's KNOWN list:

- `comment_known_limits.nra` 5:13, 5:14, 5:20, 5:25 (block): a block comment in the head of `for await`. The head has no node for `await`, `(` or `of`, so the comment attaches by position. Likely fix: record those token positions in the AST or attach to the nearest head part.
- `comment_known_limits.nra` 9:18, 9:21 (block): a block comment before `is` with a line comment behind the last alternative. The pattern is on its own line on the first run and on the same line on the second.
- `comment_paren_expr.nra` 20:7 (line): a line comment after a binary operator at the end of a line trails the left operand on the first run and leads the right operand on the second. Attachment must know the token before the comment is a binary operator.

## Context

- Outcome of fmt-comment-fixed-point (PR #174) and the reasons in the KNOWN list of `scripts/fmt-comments-exhaustive.sh`.
- Follow oxfmt where it has a rule. Code without comments must format as before.
- Done when the exhaustive script passes with an empty KNOWN list.
