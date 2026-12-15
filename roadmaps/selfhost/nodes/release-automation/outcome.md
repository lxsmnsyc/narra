# Outcome: release-automation

## Design

- `narrac` (the compiler, `selfhost/narra.toml`, version 0.3.3) is a changeset member. Its tag is `v<version>`; packages keep `<name>/v<version>` (`formatTag`). `narrac changeset tag --dry-run` lists the tags it would make.
- `scripts/release-mode.sh <narrac>` prints `mode=version|publish|none` and `compiler-version=<v or empty>` (also to `$GITHUB_OUTPUT`). Pending `.changeset/*.md` (not README) gives `version`; else any `would create tag` gives `publish`; else `none`.
- `.github/workflows/release.yml`: `select-mode`, `version` (force-pushes only `changeset-release/main`, opens or edits the PR "chore: version packages"), `tag` (pushes any number of tags), `build` and `smoke` (the existing matrices, run for a new compiler version on push, and under `0.0.0-test` on pull request and manual runs), `release` (`gh release create v<version> --verify-tag`). `permissions: {}`, per-job permissions, pinned SHAs, `persist-credentials: false`, harden-runner, `cancel-in-progress: false`.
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
- The first merge of this PR to main: `selfhost/` changes without a changeset. The `check` workflow does not exist on main yet, so it will not complain; add a changeset (`narrac:minor`) only if a release should follow. With none, the run is `publish` only if a tag is missing (v0.3.3 and the package tags exist), so `none`.
- If a build or smoke job fails after the tags were pushed, re-run the failed jobs of the same run; a new run sees every tag and does nothing.
- `base64 -w0` is GNU (ubuntu runners only).
- Tags made by `changeset tag` are lightweight; v0.3.3 was annotated.
