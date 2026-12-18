---
id: layout-stale-names
title: "Old file and module names left in comments after the moves"
status: active
priority: should
type: feature
story: file-layout-restructure
early: false
outline: false
milestone: layout
target:
ship: auto
land: auto
from: maintainer request, 2026-12-15
size: S
risk: low
spike: false
hypothesis:
verify: sh scripts/test.sh
exclusive: []
fulfilled_by:
gate: false
added: 2026-12-15
spent:
owns:
  - roadmaps/selfhost/nodes/layout-stale-names/**
  - selfhost/runtime/**
  - selfhost/src/runtime/**
shared:
  - selfhost/src/**
  - seed/narrac.c
reserves: []
provides: []
depends_on:
  - on: layout-tests-scripts
    kind: hard
    why: "runs after the last move"
  - on: layout-packages
    kind: hard
    why: "runs after the last move"
---

# Old file and module names left in comments after the moves

## Goal

After every move of the story has landed, comments still name old files and module stems: the runtime C comments (`selfhost/runtime/runtime.h:757`, `runtime_map.h:1`, `std_async.c:4`, `std_async.c:399` name `emitgenerators.nra`, `emitmaps.nra`, `emitasync.nra`, `emitasyncgenerators.nra`), and stems without `.nra` that the move scripts missed (`emit/maps.nra:5` `emittraits`, `emit/std.nra:68` `stdstring`, `std/helpers/check.nra:1` and `std/helpers/emit.nra:1` `stdarray, stdmap...`, `std/modules/sized.nra:140` panic text `stdsized:`). The tools, driver, tests and packages moves may leave more of the same kind. Rewrite them to the new paths, regenerate the runtime text (`--suite generated --update`) and the seed. The runtime comments are copied into emitted C, so only comment text in emitted C changes.

## Acceptance

- [ ] A grep for every old name of the map (full path, bare `<name>.nra` and bare stem) over tracked files outside `roadmaps/` and `seed/` finds nothing, except runtime panic text kept on purpose (listed in the outcome).
- [ ] `sh scripts/test.sh` passes; fixed point; differential reports no diagnostic difference.
