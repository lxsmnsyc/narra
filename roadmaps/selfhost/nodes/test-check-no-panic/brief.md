---
id: test-check-no-panic
title: "Generated declarations never make narrac check panic"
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
risk: medium
spike: false
hypothesis:
verify: sh scripts/test.sh
exclusive: []
fulfilled_by:
gate: false
added: 2026-12-02
spent:
owns:
  - roadmaps/selfhost/nodes/test-check-no-panic/**
  - selfhost/tests/src/nopanic.nra
  - selfhost/tests/src/gendecls.nra
shared: [selfhost/tests/src/main.nra]
reserves: []
provides: []
depends_on: []
---

# Generated declarations never make narrac check panic

## Goal

A seeded generator writes small programs of declarations and uses, and `narrac check` on each must end with exit 0 or 1 and diagnostics, never a panic, a segfault or a timeout. A failure is shrunk to a small program before it is reported.

## Context

- Issue #165 and PR #168: `derives Shape` panicked on a lowercase struct name, on unknown names inside generics (`Option<Option<u32>>`), and segfaulted on a recursive type with one field that lacks Shape.
- The checker is `selfhost/src/check/`; derives are in `deriveshape.nra` and `traits.nra`. Derives that generate code (Shape and the others in SPEC.md) are the first target, because generated text goes through the parser a second time.
- `selfhost/tests/src/panics.nra` holds the current panic checks; read it for how a crash is told apart from an error exit.

## Design

- Generator (`gendecls.nra`): structs and enums with names of either case, fields of every builtin type, nested generics to depth 3, `Option`, `Array`, `Map`, `Box`, recursion through each, every `derives` list, and a use of each derived API. Types are made both valid and invalid on purpose.
- Shrinking: drop declarations, then fields, then generic depth, while the crash stays.
- Time limit per program; a hang counts as a failure.
- Rounds in `test.sh` bounded by the batch budget; env var for more.

## Acceptance

- [ ] The suite runs in `scripts/test.sh`.
- [ ] On 836938bd (before PR #168) it finds the #165 crashes within the default rounds; on the branch it passes. Recorded in the outcome.
- [ ] Each new crash it finds is fixed here when small, or filed as an issue and listed with that number in a known-failures list.
