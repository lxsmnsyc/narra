---
id: test-std-models
title: "Model-based tests for std collections"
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
  - roadmaps/selfhost/nodes/test-std-models/**
  - std/tests/models/**
shared: []
reserves: []
provides: []
depends_on: []
---

# Model-based tests for std collections

## Goal

Random sequences of operations on `Map`, `Set`, arrays (`std/array` and the `ext__array` methods) and `std/string` builders run against the std type and against a simple model built from an array of pairs or values, and every result and the final contents must match.

## Context

- The std sources are in `std/src`. Find how std tests run today (`selfhost/tests/src/stdtests.nra`) and add to that, not a new runner.
- `std/random` gives the seeded generator.

## Design

- One model per type: the simplest code that is obviously right (linear search, copy on every change).
- Operations: every public mutating and reading function of the type, including removal during growth, clear, and the edge sizes around capacity changes.
- A mismatch prints the seed and the shortest failing operation list (shrink by dropping operations).

## Acceptance

- [ ] Runs in `scripts/test.sh` under the sanitizer build like other std tests.
- [ ] A planted bug (off by one in a copy of `Map` removal) is caught. Recorded in the outcome.
