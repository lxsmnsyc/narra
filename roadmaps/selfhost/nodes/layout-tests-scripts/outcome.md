# Outcome: layout-tests-scripts

## Built

- `origin/main` had not moved past the branch base (46009da2); no rebase.
- 48 files of `selfhost/tests/src` moved with `git mv` to the paths of `contracts/file-layout.md`: suites under `suites/<feature>/`, shared helpers under `support/`. `main.nra` and `registry.nra` stay. Every file shows as a rename. Imports `testrunner/<old>` follow in 47 files, `registry.nra` included.
- `move.py` (this folder, from the compiler-tools node, adapted to `selfhost/tests/src` and `testrunner/` imports): `move tests`, `refs`, `bare`. Commits: test runner files, path references.
- No row in `scripts/` changed. Path references: `scripts/differential.sh` (copies `suites/no-panic/declaration-generator.nra` to `gendecls.nra` in the scratch package), `scripts/differential/narra.toml`, `scripts/differential/src/main.nra`, `scripts/wasm-build.sh` line 42 (`selfhost/src/driver/build/target.nra`).
- Comments and docs naming moved test files: `compiler/README.md`, `selfhost/CLAUDE.md`, `fmtcomments` (now `suites/fmt/comments.nra`, line 8 names `selfhost/src/tools/fmt/gaps.nra`), `selfhost/src/tools/fmt/gaps.nra`, and the sibling-file comments in `fmt/run`, `no-panic`, `no-panic/declaration-generator`, `query`, `packages`, `programs`.
- No compiler code changed (one comment in `tools/fmt/gaps.nra`), so the seed is not regenerated and `differential.sh` was not run.

## Checks

- Case count before the move (`testrunner --list | wc -l`): 13257. After: 13257.
- `NARRAC=out/narrac sh scripts/test.sh`: PASS, 13257 cases in 533s (log `/private/tmp/claude-501/s/587688496931/scratchpad/layout-tests.log`).
- `narrac fmt --check selfhost scripts packages`: clean.

## Deviations

- None from the map. `suites/runner/{options,tests}` follows the map rows (the tree sketch in the contract agrees).

## Left for later nodes

- `layout-stale-names`: other comments that name test files by bare suite name only (`nopanic`, `unicodetables` as suite or case names) were left, since they are suite names, not file names. `DECISIONS.md` and `compiler/README.md` mention suite names, not paths.
- `selfhost/` to `compiler/` rename: `scripts/test.sh`, `scripts/differential*`, `CLAUDE.md` and the test sources name `selfhost/tests` and `selfhost/src` paths.
