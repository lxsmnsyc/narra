# Log: test-std-models

- Branch reset to feat/batch-28 (277a146e). Nothing existed yet.
- Wrote four programs in std/tests/models: map, set, array, string. Each has an operation generator (std/random, seeded per list), a model, a runner and a shrinker that drops operations. Hooked into the std-tests suite (selfhost/tests/src/stdtests.nra) as `models/<file>` cases and one `models/map.nra/planted` case.
- Narra gotchas hit: no ternary; a mutable arg cannot share an expression with other uses of the same variable; `tuple` copy is rejected; whole assignment of a `mutable` parameter is rejected; `x = y` between two array locals needs copy(y); `Set` type needs `import { Set }`.
- Map.update(key, initial, change) stores change(initial) for a missing key, my first model forgot the change.
- No std bug found by 150 lists per type.
