# Outcome: property-adopt-models

## Built

- `std/tests/models/{array,map,set,string}.nra` now use `std/test/property`. Each program has a `drawOperation` and a `drawOperations` generator and calls `Property.search` with `rounds`, `seed` and `maxShrinks: 2000`. The copied shrinker (`shrinkOperations`), the seed loop and the `Random` based `generateOperations` are gone from all four.
- An operation list is one flat `Property.list` of drawn operations per program. `maxLength` is 700 (map, set), 600 (array) and 120 (string); with the list length spread of `property-list-shrink`, lengths cover `0..maxLength` and average about half of it. The per-list key or value range is a `Property.pick` drawn first. The default `maxShrinks` is enough, so the override is gone.
- Set: the second set of `union`, `intersection` and `difference` is drawn from the tape (`Property.list` of `Property.int`, up to 24 values), so it shrinks with the list. The operation holds the values (`other`); `std/random` is no longer imported.
- A failure prints the same report as before: `<type> model mismatch, seed N`, the `replay:` line, the shrunk operations and the first difference. The seed is the failing round's seed (`failure.seed`), so `NARRA_MODEL_SEED=<seed> NARRA_MODEL_ROUNDS=1` reproduces it at round 1 (checked on the plant).
- Env vars: kept `NARRA_MODEL_SEED`, `NARRA_MODEL_ROUNDS` and `NARRA_MODEL_PLANT`. Reason: `Property.check` is the only function that reads `NARRA_PROPERTY_*`, and these programs need `search` (their own report, exit code, plant line), so renaming would mean each program reads the new names by hand for no gain. The three variables also stay one family with the plant switch, and `stdtests.nra` and `compiler/README.md` need no change. A `models` run does not respond to `NARRA_PROPERTY_*`.
- Line counts of `std/tests/models/*.nra`: before this node 1542, after 1425.

## Proof

Not a fix node. Plant, from `NARRA_MODEL_PLANT=1 out/narrac run -sanitize std/tests/models/map.nra`:

```
map model mismatch, seed 3
replay: NARRA_MODEL_PLANT=1 NARRA_MODEL_SEED=3 NARRA_MODEL_ROUNDS=1
  put(2, 0)
  put(0, 0)
  remove(2)

after operation 2 remove(2): size 0, model 1
```

Caught at seed 1, shrunk to three operations with the default `maxShrinks` (the output above is from the earlier burst version, seed 3). Running the replay line gives the same output. Without the plant, 150 lists pass for each of the four programs under AddressSanitizer.

## Deviations

- The old generators drew operations with `std/random` in an order the new tape draws differently, so the same seed gives different lists than before. No stored seed depends on it.

## Length distribution

Operations per list over the default 150 rounds (seed 1), measured with a scratch copy that prints the length:

| program | min | mean | p50 | p90 | max | rounds with 300+ | old mean |
| --- | --- | --- | --- | --- | --- | --- | --- |
| map | 0 | 328 | 257 | 700 | 700 | 72 (48%) | 350, about 57% at 300+ |
| set | 0 | 337 | 235 | 700 | 700 | 66 (44%) | 350, about 57% at 300+ |
| array | 1 | 299 | 261 | 600 | 600 | 71 (47%) | 300 |
| string | 0 | 61 | 49 | 120 | 120 | 0 | 60 |

The share at `maxLength` is large (p90 equals max): the typical length is drawn up to 1.5 times `maxLength` and the list stops at `maxLength`.

## Shrinking

- Map plant: caught at seed 1, shrunk to `put(2, 0)`, `put(0, 0)`, `remove(2)` (3 operations) with the default `maxShrinks`.
- Set plant (scratch copy, not committed): `remove(7)` also adds 8 when 7 was present. Caught at seed 3, shrunk to `add(7)`, `remove(7)` (2 operations, the minimum); before the shrinker fix it ended at 9. The unconditional variant (`remove(7)` always adds 8) shrinks to `remove(7)` alone.

## Time

`--suite std-tests --filter models` with `/usr/bin/time -p`: real 9.16 s before (burst lists, `maxShrinks: 2000`), 8.60 s after. The suite's own line says 3 s then 2 s; the rest is the build of the test runner.

## Stubs left

- None.

## Gotchas

- `NARRA_MODEL_ROUNDS` and `NARRA_MODEL_SEED` are still read in each program (`readNumber`, five lines), because `search` takes no environment. `check` does, but it panics with `Show` of the value and drops the first-difference line these tests print.
- A standalone program in `std/tests` imports `std/test/property` like any std module; it needs a `narrac` that has the module (built from the seed after batch-29 std-property).

## Proposed learnings

- None.

## Verification

- `out/narrac fmt std/tests/models`: applied.
- `out/narrac run -sanitize` on the four programs: `model ok, 150 lists` each. Map with `NARRA_MODEL_PLANT=1`: mismatch above, exit 1.
- `NARRAC=out/narrac sh scripts/test.sh --suite std-tests`: `PASS, 28 cases` (includes `models/map.nra/planted`). `--suite sources`: `PASS, 1 cases`.
- Full `sh scripts/test.sh`: `test.sh: PASS, 12600 cases in 295s`.

## Size

- Estimated S, actual S.
- Risk estimated low, measured low. The one risk was shrinking quality; the plants still shrink to their minimum.
