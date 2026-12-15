---
id: import-aliases-std-docs
title: "Lowercase import aliases in std, packages, examples, docs and samples"
status: dropped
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
size: L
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
  - roadmaps/selfhost/nodes/import-aliases-std-docs/**
  - std/**
  - testdata/**
  - docs/**
  - SPEC.md
  - skills/**
  - website/**
  - bench/**
  - examples/**
shared:
  - packages/**
  - scripts/**
  - selfhost/src/std/stdtext.nra
  - selfhost/src/runtime/**
reserves: []
provides: []
depends_on:
  - on: import-aliases-compiler
    kind: hard
    why: "same rewrite script; testdata goldens of the compiler suites settle first"
  - on: layout-packages
    kind: hard
    why: "package files move first"
---

# Lowercase import aliases in std, packages, examples, docs and samples

## Goal

Same rewrite as `import-aliases-compiler` for `std/src`, `std/tests`, `packages/`, `examples/`, `bench/`, `scripts/`, `testdata/` (regenerate the goldens that shift, and check each shifted `.err` golden differs only in columns or names), `docs/guide`, `docs/reference`, `SPEC.md` code blocks, `skills/`, the website samples and the `narrac new` templates. Generated std docs follow from their sources (`--suite generated --update`).

## Acceptance

- [ ] No PascalCase namespace alias left in the repo outside history files (CHANGELOGs, roadmap logs).
- [ ] `sh scripts/test.sh` passes; `guide` and `spec` suites pass; website builds (`pnpm build` in `website/`).

## Dropped (2026-12-15)

The maintainer chose to keep the PascalCase aliases in place (`import * as Arrays from "std/array"`): camelCase would have been the convention, but the rewrite (about 3,700 imports) is not worth it now.
