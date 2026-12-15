# Outcome: layout-compiler-core

## Built

- 152 files moved with `git mv` to the paths of `contracts/file-layout.md`: syntax 3, check 41, emit 26, runtime 24, std 58. `git ls-files selfhost/src/{syntax,check,emit,runtime,std}` equals the new paths of the contract table, row for row.
- `move.py` (this folder) reads the contract table. `move <group>` runs `git mv` for the group and rewrites each quoted import specifier `"narrac/<group>/<old>"` in tracked `.nra` files. `refs` rewrites module names and full `selfhost/src/...` paths in comments and docs. `bare-apply` rewrites bare file names (`exprs.nra`) to their path in `selfhost/src` (`check/body/expressions.nra`). `bare` lists the bare names left.
- One commit per group with renames and import lines only (`narrac fmt` rewrapped a few import lists that grew past the line width). Every file shows as a rename, so `git log --follow` tracks it.
- `runtimeTarget` in `selfhost/tests/src/generated.nra` writes `runtime/core.nra`, `map.nra`, `closure-env.nra`, `test-runner.nra` and `runtime/std/<name>.nra` (`_` to `-`). The `stdtext` case reads `std/source/text.nra`; the `slot-stores` suite reads `check/sharing/slot-stores.nra`. Case names of the generated suite changed with the paths (`generated/std/async-io`, `generated/core`).
- `scripts/std/generate.nra` names no moved file and is unchanged. The generated files did not change: their header names only the source file.
- `CLAUDE.md`, `selfhost/CLAUDE.md`, `compiler/README.md`, `DECISIONS.md` and comments in the moved sources name the new paths. `seed/README.md` names no moved file.
- Seed regenerated as the last commit.

## Checks

- `sh selfhost/bootstrap.sh out`: fixed point, stage 1 and stage 2 emit identical C (304362 lines, the same count as the base).
- Tests: base `feat/file-layout-restructure` 13197 cases (`--list`); after the move 13197 cases, all pass. The full `sh scripts/test.sh` was killed by SIGTERM (exit 144) each time the harness moved it to the background after 3 minutes, so every suite was run one by one with `NARRAC=out/narrac` in calls under 3 minutes: the 35 suites sum to 13197 passed, 0 failed. The bootstrap stage of `test.sh` from the new seed reached "ok: ... identical C" and "seed is current" before the kill.
- `sh scripts/differential.sh feat/file-layout-restructure` with `OLD_NARRAC` (built from the base) and `NEW_NARRAC=out/narrac`, run as two calls: testdata 2239 files, 0 differences; 5000 generated programs, 0 differences. No difference in diagnostics or emitted C: compiler module names never reach a user program's C.

## Deviations

- None from the map.
- Comments in `selfhost/runtime/runtime.h`, `runtime_map.h` and `std_async.c` still name `emitgenerators.nra`, `emitmaps.nra`, `emitasync.nra` and `emitasyncgenerators.nra`. That C text is embedded in every emitted program through the generated `runtime/*.nra`, so editing it would change emitted C beyond the move. A later node can fix the four comments and regenerate.
- Pre-existing stale names that are not rows of the map (for example `selfhost/src/check.nra` in DECISIONS.md, `narrac/statements` in a comment) are left as they were.

## Stubs left

- None.

## Gotchas

- `selfhost/tests/src` and `scripts/` import no `narrac/` module; every importer is in `selfhost/src`.
- Background shell tasks in this session were killed with SIGTERM; long runs need splitting.
