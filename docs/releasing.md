# Releasing

Releases run from changesets. Nobody pushes a tag by hand.

## What a contributor does

A pull request that changes the compiler (`selfhost/`, but not `selfhost/tests/`) or a package (`packages/<name>/`) adds a changeset:

```sh
out/narrac changeset add narrac:minor -m "Add a thing."
```

The member is `narrac` for the compiler or the package name. The level is `patch` for changed behavior, `minor` for something new and `major` only with the maintainer's approval. The `check` workflow runs `narrac changeset status --since origin/main` and fails a pull request that changes a member without naming it.

## What the release workflow does

On every push to `main`, `.github/workflows/release.yml` runs `scripts/release-mode.sh`, which picks one mode:

- `version`: `.changeset/` holds changesets. The workflow runs `narrac changeset version` and opens or updates the pull request "chore: version packages" from the branch `changeset-release/main`. The workflow force-pushes only that branch.
- `publish`: a member's version has no git tag, which is the state after the version pull request merged. When the compiler version is new, the same run builds every archive and smoke-tests each one first. An untagged version is handled before pending changesets, so a version is never left untagged.
  - The `tag` job runs `narrac changeset tag` and pushes the new annotated tags: `<name>/v<version>` for a package, `v<version>` for the compiler (its `tag = "v{version}"` key in `selfhost/narra.toml`). Before it pushes any tag, it checks that every new version has its `CHANGELOG.md` section. A missing section fails the job on every push to main until it is fixed.
  - The `release` job creates the GitHub release `v<version>` with the archives, `checksums.txt` and the installers.
  - The `package releases` job runs on every push to main and creates the GitHub release `<name>/v<version>`, not marked latest, for each package whose current version is tagged and has no release. A release that failed is created by the next run. The first push after this job was added creates the releases of the versions tagged before it (http/v0.2.1, websocket/v0.1.2, yaml/v0.1.1). Older versions get none.
  - Every release body is the member's `CHANGELOG.md` section of that version, taken by `scripts/release/changelog-section.sh`. The version pull request body lists each released version under a `## <name>@<version>` heading with the same section, cut below the 65536 characters a pull request body allows.
- `none`: nothing to do.

Merging the version pull request is the approval to release. The compiler version is the `version` in `selfhost/narra.toml`, and `narrac --version` of the release binary prints it: `scripts/release-build.sh` refuses a version that differs from that file.

If a build or smoke job of a publish run fails, no tag is pushed. Fix the cause: the next push to main finds the version still untagged and tries again, or use "Re-run failed jobs" on the same run. If only the `release` job fails after the tags were pushed, re-run that job; a new run finds every tag present and does nothing.

A pull request, or a manual run of the workflow, builds and smoke-tests every archive under the test version `0.0.0-test` and publishes nothing.
