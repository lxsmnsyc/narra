---
"narrac": minor
---

`std/bench` times code from a program: `Bench.suite(args)`, `Bench.add(mutable suite, name, () => ...)` and `Bench.finish(suite)` print the median time, the spread, the allocations and the bytes of one run for each case, as text or with `--json`. Run it with `narrac run -release`.
