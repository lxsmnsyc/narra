# Wave 34 report: batch-29, std/test/property

Batch-29 started from `feat/batch-28` at 0d83d780 and was rebased onto `main` at fd09b386 after PR #170 and PR #171 merged. Local branch `feat/batch-29`, worktree `../narra-batch-29`. Maintainer request, 2026-12-04: "well we need one", a property-based testing API, after batch-28 wrote the same seed, rounds and shrink loop five times.

## Design

- Contract `contracts/std-property.md`, public. Approved 2026-12-04 after one change: the maintainer asked how users would know it is for testing, so the module moved from `std/property` to `std/test/property`. It stays a separate module because `std/test` can be called only inside `test` blocks, and `search` must also run in test runners.
- Generators are plain functions of a `Draw` handle that records every choice on a tape. Shrinking edits the tape and replays it (Hypothesis and minithesis), so no generator writes a shrinker. Closures cannot take `mutable` parameters, so `Draw` is a handle whose copies share one tape.
- Contract v2 (property-list-shrink): the list length rule and item-level shrinking in Behavior. No Interface change.

## Landed

- std-property: `std/test/property` with `int`, `bool`, `float`, `pick`, `list`, `string`, `search` and `check`. About 25 ns per choice, flat to 1M choices. Fresh review: the shrinker kept edits that changed nothing and so always spent the whole budget (501 calls for `[11]`); fixed with a strictly-smaller rule.
- property-list-shrink: added after the property-adopt-models review. Lists averaged 9 items whatever `maxLength` was, and the shrinker stuck on nested lists (a 2-operation Set bug shrank to 9). Lengths now spread over `0..maxLength`; the shrinker deletes whole items and runs of neighbouring items first. Fresh review: it deleted one item per call (600 calls for a 600-item list); fixed with halving chunks. A flat 600-item list now shrinks to `[7, 7]` in 86 calls.
- property-adopt-gendecls: the nopanic generator is a `Draw` generator; `shrinkProgram` (about 160 lines) is gone. nopanic keeps the crash-signature rule through a second `search`. Fresh review: generated programs were smaller (1.94 declarations against 2.58), fixed to 2.62; `differential.sh` fell back to the new compiler on any old-compiler failure, now only when the old one lacks `std/test/property`.
- property-adopt-models: the four std model programs use `std/test/property` with flat operation lists (map mean 328 against 350 before). Planted bugs shrink to 3 operations (Map) and 2 (Set, the minimum).

## Checks

- `sh scripts/test.sh` on each node branch: PASS, 12600 cases. The final tree's run is recorded in the PR.
- `sh selfhost/bootstrap.sh`: fixed point, seed regenerated in c3a575ba.
- nopanic on f5f7fda1 (before #165): FAIL 8 of 8, shrunk programs of 19 to 21 lines, as before.
- `sh scripts/differential.sh HEAD 200`: no difference.

## Found on main

- `testdata/io_fs_more.nra`, `io_dirs.nra` and `bytes.nra` used a fixed temp folder, so the debug and release cases raced in parallel shards. Fixed in PR #171 against `main`.

## Not changed

- `fmt-comments` and `fix-oracle` keep their own loops: one samples gaps, the other runs every fix, and neither has values to shrink.
- Each model program still reads `NARRA_MODEL_SEED` and `NARRA_MODEL_ROUNDS` itself, because `search` reads no environment. A shared helper can come if a third caller needs it.

## Process notes

- Each adoption review found a gap in the new API, not in the adopting code. Fixing the API (a new node) and then reworking the adopter cost one extra round but kept the workaround (nested "burst" lists) out of the tree.

## Still to do

- [x] Rebased onto `main` after PR #170 merged.
- [ ] Open the pull request. After it merges: set batch-29 to done in `main`'s roadmap and archive.
