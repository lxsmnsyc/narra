# Outcome: layout-compiler-tools

## Built

- Story branch rebased onto origin/main (27 commits ahead of the old base, #198 to #201). The old seed commit was dropped; the seed is regenerated once, as the last code commit.
- 31 files moved with `git mv` to the paths of `contracts/file-layout.md`: tools 19, driver 12. `git ls-files selfhost/src/{tools,driver}` equals the new paths of the map. `selfhost/src/main.nra` stays. No other file of `selfhost/src` was left to move.
- `move.py` (this folder, from the core node's script) reads the map: `move <group>`, `refs`, `bare`, `bare-apply`. Commits: tools, driver, path references, seed. Every moved file shows as a rename.
- References in comments, `compiler/README.md`, `DECISIONS.md` and `CLAUDE.md` name the new paths (a bare `lspserver.nra` became `tools/lsp/server.nra`).

## Rebase

- `runtime/text.nra`: conflict with #201 (it added `RUNTIME_STD_DIGEST`). Took the story side and added the digest import and case by hand. #201 also added `runtime/runtimestddigest.nra`, not in the map; it moved to `runtime/std/digest.nra` (same rule as the other `std_<name>.c`), folded into the runtime commit.
- `std/modules/internal.nra`: conflict in the header comment and the `emit` import list (`arrayStruct`). Kept main's text with the new import paths.
- `compiler/README.md`: one conflict over many long lines that main edited; took main's lines and re-ran `refs` and `bare-apply`.
- All other main-side edits (stddigest, stdcalls, stdlib, driver, parser, lexer, fmtexprs, calls, scopes, exports, unused, deriveshape rows) merged through rename detection. No old module path is imported; every `narrac/...` import resolves to a file.

## Checks

- `sh selfhost/bootstrap.sh out`: fixed point, 307108 lines; `seed is current` after the seed commit.
- `sh scripts/test.sh`: PASS, 13257 cases in 545s (log `/private/tmp/claude-501/s/587688496931/scratchpad/layout-tools.log`).
- `sh scripts/differential.sh origin/main`: 625 generated programs and 2248 testdata files, 0 differences (checks and emitted C identical).
- `narrac fmt --check selfhost scripts packages`: clean.

## Deviations

- None from the map apart from `runtime/std/digest.nra`, a file added after the map was written.

## Left for later nodes

- `layout-tests-scripts`: `selfhost/tests/src/fmtcomments.nra` line 8 comment names `selfhost/src/tools/fmtgaps.nra`; `scripts/wasm-build.sh` line 42 names `buildtarget.nra`; the map has no row for `runtime/std/digest.nra` (add it to the contract if the table is kept as a record).
- `layout-stale-names`: comments in `selfhost/runtime/*.h`/`std_async.c` that name `emitgenerators.nra` and others (embedded in emitted C), `emitexports.nra` in `DECISIONS.md` and other names that were never rows of the map.
- If PR #202 (std/bench) merges, rebase again and carry its rows in `std/modules/internal.nra`, `std/calls.nra`, `std/registry/library.nra` and the runtime counters.
