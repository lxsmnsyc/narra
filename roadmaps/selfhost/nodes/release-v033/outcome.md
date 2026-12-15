# Outcome: release-v033

- Test run 49440776178 on main (e9be23bc): 7 builds and 7 smoke checks passed.
- `narrac changeset version` gave http 0.2.1, websocket 0.1.2 (dependency bump) and yaml 0.1.1 (a20f61cd). Each package's own checks passed.
- Annotated `v0.3.3` ("Narra 0.3.3") and `http/v0.2.1`, `websocket/v0.1.2`, `yaml/v0.1.1` from `narrac changeset tag`, all on commit 44b66f25.
- Gotcha: pushing four tags in one push created no push events (GitHub skips them above three tags), so no release run started. `gh workflow run release.yml --ref v0.3.3` ran it on the tag ref instead (run 49446780559): 7 builds, 7 smoke checks, release published 17 assets as latest. Notes replaced with the hand-written ones.
- Fresh install from `releases/latest/download/install.sh` printed `0.3.3` and ran a hello program.
