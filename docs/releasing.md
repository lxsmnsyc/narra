# Releasing

Releases run from changesets. Nobody pushes a tag by hand.

## What a contributor does

A pull request that changes the compiler (`selfhost/`) or a package (`packages/<name>/`) adds a changeset:

```sh
out/narrac changeset add narrac:minor -m "Add a thing."
```

The member is `narrac` for the compiler or the package name. The level is `patch` for changed behavior, `minor` for something new and `major` only with the maintainer's approval. The `check` workflow runs `narrac changeset status --since origin/main` and fails a pull request that changes a member without naming it.

## What the release workflow does

On every push to `main`, `.github/workflows/release.yml` runs `scripts/release-mode.sh`, which picks one mode:

- `version`: `.changeset/` holds changesets. The workflow runs `narrac changeset version` and opens or updates the pull request "chore: version packages" from the branch `changeset-release/main`. The workflow force-pushes only that branch.
- `publish`: a member's version has no git tag, which is the state after the version pull request merged. The `tag` job runs `narrac changeset tag` and pushes the new tags: `<name>/v<version>` for a package, `v<version>` for the compiler. When the compiler tag is new, the same run builds every archive, smoke-tests each one and creates the GitHub release `v<version>` with the archives, `checksums.txt` and the installers.
- `none`: nothing to do.

Merging the version pull request is the approval to release. The compiler version is the `version` in `selfhost/narra.toml`, and `narrac --version` of the release binary prints it: `scripts/release-build.sh` refuses a version that differs from that file.

If a build or smoke job of a publish run fails after the tags were pushed, fix the cause and use "Re-run failed jobs" on the same run. A new run finds every tag present and does nothing.

A pull request, or a manual run of the workflow, builds and smoke-tests every archive under the test version `0.0.0-test` and publishes nothing.
