---
id: release-automation
title: "Changesets release flow for the compiler and packages"
status: active
priority: should
type: feature
story: 
early: false
outline: false
milestone: release-flow
target:
ship: pr
land: auto
from: maintainer request, 2026-12-15
size: M
risk: high
spike: false
hypothesis:
verify: sh scripts/test.sh
exclusive: []
fulfilled_by:
gate: false
added: 2026-12-15
spent:
owns:
  - roadmaps/selfhost/nodes/release-automation/**
  - .github/workflows/release.yml
  - .github/workflows/check*.yml
  - scripts/release-build.sh
  - selfhost/narra.toml
  - selfhost/src/driver/version.nra
  - testdata/changeset/**
shared:
  - selfhost/src/tools/changeset*.nra
  - selfhost/tests/src/changeset.nra
  - docs/reference/commands.md
  - docs/guide/08-modules-and-packages.md
  - seed/narrac.c
reserves: []
provides: []
depends_on:
  - on: release-v033
    kind: hard
    why: "v0.3.3 ships with the old flow first (maintainer, 2026-12-15)"
---

# Changesets release flow for the compiler and packages

## Goal

Releases run from `narrac changeset`, like the maintainer's npm repos (compostate `.github/workflows/release.yml`): no hand-made tags. Decided by the maintainer on 2026-12-15:

- On a push to `main`, a `select-mode` job decides: pending `.changeset/*.md` gives `version`; a member whose version has no tag gives `publish`; otherwise `none`.
- `version` opens or updates a "chore: version packages" pull request with the result of `narrac changeset version` (branch `changeset-release/main`, force-updated by the workflow only).
- Merging that pull request approves the release. `publish` runs `narrac changeset tag`, pushes the new tags, and for a new compiler version runs the existing build and smoke matrix and creates the GitHub release with the archives. A tag pushed with `GITHUB_TOKEN` starts no workflow, so the build, smoke and release jobs run in this same workflow (or through `workflow_call`), not on the tag push.
- The compiler is a changeset member: `version` in `selfhost/narra.toml`, tag `v<version>` (not `narrac/v<version>`); packages keep `<name>/v<version>`. `narrac --version` reports the manifest version, so `release-build.sh` stops rewriting `driver/version.nra` from the tag, or checks that they agree.
- GitHub creates no push event when more than three tags are pushed at once (v0.3.3: four tags in one push started no run). The publish job builds in the same run and pushes tags in any number, so nothing depends on a tag push event.
- A pull request check runs `narrac changeset status --since origin/main`, so a changed member without a changeset fails the check (gap noted in the v0.3.2 release).
- Keep the hardened style of the npm repos: `permissions: {}` at the top and per job, pinned action SHAs, `persist-credentials: false`, no cancel of a publishing run. The `pull_request` and `workflow_dispatch` dry runs of the build matrix stay.

## Acceptance

- [ ] `narrac changeset version` and `tag` handle the compiler member with the `v<version>` tag; changeset suite cases cover it.
- [ ] A fork or scratch repo run (or `act`-free reasoning recorded in the outcome with the exact event payloads) shows: changesets pending -> version PR; version PR merged -> tags and release; nothing pending -> none.
- [ ] `docs/` release notes for contributors (where `CONTRIBUTING` or the guide says how to release) describe `narrac changeset add` and the Version PR; no doc still says to push a tag by hand.
- [ ] The first real run happens on the next release after v0.3.3; the worker does not push to main or create tags.
