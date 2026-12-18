---
id: layout-compiler-root
title: "Move selfhost/ to compiler/"
status: todo
priority: should
type: feature
story:
early: false
outline: false
milestone: layout
target:
ship: pr
land: auto
from: maintainer request, 2026-12-18
size: M
risk: medium
spike: false
hypothesis:
verify: sh scripts/test.sh
exclusive: []
fulfilled_by:
gate: false
added: 2026-12-18
spent:
owns:
  - roadmaps/selfhost/nodes/layout-compiler-root/**
  - selfhost/**
  - compiler/**
  - seed/**
shared:
  - narra.toml
  - CLAUDE.md
  - roadmaps/selfhost/CLAUDE.md
  - scripts/**
  - .github/workflows/**
  - docs/**
  - website/**
  - README.md
  - CONTRIBUTING.md
reserves: []
provides: []
depends_on:
  - on: file-layout-restructure
    kind: hard
    why: "the last rename, after the nested-layout story has merged (maintainer, 2026-12-18: ship the story first, this as its own PR)"
  - on: seed-from-release
    kind: hard
    why: "with the seed out of the tree the rename regenerates no seed, and seed/ moves as a small pin"
---

# Move selfhost/ to compiler/

## Goal

Rename the compiler's folder `selfhost/` to `compiler/` as contract `file-layout` version 2 maps it: `selfhost/{src,tests,runtime}` to `compiler/{src,tests,runtime}`, `bootstrap.sh`, `narra.toml` and `CLAUDE.md` into `compiler/`, the seed pin folder `seed/` to `compiler/seed/`. `compiler/README.md` stays. The package keeps the name `narrac`, so no module path or import changes. Update every reference: the root workspace `narra.toml`, scripts, workflows (including `paths` filters), CLAUDE.md files, docs, the website, the roadmap `CLAUDE.md`, and the generated files that embed paths (`--suite generated --update`).

## Acceptance

- [ ] `selfhost/` and `seed/` no longer exist; `git log --follow` works across the rename (one `git mv` commit before edits).
- [ ] A grep for `selfhost/` over tracked files outside `roadmaps/` and `DECISIONS.md` finds nothing, except history notes kept on purpose (listed in the outcome).
- [ ] `sh compiler/bootstrap.sh out` builds from the pinned seed; `sh scripts/test.sh` passes; fixed point.
