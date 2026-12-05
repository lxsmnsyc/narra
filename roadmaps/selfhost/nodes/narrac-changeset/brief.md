---
id: narrac-changeset
title: "narrac changeset: workspace releases in the compiler"
status: done
priority: should
type: feature
story: 
early: false
outline: false
milestone: p4-packages
target:
ship: pr
land: auto
from:
size: M
risk: medium
spike: false
hypothesis:
verify: 
exclusive: []
fulfilled_by: PR #177
gate: false
added: 2026-12-05
spent:
owns:
  - roadmaps/selfhost/nodes/narrac-changeset/**
  - selfhost/src/tools/changeset*.nra
  - packages/changesets/**
  - .changeset/**
  - packages/http/CHANGELOG.md
shared: [selfhost/src/main.nra, selfhost/src/driver/workspace.nra, selfhost/src/driver/manifest.nra, narra.toml, docs/guide/**, compiler/README.md]
reserves: []
provides: []
depends_on: []
---

# narrac changeset: workspace releases in the compiler

## Goal

Move the `packages/changesets` tool into narrac as `narrac changeset add | status | version | tag`. narrac already defines a package release: its resolver reads `version` from `narra.toml` and looks up the tag `<name>/v<version>`. The command that makes those versions and tags belongs with it, and every Narra workspace gets it, not only this repo.

Maintainer decision, 2026-12-05: "do it", after the comparison that Cargo keeps `cargo publish` in core because the registry is its release, and here the tag is the release.

## Design

- Same commands, arguments, files and behavior as `packages/changesets/README.md` (add, status, version, tag; `.changeset/<words>.md`; CHANGELOG.md per member; `<name>/v<version>` tags, never pushed). Only the entry point changes: `narrac changeset <command>`.
- Members and dependencies come from narrac's own workspace and manifest code (`selfhost/src/driver/workspace.nra`, `manifest.nra`), not a second parser.
- `tag` tags every member whose version has no tag yet, whoever set the version, as `changeset publish` does for the registry.
- `packages/changesets` is removed, with no shim. The root `narra.toml` drops it from `members`.

## Acceptance

- [ ] `narrac changeset --help` and each command's `--help`; wrong arguments exit 2 with the usage.
- [ ] The checks of `packages/changesets` (parse, commands, version, tag) move to the compiler's test runner and pass.
- [ ] Workspace members come from narrac's workspace code; no second `narra.toml` parser.
- [ ] Guide and reference document the commands; `compiler/README.md` lists them.
- [ ] This repo uses it: `.changeset/` holds a `websocket:patch` changeset for "use http 0.2.0", and `packages/http/CHANGELOG.md` has the 0.2.0 entry written by hand (http was bumped by hand in PR #175).
- [ ] Seed regenerated; `sh scripts/test.sh` passes.
