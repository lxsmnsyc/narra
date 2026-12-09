---
id: loop-invariant
title: "Loop invariants: integer facts that hold through a loop"
status: todo
priority: later
type: feature
story:
early: false
outline: false
milestone:
target:
ship: auto
land: auto
from: maintainer discussion on Dafny-style verification, 2026-12-10
size: L
risk: medium
spike: false
hypothesis:
verify: sh scripts/test.sh && sh scripts/differential.sh main
exclusive: []
fulfilled_by:
gate: false
added: 2026-12-10
spent:
owns:
  - roadmaps/selfhost/nodes/loop-invariant/**
  - selfhost/src/syntax/**
  - selfhost/src/check/**
  - selfhost/src/tools/fmt*.nra
  - selfhost/src/driver/diagnostics.nra
  - testdata/**
shared:
  - SPEC.md
  - DECISIONS.md
  - compiler/README.md
  - docs/guide/**
reserves: [D127, diag E1670-E1674]
provides: []
depends_on: []
---

# Loop invariants: integer facts that hold through a loop

## Goal

A `while` or `for` loop can state `invariant` lines. The compiler proves each one on entry and after each pass through the body, using the same interval and relation facts that `requires`, `ensures` and the D92 checks use, with no solver. Inside the body and after the loop, the invariants are facts. A loop that assigns a name keeps what can be proven about it, instead of losing every fact at the start of the loop.

## Context

Today a fact about a name ends at the start of a loop that assigns it (D92 amendment, proven-operands). The only exception is the `FixedArray` counter loop: `for (let i = 0; i < N; i++)`, when the body does not assign `i` (SPEC section 4, fixed-size arrays). So the `findIndex` sample in SPEC section 13 needs an `index >= 0` test inside the loop before `return Some(index)` can prove `ensures Some(>= 0) | None`, although `index` starts at 0 and only goes up.

This node is track 1 of the 2026-12-10 discussion on adopting Dafny's `requires`/`ensures`/`invariant`/`lemma`. The maintainer chose to extend the interval prover and keep it solver-free. The other track, an opt-in SMT-backed `narrac verify` in the style of Verus (ghost code, lemmas, a mathematical integer type for specs), is parked in `inbox.md` until a goal debate runs. Dafny's `decreases`, `old()`, quantifiers and lemmas are out of scope here. Field paths and floats in conditions stay out of scope (maintainer, 2026-11-11).

Proposed syntax, in the same place as a function's contract lines (between the header and the `{`):

```narra
let index = 0
while (index < length)
  invariant index >= 0
{
  if (items[index] == wanted) {
    return Some(index)
  }
  index++
}
```

## Design questions the node settles in D127

1. **Condition forms.** Same as `requires`: an integer local compared with a constant, a relation between two integer locals of the same type, `&&` between clauses and `||` inside a clause. The names are locals in scope at the loop, parameters included.
2. **Increments under wrapping.** Preserving `index >= 0` across `index++` needs `index` to be below the type's maximum, or the increment wraps. The prover drops facts on assignment today. The node needs a transfer rule for `x++`, `x--`, `x += c`, `x -= c` and `x = x + c` with a constant `c`: shift the interval when the bounded end cannot wrap, and leave the end unbounded otherwise. It also needs a source for the upper bound. Candidates: a strict `<` relation with any integer local proves `x <= MAX - 1`, and the loop condition `index < length` gives one when `length` is a local. Measure which rule proves the loops that exist in `selfhost/src` and `std/src`.
3. **Exits.** What the loop gives after it ends: the invariant plus the negated condition when no `break` leaves the loop. With a `break`, either each `break` must prove the invariant, or the invariant gives nothing after the loop. Pick one and record the reason.
4. **`continue` and the `for` update clause.** Each `continue` must prove the invariant after the update clause runs.
5. **Relation to the `FixedArray` counter rule.** Whether that special case becomes a derived invariant, or stays as it is.
6. **Generators and async.** A loop with `yield` or `await` in its body: facts about locals hold across a suspension, since no other code can assign them. Confirm it.

## Acceptance

- D127 records the decisions above, with the rejected alternatives and counts of the loops in `selfhost/src` and `std/src` that the rule proves.
- `invariant` parses on `while` and `for` loops (Narra has no `do`-`while`). `fmt`, `astdump`, the checker and the emitter handle it. The emitter writes no code for it.
- New error codes from E1670 to E1674: a malformed invariant, an invariant not proven on entry, and an invariant not proven after the body or at a `continue`. Each message names the clause and the place that failed, as E0985 does.
- The SPEC section 13 `findIndex` sample drops its `index >= 0` test and still proves its `ensures`.
- SPEC sections 4 and 13, the proofs chapter of `docs/guide/` and `docs/reference/errors.md` describe the rule.
- `scripts/differential.sh main` reports no difference for programs without `invariant`.
