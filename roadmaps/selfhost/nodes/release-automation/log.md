# Log: release-automation

- Tag design (revised after review, maintainer decision 2026-12-15): an optional `tag` key in `[package]`, only placeholder `{version}`, default `<name>/v<version>`. `selfhost/narra.toml` sets `tag = "v{version}"`. A value without `{version}` is E0426. First version used a name rule for `narrac`.
- Version source: kept the stamp in `release-build.sh` (the seed and local builds still report `dev`; no seed change). `release-build.sh` now fails when `<version>` differs from `version` in `selfhost/narra.toml`, except for versions ending in `-test` (trial builds). The workflow takes the version from the plan, which comes from the manifest through the `v<version>` tag name, so tag, manifest and `--version` agree.
- Added `narrac changeset tag --dry-run` so `scripts/release-mode.sh` needs no list parsing of members in shell.
- Release mode order: pending changesets win over an untagged version.
- Tag push uses an `http.extraheader` with the token, so checkouts keep `persist-credentials: false`.
- `status` gives each changed file to the member folder with the longest prefix, counting members without a version, so `selfhost/tests/` no longer counts for `narrac`.
- Review fixes: tag job runs after build and smoke (a failed build leaves the version untagged and the next push retries); an untagged version wins over pending changesets in `release-mode.sh`; narrac is built once in select-mode and passed as an artifact, so no write job builds; harden-runner in every job (Linux runners only); tags are annotated (`<name> <version>`); changeset `narrac:minor` added.
- Cost of the new mode order: a publish run does not open the version PR; the next push to main does.
- Seed not regenerated: the selfhost code compiles with the committed seed (bootstrap fixed point holds).
