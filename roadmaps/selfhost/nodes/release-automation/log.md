# Log: release-automation

- Tag design: `formatTag` in `changesetmembers.nra`. The member named `narrac` is tagged `v<version>`, every other member `<name>/v<version>`. No manifest key: a `tag` key would need manifest parser changes and a checker rule for one member; a name rule is one function and the compiler is the only member whose tag the installers and archives name.
- Version source: kept the stamp in `release-build.sh` (the seed and local builds still report `dev`; no seed change). `release-build.sh` now fails when `<version>` differs from `version` in `selfhost/narra.toml`, except for versions ending in `-test` (trial builds). The workflow takes the version from the plan, which comes from the manifest through the `v<version>` tag name, so tag, manifest and `--version` agree.
- Added `narrac changeset tag --dry-run` so `scripts/release-mode.sh` needs no list parsing of members in shell.
- Release mode order: pending changesets win over an untagged version.
- Tag push uses an `http.extraheader` with the token, so checkouts keep `persist-credentials: false`.
- Known gap: `status` counts a change in `selfhost/tests/` as a change of the compiler (the folder prefix). Not fixed.
- Seed not regenerated: the selfhost code compiles with the committed seed (bootstrap fixed point holds).
