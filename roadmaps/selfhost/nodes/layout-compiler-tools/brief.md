---
id: layout-compiler-tools
title: "Move tools and driver of the compiler"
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
verify: sh scripts/test.sh && sh scripts/differential.sh main
exclusive: []
fulfilled_by:
gate: false
added: 2026-12-15
spent:
owns:
  - roadmaps/selfhost/nodes/layout-compiler-tools/**
  - selfhost/src/tools/**
  - selfhost/src/driver/**
shared:
  - seed/narrac.c
  - CLAUDE.md
  - selfhost/CLAUDE.md
  - seed/README.md
  - compiler/README.md
  - docs/reference/errors.md
reserves: []
provides: []
depends_on:
  - on: layout-compiler-core
    kind: hard
    why: "both rewrite import lines across selfhost/src and regenerate the seed"
  - on: release-automation
    kind: hard
    why: "release-automation edits tools/changeset*.nra and driver/version.nra"
---

# Move tools and driver of the compiler

## Goal

Apply `contracts/file-layout.md` to `selfhost/src/{tools,driver}` (fmt, lsp, query, audit, changeset, manifest, modules, lockfile, diagnostics, fixes). Same rules as `layout-compiler-core`: renames and import lines only, one commit per group, a seed commit at the end.

## Acceptance

- [ ] `sh scripts/test.sh` passes; fixed point holds; differential reports no diagnostic difference.
