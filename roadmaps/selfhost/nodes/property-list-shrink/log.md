# Log: property-list-shrink

## Proof on the batch branch (feat/batch-29, cb82184a, before the fix)

New contract tests in `std/tests/property.nra`, run with a copy of the file whose `expect` prints instead of panicking (`out/narrac run <copy>`):

- list lengths, `list(draw, item, maxLength: 700)`, 200 seeds: average 9, longest 48. Wanted 300 to 400. Falls short.
- operations (items of three choices: continue, kind, value; fails on an add of 7 followed later by a remove of 7), `maxLength: 400`, `maxShrinks: 5000`: shrinks to 16 operations (fourteen `[0, 0]`, then `[0, 7]`, `[1, 7]` among them), 67 steps. Wanted 2. Stops above the minimum.
- nested ints (`[[7, 7]]` wanted), outer and inner `maxLength: 100`: `[[7, 7]]`, 33 steps. Passes on the base, because lists average 9 items so the nesting stays small.
- flat ints, `maxLength: 600`, `maxShrinks: 5000`: `[7, 7]`, 8 steps. Passes on the base, because no list gets near 600 items.

The two integer tests pass on the base only because the old lists are short. After the lengths fix they have 300 items and need the item pass (see the outcome).

## Fix

Branch `feat/property-list-shrink`: `std/src/test__property.nra`. Details in `outcome.md`.
