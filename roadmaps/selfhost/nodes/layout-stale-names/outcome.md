# Outcome: layout-stale-names

## Built

- `origin/main` had not moved past the branch base (46009da2) at the start; no rebase, so #202 and #203 are not carried here.
- Checked every old name of the map (252 `.nra` rows whose path changes) over tracked files outside `roadmaps/` and `seed/`: the full path, the bare `<name>.nra` and the bare stem (stems that are not also a new path part, four letters or more). Hits that named an old file were rewritten to the new path:
  - Runtime C comments, embedded in emitted C: `runtime.h` (`emit/generators.nra`), `runtime_map.h` (`emit/maps.nra`), `std_async.c` (`emit/async/tasks.nra`, `emit/async/generators.nra`). `--suite generated --update` rewrote `src/runtime/core.nra`, `map.nra` and `std/async.nra`.
  - `emittraits` in `emit/maps.nra`, `stdstring` in `emit/std.nra`, `stdarray, stdmap, stdresult` in `std/helpers/check.nra`, `stdstring, stdfs, stdio` in `std/helpers/emit.nra`: now `emit/traits.nra`, `std/modules/*.nra`.
  - `exprs` (the old `check/exprs`) in comments of `check/calls.nra`, `calls/constructors.nra`, `closures.nra`, `closures/values.nra`, `match.nra`, `match/patterns.nra`: now `expressions`; `narrac/statements` in `check/match.nra` is now `narrac/check/body/statements`.
  - `bodystate` in `packages/http/src/body.nra`: now `http/body/state`.
  - `query.nra` and `lsp.nra` in `main.nra` and `tools/lsp/server.nra` now name `tools/query.nra` and `tools/lsp.nra` (those hubs never moved, but the bare name was ambiguous with `tests/src/suites/`).
  - `idcheck`, `querysites`, `astdump` in the pattern entries of `DECISIONS.md` (lines 1322 and 1362): now `ast/ids`, `query/sites`, `ast/dump`.
- Panic text: `stdsized: no integer type ...` in `std/modules/sized.nra` is a compiler-internal panic, never in emitted C, and no test names it. It now reads `std/modules/sized: ...`.
- Seed regenerated as the last commit. Earlier seed commit `e442fa85` (compiler-tools node) stays in history; this branch has two seed commits, the later one is the current seed.

## Kept on purpose

- Suite, case and dump names that equal an old stem but name no file: `nopanic` (suite name in `registry.nra`, the map did not rename the suite), `unicodetables` and `stdtext` (case names of the `generated` suite), `cnames` (testdata folder and case names), `astdump`, `declsdump`, `typesdump` (dump kinds and testdata folders; the `declsdump:` panic prefix in `check/declare/dump.nra` names the dump), `ctors` (module name inside `testdata/typesdump`), `csources` (a test package name).
- Bare `.nra` names that match an unchanged module or an unrelated file: `lsp.nra`, `manifest.nra`, `query.nra` in `compiler/README.md`, `DECISIONS.md` and comments (hubs of `tools/` and `driver/` that did not move), `checks.nra` in `skills/narra/evals/` (task files of the skill evals, not the packages' `checks.nra`), `edge.nra` in `tests/src/suites/std-tests.nra` (a file name under `testdata`, not the test source).
- `DECISIONS.md` history entries that name files as they were before the group folders existed: `selfhost/src/check.nra`, `body.nra`, `consteval.nra`, `stmts.nra`, `parser.nra` (lines 433, 607, 1051, 1203, 1353, 1388, 1417, 1742, 1804). They were not map rows, they predate the groups, and each states what a file was called when the decision was made.
- `cnames.go` in comments of `driver/hash.nra` and `emit/c-names.nra`: names the Go source a function was ported from.
- `scripts/wasm-build.sh` line 42 and `selfhost/` paths: the `selfhost/` to `compiler/` rename is a later node.

## Checks

- `sh scripts/test.sh`: `PASS, 13257 cases in 605s` (log `/private/tmp/claude-501/s/587688496931/scratchpad/layout-stale.log`). Bootstrap fixed point holds (stage 1 and stage 2 emit identical C, 307108 lines).
- `sh scripts/differential.sh origin/main`: no `check` difference and no exit-code difference in 5000 generated programs and 2248 testdata files. 505 + 510 emit comparisons differ, and every differing line is one of the three runtime comments (`emit/generators.nra`, `emit/maps.nra`, `emit/async/tasks.nra` against the old names); no other line of emitted C differs. Log `/private/tmp/claude-501/s/587688496931/scratchpad/layout-stale-diff.log`.
- `narrac fmt` run on every edited `.nra` file.

## Left for later nodes

- Contract `file-layout.md` has no row for `runtime/std/digest.nra`; add it if the table is kept as a record.
- If PR #202 or #203 merge before this branch, rebase and carry their edits into the renamed files.
