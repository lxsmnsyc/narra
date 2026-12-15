---
id: release-v033
title: "Release v0.3.3"
status: active
priority: must
type: release
story: 
early: false
outline: false
milestone: v033
target:
ship: pr
land: auto
from: maintainer request, 2026-12-15
size: S
risk: high
spike: false
hypothesis:
verify: 
exclusive: []
fulfilled_by:
gate: true
added: 2026-12-15
spent:
owns:
  - roadmaps/selfhost/nodes/release-v033/**
shared: []
reserves: []
provides: []
depends_on: []
---

# Release v0.3.3

## Goal

Ship v0.3.3 with the fixes of #178 to #184 and the package patches (http 0.2.1, websocket 0.1.2, yaml 0.1.1), the old way: a manual `release.yml` test run on main, then the maintainer approves the `v0.3.3` tag and the package tags.

## Acceptance

- [ ] Test run of `release.yml` on main passes every build and smoke job.
- [ ] Tags `v0.3.3`, `http/v0.2.1`, `websocket/v0.1.2`, `yaml/v0.1.1` pushed after the maintainer says yes.
- [ ] The release run publishes 17 assets as latest, and a fresh install from `releases/latest/download/install.sh` prints `0.3.3`.
