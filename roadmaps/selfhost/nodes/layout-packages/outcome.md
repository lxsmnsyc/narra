# Outcome: layout-packages

## Built

- 20 files moved with `git mv` to the paths of `contracts/file-layout.md`: http 10, websocket 5, yaml 5. Public modules (the `[exports]` keys) did not move.
- `move.py` (this folder) reads the package rows of the map, moves the files, rewrites each quoted import specifier (`"http/checkcookie"` to `"http/check/cookie"`) and sets the manifest entry. One commit per package; every file shows as a rename.
- Each manifest: `entry = "checks.run"` became `entry = "check/main.run"`.
- Searched README files, CLAUDE.md, scripts, `selfhost/tests/src`, `.github`, docs and examples for moved names: none outside `roadmaps/` history. No docs commit was needed. Examples import only public modules.

## Checks

- `sh selfhost/bootstrap.sh out`: fixed point, 304362 lines.
- `narrac run -sanitize packages/<name>`: http 416 checks, websocket 210, yaml 5517 (suite 369 passed), 0 failed.
- `narrac check .` and `narrac fmt --check .` at the root: clean.
- `sh scripts/test.sh` (one full run): PASS, 13197 cases in 537s, same count as the base.

## Changeset

None. No public module path changed; the moved files are private and not the API.

## Deviations

- None from the map. `move.py` is in the first (http) commit, not in a separate one.

## Stubs left

- None.
