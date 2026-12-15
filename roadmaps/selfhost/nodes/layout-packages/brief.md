---
id: layout-packages
title: "Move the files of the first-party packages"
status: active
priority: should
type: feature
story: file-layout-restructure
early: false
outline: false
milestone: layout
target:
ship: commit
land: auto
from: maintainer request, 2026-12-15
size: M
risk: medium
spike: false
hypothesis:
verify: sh scripts/test.sh
exclusive: []
fulfilled_by:
gate: false
added: 2026-12-15
spent:
owns:
  - roadmaps/selfhost/nodes/layout-packages/**
  - packages/**
  - examples/**
  - .changeset/**
shared: []
reserves: []
provides: []
depends_on:
  - on: layout-map
    kind: contract
    via: file-layout
---

# Move the files of the first-party packages

## Goal

Apply `contracts/file-layout.md` to `packages/{http,websocket,yaml}/src` and `examples/*`. Module paths are part of the packages' public API (`import * as cookie from "http/cookie"`): the map says which public module paths stay. A moved public module is a breaking change, so it needs a `narrac changeset add <pkg>:minor` (0.x) and README updates. Renames of check files are internal.

## Acceptance

- [ ] `narrac run -sanitize packages/<name>` passes for each package; `sh scripts/test.sh` passes.
- [ ] A changeset for each package whose public module paths changed; none otherwise.
