# Outcome: release-automation

## Design

- `narrac` (the compiler, `selfhost/narra.toml`, version 0.3.3) is a changeset member. `[package]` takes an optional `tag` key (`{version}` is the only placeholder, E0426 otherwise); the compiler sets `tag = "v{version}"`, packages keep `<name>/v<version>` (`formatTag`). `narrac changeset tag` makes annotated tags (`<name> <version>`); `--dry-run` lists the tags it would make.
- `status` gives a changed file to the member with the longest folder prefix.
- `.changeset/silly-waves-dance.md` (`narrac:minor`) makes this PR pass its own check; merging it leads to a version PR for 0.4.0.
- `scripts/release-mode.sh <narrac>` prints `mode=version|publish|none` and `compiler-version=<v or empty>` (also to `$GITHUB_OUTPUT`). Pending `.changeset/*.md` (not README) gives `version`; else any `would create tag` gives `publish`; else `none`.
- `.github/workflows/release.yml`: `select-mode` (builds narrac once, read-only, uploads it), `version` (force-pushes only `changeset-release/main`, opens or edits the PR "chore: version packages"), `build` and `smoke` (the existing matrices, run for a new compiler version on push, and under `0.0.0-test` on pull request and manual runs), `tag` (after build and smoke when they ran; pushes any number of tags; a failed build leaves the version untagged and the next push retries), `release` (`gh release create v<version> --verify-tag`). The `version` and `tag` jobs download the narrac binary and build nothing. `permissions: {}`, per-job permissions, pinned SHAs, `persist-credentials: false`, harden-runner, `cancel-in-progress: false`.
- `.github/workflows/check.yml`: pull request check `narrac changeset status --since origin/<base>` (skipped for the version PR).
- `narrac --version`: unchanged mechanism (stamp in `release-build.sh`), now guarded: the version argument must equal `selfhost/narra.toml` unless it ends in `-test`.
- Docs: `docs/releasing.md` (new), guide chapter 8, `docs/reference/commands.md`, `compiler/README.md`, `CLAUDE.md`.

## Proof

- Changeset suite: new cases `compiler-member` (tags `v0.3.3` and `core/v0.1.0`, no `narrac/` tag, dry run creates none, version and next tag `v0.4.0`) and `release-mode` (scratch git repos: untagged -> publish with compiler version, package only -> publish without it, all tagged -> none, README only -> none, pending changeset -> version, `GITHUB_OUTPUT` file written).
- `actionlint` on all workflows: clean. `shellcheck` on both scripts: clean.
- `release-build.sh 0.9.9` exits 2 with the manifest message.
- Event payloads were not run on GitHub (no push to main allowed): the flow is by reasoning. Push to main with a changeset -> `version`. Merge of the version PR (push to main, no changesets, new versions) -> `publish`. Anything else -> `none`.

## First real run: watch for

- Repository setting "Allow GitHub Actions to create and approve pull requests" must be on, or the `version` job fails at `gh pr create`.
- PRs and pushes made with `GITHUB_TOKEN` start no workflows: the version PR gets no `check` run (it is skipped by design) and no `windows` run.
- Branch protection on main must not block the `tag` job (tags only) and the version PR needs a merge by the maintainer.
- The first merge of this PR to main carries a `narrac:minor` changeset, so the run is `version` and opens the 0.4.0 version PR.
- If a build or smoke job fails, nothing is tagged; the next push to main retries. If only `release` fails, re-run that job.
- The mode order is publish before version, so a publish run does not open the version PR; the next push does.
- `base64 -w0` is GNU (ubuntu runners only).
- Annotated tags need a git identity: the tag job sets one.
