---
id: file-layout-restructure
title: "Nested, kebab-case file layout for the compiler and its tools"
status: todo
priority: should
type: refactor
story: 
early: false
outline: true
milestone:
target:
ship: pr
land: auto
from:
size: XL
risk: medium
spike: false
hypothesis:
verify: 
exclusive: []
fulfilled_by:
gate: false
added: 2026-12-06
spent:
owns: []
shared: []
reserves: []
provides: []
depends_on: []
---

# Nested, kebab-case file layout for the compiler and its tools

## Goal

The maintainer's projects (seroval, forgetti, compostate, resvelte) use kebab-case file names and folders by feature nested two or three deep (`compiler/analyze/graph.ts`, `core/utils/get-descriptive-name.ts`). The Narra compiler does not: `selfhost/src/<group>/` is one flat folder per group with run-together names (`tools/fmtgaps.nra`, `tools/fmtexprs.nra`, `tools/fmtstable.nra`, `driver/workspaceselect.nra`, `driver/depresolve.nra`, `std/stdtext.nra`), about 228 files. The test runner (`selfhost/tests/src/`), the first-party packages and `scripts/` have the same pattern.

Rename and regroup them by feature, for example `tools/fmt/gaps.nra`, `tools/fmt/expressions.nra`, `driver/dependencies/resolve.nra`, `driver/workspace/select.nra`. Module paths accept hyphens (`narrac/tools/fmt/known-limits` builds), so multi-word names are kebab-case. Imports, `CLAUDE.md`, `selfhost/CLAUDE.md`, `seed/README.md`, generated-file paths (`scripts/std/generate.nra`, the `generated` suite) and docs that name files follow the move.

## Notes for refinement

- The move is behavior-preserving: the generated C differs only where module names appear (symbol prefixes). The bootstrap fixed point and `scripts/test.sh` must pass. `git log --follow` should still track each file, so a rename gets its own commit, separate from any content change.
- Every compiler PR conflicts with this one in `seed/narrac.c` and in every touched import. Land it when no compiler PR is open, after v0.3.3. Split it into one PR per group (syntax, check, emit, std, tools, driver, runtime, tests, packages, scripts) and land them back to back.
- New files written before this lands already follow the convention in the folders they add.
