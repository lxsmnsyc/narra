---
id: seed-from-release
title: "Bootstrap from a seed published with a release, not committed"
status: active
priority: must
type: feature
story:
early: false
outline: false
milestone: release-flow
target:
ship: pr
land: auto
from: maintainer request, 2026-12-18
size: M
risk: high
spike: false
hypothesis:
verify: sh scripts/test.sh
exclusive: []
fulfilled_by:
gate: false
added: 2026-12-18
spent:
owns:
  - roadmaps/selfhost/nodes/seed-from-release/**
  - seed/**
  - selfhost/bootstrap.sh
  - scripts/seed-update.sh
  - .gitattributes
shared:
  - .github/workflows/release.yml
  - .github/workflows/windows.yml
  - scripts/release-build.sh
  - scripts/test.sh
  - scripts/linux-check.sh
  - scripts/linux/Dockerfile
  - scripts/cross-check.sh
  - scripts/differential.sh
  - scripts/wasm-build.sh
  - CLAUDE.md
  - selfhost/CLAUDE.md
  - roadmaps/selfhost/CLAUDE.md
  - DECISIONS.md
  - docs/**
reserves: [D128]
provides: []
depends_on:
  - on: release-automation
    kind: hard
    why: "the release workflow it rewrites must publish the seed as an asset"
---

# Bootstrap from a seed published with a release, not committed

## Goal

`seed/narrac.c` is a 14 MB generated file in git. Every compiler PR regenerates it, so parallel PRs conflict on it (#199 and #200 did on 2026-12-18), and history grows with each regeneration. The maintainer: "the seed compiler makes the commit noisy and heavy".

Move the seed out of the tree. The C seed is the same on every platform (D89), so one file per release serves every host:

- The release workflow publishes `narrac-<version>.c` (and its sha256) as a release asset, next to the binaries.
- The repo keeps a small pin, for example `seed/version` holding the release tag and the sha256 of its `.c` asset.
- `selfhost/bootstrap.sh` fetches the pinned `.c` into a cache outside the tree (or takes `NARRA_SEED=<path>` for offline and distro builds), checks the hash, builds it with `cc`, and runs the same stage 1 / stage 2 fixed point. "seed is current" becomes a check against the pin.
- `scripts/seed-update.sh` changes the pin instead of writing 14 MB.
- `seed/narrac.c` is deleted from the tree (history keeps it). `.gitignore` covers the cache.

The seed rule tightens: `selfhost/src` may use only features of the pinned release. Decide, and record in D128 (amending D89), how a feature reaches the compiler's own source without waiting for a full release. Candidates: a `seed-<date>` prerelease tag the workflow publishes on demand (workflow_dispatch) with only the `.c` asset, or pinning a commit's CI artifact. Prefer what needs no hosting beyond GitHub releases.

The first published seed must exist before the tree drops its copy: land the workflow change, publish one release (or seed prerelease) with the asset, then switch bootstrap and delete the file. Coordinate the tag with the maintainer; never move existing tags.

## Acceptance

- [ ] A fresh clone with `cc` and network builds narrac with `sh selfhost/bootstrap.sh out`; with `NARRA_SEED=<path>` it builds offline.
- [ ] A wrong hash in the pin, or a tampered download, fails with a clear message before `cc` runs.
- [ ] `seed/narrac.c` is gone from the tree; a compiler PR diff touches only the pin when the seed moves.
- [ ] `scripts/test.sh`, `linux-check.sh`, `cross-check.sh`, `differential.sh`, the release workflow and the Windows workflow all bootstrap through the new path.
- [ ] `seed/README.md`, `CLAUDE.md` (Commands, "Seed and bootstrap"), `selfhost/CLAUDE.md`, `roadmaps/selfhost/CLAUDE.md` (seed rule) and the install docs describe the new flow; D128 records the decision with the rejected options (committed seed; binary download of a release narrac, which fails on hosts without a release binary).
- [ ] `sh scripts/test.sh` passes; fixed point.
