# Outcome: test-std-models

## Built

- `std/tests/models/map.nra`, `set.nra`, `array.nra`, `string.nra`: four programs. Each makes a random operation list per seed with `std/random`, runs it against the std type and against a model, and compares every result and the contents after every operation.
  - Map: put, remove, get, clear, update, copy then put (key ranges 3 to 300, lists up to 700 operations, so growth, removal and compaction are hit). Model: array of pairs, linear search, rebuild on every change. Checks size, entries, keys, get.
  - Set: add, remove, has, clear, union, intersection, difference, copy then add. Model: array of distinct values.
  - Array: push, pop, truncate (negative and past the end), slice, indexOf and contains, reverse, sort, sortBy (stability by last digit), map, index write, filled, withCapacity then push, copy then push, index read. Model: copy into a new array on every change.
  - String: StringBuilder append, appendChar, build, copy then append, reset, and a query operation that checks length, charCount, chars, contains, indexOf, find, lastIndexOf, startsWith, endsWith, replace, split, join, trim, trimStart, trimEnd, padStart, padEnd, slice, sliceFrom, repeat, charAt, nextChar against a model of code points (1 to 4 byte characters).
- A mismatch prints `<type> model mismatch, seed N`, the shortest operation list (operations dropped one at a time while the list still fails) and the first difference.
- `NARRA_MODEL_ROUNDS` (default 150 lists per type) and `NARRA_MODEL_SEED` (first seed, default 1) read from the environment, for a long local run or to replay a seed.
- `NARRA_MODEL_PLANT=1` swaps Map removal in `map.nra` for a copy that rebuilds the map and drops the entry after the removed one (off by one).
- `selfhost/tests/src/stdtests.nra`: five new `std-tests` cases, `models/<file>.nra` (run with `-sanitize`, stdout must contain `model ok`) and `models/map.nra/planted` (with the plant, exit code not 0, output has `model mismatch, seed ` and a `remove(` operation).

## Proof

Not a fix node. Planted bug, from `NARRA_MODEL_PLANT=1 out/narrac run -sanitize std/tests/models/map.nra`:

```
map model mismatch, seed 1
  put(3, 150)
  put(1, 553)
  remove(3)

after operation 2 remove(3): size 0, model 1
```

Caught on the first seed, shrunk to three operations. Without the plant, 150 lists pass for each of the four programs.

The plant is a test-side rebuild function, not a change to the C runtime. It proves that the harness, the model comparison and the shrinker detect an off-by-one in removal. It does not prove that a bug inside the real Map runtime would be found; the unplanted runs, which compare the real Map with the model, do that.

## Review round

- string.nra no longer builds expected text with `Str.concat` and `Str.fromChar`. Expected values are UTF-8 bytes encoded by hand (`encodeBytes`) and compared through `Str.length` and `Str.byteAt` (`textMatches`). Inputs that must be strings (needle, replacement, appended pieces) are still built with std/string, and each is checked against the model bytes before use or by the build check, so a bug there cannot hide on both sides. `Str.length` has its own direct check, and `byteAt` is checked over the whole text.
- Split pieces are compared piece by piece, and `join` is run on the actual pieces; the `textsOf` helper is gone.
- Map: iteration over entries index by index, entry count through `Arrays.length` and `Arrays.entries`, a get of a never added key, `collectKeys` replaces `keysOfModel`. Size is compared after every operation, so size after clear and on an empty map is covered.
- Set: `Sets.values` is compared as an ordered array (insertion order) and iterated index by index, `has` of a never added value. Array already checks length and `Arrays.entries` directly after every operation.
- `NARRA_MODEL_PLANT` counts only when it is `1`.
- A mismatch prints `replay: NARRA_MODEL_SEED=<seed> NARRA_MODEL_ROUNDS=1` in all four programs. In `map.nra`, with the plant active, the line starts with `NARRA_MODEL_PLANT=1 `. The other three have no plant.
- Accepted: `Arrays.push`, array `!=` and `Arrays.map` build or compare the expected values, so a bug in those std functions could show on both sides. The length and `byteAt` checks still catch real bugs.
- Left out on purpose: `Str.byteAt`/`charAt` panics on invalid offsets (a panic cannot be compared in-process), and map and set operations with non-int keys (the generic path is the same C code; int keys keep the model simple).
- Follow-up: the harness (shrinker, number reader, replay line) is repeated in the four files. Move it into one shared module when a standalone program can import a sibling file.

## Deviations

- `selfhost/tests/src/stdtests.nra` is outside the owned paths. The brief says to add to the std-tests runner, so the change is one block in `collectCases`, two variant branches in `runCase` and two small functions.
- The planted bug lives in `map.nra` behind an environment variable instead of a separate file, so the harness is not copied. Map itself is built in (C runtime), so "a copy of Map removal" is a rebuild function in the test.
- No shared harness module: each program is one file, because a standalone program cannot import a sibling file, so the shrinker and number reader repeat in each.

## Stubs left

- None.

## Gotchas

- Map.update(key, initial, change) stores `change(initial)` for a missing key. The first model forgot that.
- Narra rejects `x = y` between array locals without `copy`, and whole assignment of a `mutable` parameter; the programs use `copy(...)` and functions that return a new value.
- Ordered iteration of Map and Set (insertion order, update keeps position, remove then add moves to the end) is part of what the tests check.

## Proposed learnings

- A new std collection function needs an operation in the matching `std/tests/models/<type>.nra` | keeps the model complete | std/tests/models | no

## Verification

- `out/narrac check` on the four files: clean.
- `out/narrac run -sanitize std/tests/models/{map,set,array,string}.nra`: all print `model ok, 150 lists`. Times on a loaded machine: string 3.8 s, array 7.4 s wall, map and set similar.
- `NARRAC=out/narrac sh scripts/test.sh --suite std-tests --filter models`: `PASS, 5 cases in 11s`.
- `out/narrac fmt` on the new files and `stdtests.nra`: applied.
- Full `sh scripts/test.sh`: see the last line below.

- Resume run after the review round: `NARRAC=out/narrac sh scripts/test.sh --suite std-tests --filter models`: `PASS, 5 cases in 3s`. `NARRA_MODEL_PLANT=1 out/narrac run -sanitize std/tests/models/map.nra`: `map model mismatch, seed 1`, shrunk to `put(3, 150)`, `put(1, 553)`, `remove(3)`, replay line printed. Full `sh scripts/test.sh`: `test.sh: PASS, 11422 cases in 766s`.
- Earlier run: `test.sh: PASS, 11422 cases in 1515s`. The wall time is inflated by about ten other agents compiling at once (42 min wall on this machine); no clean baseline run was possible. The five new cases take 11 s in total when run alone (`--suite std-tests --filter models`, 8 shards in parallel), about 15 s of CPU, so the added time on a full run on 8 jobs is under 15 s.

## Size

- Estimated M, actual M.
- Risk estimated low, measured low. No std bug found.
