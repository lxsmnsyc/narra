---
id: property-list-shrink
title: "std/test/property: list lengths that reach maxLength, and shrinking by whole items"
status: active
priority: should
type: fix
story: batch-29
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
added: 2026-12-04
spent:
owns:
  - roadmaps/selfhost/nodes/property-list-shrink/**
  - std/src/test__property.nra
  - std/tests/property*.nra
  - docs/guide/10-effects-and-testing.md
shared: [selfhost/src/std/stdlib.nra, scripts/std/generate.nra, docs/reference/std/README.md]
reserves: []
provides: []
depends_on:
  - on: std-property
    kind: hard
    why: changes its list generator and shrinker
---

# std/test/property: list lengths that reach maxLength, and shrinking by whole items

## Goal

The property-adopt-models review (2026-12-04) found two faults in `std/test/property`:

1. `list` stops with chance 1 in 10 per item, so lists average about 9 items whatever `maxLength` is. The std model tests had to nest lists ("bursts") to reach a few hundred operations, and still average 81 against 350 before.
2. Shrinking stops at local minima on nested or long lists: a Set plant that needs 2 operations (`add(7)`, `remove(7)`) shrinks to 9 (seven `add(0)` first), also with `maxShrinks` 20000.

Fix both without changing the Interface of `contracts/std-property.md`:

- Lengths: draw each list's lengths so they spread over the whole `0..maxLength` range, averaging about `maxLength / 2`, while keeping one "continue?" choice per item so deleting an item's choices still removes the item. Record the rule in the contract's Behavior (the orchestrator edits the contract; write the line in your outcome).
- Shrinking: the `Draw` records where each list item's choices start and end. The shrinker first tries deleting whole items (largest spans first, then each single item), at every nesting level, before the choice-level passes.

## Acceptance

- [ ] New contract tests: lengths of `list(draw, item, maxLength: 700)` average 300 to 400 over 200 seeds; "a nested list where some 7 is followed later by another 7" shrinks to `[[7, 7]]` or `[[7], [7]]`; a flat list of 600 random ints failing on "contains 7 then 7" shrinks to `[7, 7]`.
- [ ] Every existing contract test still passes; "no element above 10" still gives `[11]`; the always-false property still stops early.
- [ ] Cost per choice stays O(1); measure it as std-property's outcome did.
- [ ] `sh scripts/test.sh` passes.
