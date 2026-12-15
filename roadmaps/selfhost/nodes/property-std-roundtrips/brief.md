---
id: property-std-roundtrips
title: "Round-trip properties for json, toml, url, semver, float and int"
status: todo
priority: should
type: feature
story: 
early: false
outline: true
milestone: hardening
target:
ship: auto
land: auto
from: maintainer request, 2026-12-15
size: M
risk: medium
spike: false
hypothesis:
verify: 
exclusive: []
fulfilled_by:
gate: false
added: 2026-12-15
spent:
owns: []
shared: []
reserves: []
provides: []
depends_on:
  - on: file-layout-restructure
    kind: hard
    why: "the files it edits move to new paths in the restructure"
---

# Round-trip properties for json, toml, url, semver, float and int

## Goal

Property tests (std/test/property) in `std/tests/` run by the `std-tests` suite: JSON stringify/parse fixed point over random Values (control chars, U+2028, big and small floats, -0); TOML the same; Url parse/toString round trip, decode(encode), query round trip, a resolved URL re-parses to itself; Semver round trip, compare antisymmetric and transitive; Float toString/parse bit-exact; Int toString/parse in bases 10 and 16. From the test-strategy audit (2026-12-15). The invariants probes of 2026-12-07 are in the untracked `.claude/handoff/invariants/std/` of the main checkout; copy what fits, keep the default 100 rounds in `test.sh`, longer runs behind an environment variable, and a `std/tests/models/map.nra`-style planted bug that the property must catch. Probes: `json1.nra`, `toml1.nra`, `url1.nra`, `semver1.nra`, `float1.nra`, `float2.nra`.
