# Log: layout-compiler-core

- 2026-12-15. Base `feat/file-layout-restructure` (bd30cb5f). Base narrac built with bootstrap (fixed point ok). `test.sh --list` on the base: 13200 lines.
- Wrote `move.py` (reads the contract table, `git mv`, rewrites quoted `"narrac/<group>/<old>"` specifiers in tracked `.nra` files). Importers are only in `selfhost/src`; `selfhost/tests/src` and `scripts/` import no `narrac/` module.
- Moved syntax (3), check (41), emit (26), runtime (24), std (58): 152 files. `narrac fmt` rewrapped some import lists that grew past the line width; no import order changed. `git ls-files` of the five groups equals the new paths of the contract table exactly.
- `scripts/std/generate.nra` reads `std/src` and `narrac query`; it names no moved file, so it is unchanged.
- `runtimeTarget` in `generated.nra` now returns `core`, `map`, `closure-env`, `test-runner` and `std/<name>` with `_` to `-`. Case names change with it (`generated/std/async-io`). Generated file headers name only the source (`selfhost/runtime/<file>`), so no generated file changed.
- `refs` pass: module names and full paths in comments, docs, CLAUDE.md, the slot-stores suite. `bare-apply` pass: bare file names (`exprs.nra`) become their path in `selfhost/src` (`check/body/expressions.nra`) in comments, `compiler/README.md` and `DECISIONS.md`. CLAUDE.md sentences edited by hand.
- Left alone: comments in `selfhost/runtime/runtime.h`, `runtime_map.h` and `std_async.c` that name `emitgenerators.nra`, `emitmaps.nra`, `emitasync.nra`, `emitasyncgenerators.nra`. That text is embedded in every emitted program (through the generated `runtime/*.nra`), so changing it would change emitted C beyond symbol prefixes. Fix it in a later node, with a seed regeneration.
- Bootstrap of the moved tree: fixed point ok (304362 lines, same count as the base). Seed regenerated.
- `sh scripts/test.sh` killed by SIGTERM (exit 144) three times once moved to the background. Ran each suite on its own with `NARRAC=out/narrac`: 13197 cases pass, same as the base count.
- Differential against `feat/file-layout-restructure` with OLD_NARRAC/NEW_NARRAC: 2239 testdata files and 5000 generated programs, no difference.
