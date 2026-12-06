---
id: std-edge-fixes
title: "std keeps its documented results at the edges"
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
verify: 
exclusive: []
fulfilled_by:
gate: false
added: 2026-12-06
spent:
owns:
  - roadmaps/selfhost/nodes/std-edge-fixes/**
  - std/src/**
  - std/tests/**
  - docs/reference/std/**
shared: [selfhost/src/std/**, selfhost/src/runtime/**, selfhost/runtime/**, seed/narrac.c]
reserves: []
provides: []
depends_on: []
---

# std keeps its documented results at the edges

## Goal

From the invariants pass:
- `run`'s `args` keep invalid UTF-8 bytes while `Env.get` repairs them; regex then panics (`Str.byteAt: position 1 out of range`). Strings must be valid UTF-8 everywhere they enter.
- `Int.divmod(MIN, -1)` gives `Some(#[MIN, 0])`, `Int.floorDiv(MIN, -1)` gives `Some(MIN)`; the quotient does not fit, so `None`.
- `Property.float` over [-1e308, 1e308) always returns low (span overflows to inf; step 0 gives NaN).
- `Arrays.sort` on f64 with NaN does not sort; define and document a total order.
- `Url.resolve("x:/a/b", "..//")` gives `x://`, which re-parses with host `Some("")`.
- `Semver.bump` at max wraps to a negative version that `parse` rejects.
- `Float.toString` exponent forms (`1e+21`, `5e-324`) break the documented "one digit after the point".
- Property replay line can print a negative seed that replay rejects (`seed + round` wraps).
- JSON: `1e999` parses as inf (Float.parse rejects it) and writes as null; `-0` becomes Int 0.
- Regex `(?:.*?)*` on `aa` gives 0..1, JS gives 0..2. `\u{d800}` compiles but never matches.
- `Str.padStart("a", MAX, 'x')` aborts out of memory instead of a documented result.

## Acceptance

- [ ] Each item fixed or, where the current behavior is right, the docs say so; one test per item in `std/tests/`.
- [ ] Generated docs and std tables regenerated (`--suite generated --update`); seed regenerated if the compiler changed; `sh scripts/test.sh` passes.
