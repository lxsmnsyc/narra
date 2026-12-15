---
id: layout-map
title: "Old-to-new path map and import alias rule"
status: active
priority: should
type: contract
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
verify: 
exclusive: []
fulfilled_by:
gate: false
added: 2026-12-15
spent:
owns:
  - roadmaps/selfhost/nodes/layout-map/**
  - roadmaps/selfhost/contracts/file-layout.md
shared: []
reserves: []
provides:
  - file-layout
depends_on: []
---

# Old-to-new path map and import alias rule

## Goal

Write `contracts/file-layout.md` (audience public): the full map from every current file to its new path, and the import alias rule. The maintainer approves it before any file moves.

- Folders by feature, two or three deep, kebab-case names, no run-together names: `selfhost/src/tools/fmtgaps.nra` -> `selfhost/src/tools/fmt/gaps.nra`, `driver/depresolve.nra` -> `driver/dependencies/resolve.nra`, `std/stdtext.nra` -> a folder of its own. Covers `selfhost/src`, `selfhost/tests/src`, `scripts/`, `packages/*/src` (`checkcookie.nra` -> `check/cookie.nra`). `std/src` keeps its module-path names (`test__property.nra` is how `std/test/property` is stored); say so in the contract or propose a change.
- Import aliases (maintainer, 2026-12-15): `import * as regex from "std/regex"`, lowercase and named after the module, as in Node/TypeScript, not `Arrays`, `Str`, `Options`. Shadowing is an error, so list the rule for a local that clashes (rename the local, e.g. `path` -> `filePath`). Say what happens for module names that are type names (`std/string`, `std/int`, `std/float`, `std/bool`): propose the alias and check it compiles.
- List what refers to file paths and must follow: imports, `selfhost/CLAUDE.md`, `CLAUDE.md`, `seed/README.md`, `scripts/std/generate.nra` and the `generated` suite, `compiler/README.md`, docs, roadmap briefs of open nodes (orchestrator updates those).

## Acceptance

- [ ] Every file under the listed folders appears once in the map; a script in the node folder checks it against `git ls-files`.
- [ ] The alias rule names every std module and its alias, with the clash rule.
- [ ] Maintainer approval recorded as `approved:` in the contract.
