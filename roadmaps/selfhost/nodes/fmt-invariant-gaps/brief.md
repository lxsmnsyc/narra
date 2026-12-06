---
id: fmt-invariant-gaps
title: "fmt keeps program meaning and every comment position on a second run"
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
verify: sh scripts/fmt-comments-exhaustive.sh
exclusive: []
fulfilled_by:
gate: false
added: 2026-12-06
spent:
owns:
  - roadmaps/selfhost/nodes/fmt-invariant-gaps/**
  - selfhost/src/tools/fmt*.nra
  - testdata/fmt/**
  - scripts/fmt-comments-exhaustive.sh
shared: [selfhost/src/syntax/trivia.nra, selfhost/src/syntax/parser.nra, selfhost/src/syntax/lexer.nra, seed/narrac.c]
reserves: []
provides: []
depends_on: []
---

# fmt keeps program meaning and every comment position on a second run

## Goal

The invariants pass of 2026-12-06 broke two fmt promises that v0.3.2 was released as keeping:

- fmt changes program output: CRLF inside template literal text becomes LF (`x\r\ny` prints `x\ny` after fmt; `\r\r\n` loses one `\r`).
- fmt is not idempotent for comments in positions the `comment_*` samples do not cover: after `uses`/`derives`, after `e:` in named arguments and map values, inside generic arguments, after `):` of a result type, `let x: //` types, `implement w for //`, call chains, member access `Arrays.//C\nlength`, a block comment before `:` of a ternary (crosses a token). 37 such gaps in 90 testdata files.

The exhaustive check only samples `testdata/fmt/comment_*`, which is why #176 looked complete. Fix the check first so it covers every token gap of every testdata sample, then fix the whole class.

## Acceptance

- [ ] Template literal text (and any string literal) is printed byte for byte; a CRLF sample proves output before and after fmt is the same.
- [ ] `scripts/fmt-comments-exhaustive.sh` places comments in every token gap of every `.nra` in testdata (not only `comment_*`), with an empty KNOWN list, and passes.
- [ ] Every repro in the invariants report (`ce/*_comment.nra`, `nonidem_*`, `member_comment`, `gap_ternary_parens`, `len.nra`, `cr_template.nra`) has a sample in testdata/fmt.
- [ ] Seed regenerated; `sh scripts/test.sh` passes.
