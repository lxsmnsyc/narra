---
id: std-property
title: "std/test/property: generators with recorded choices, search, check and shrinking"
status: active
priority: should
type: feature
story: batch-29
early: false
outline: false
milestone: p4-packages
target:
ship: auto
land: auto
from:
size: M
risk: medium
spike: false
hypothesis:
verify: sh scripts/test.sh
exclusive: []
fulfilled_by:
gate: false
added: 2026-12-04
spent:
owns:
  - roadmaps/selfhost/nodes/std-property/**
  - std/src/test__property.nra
  - std/tests/property*.nra
  - docs/guide/10-effects-and-testing.md
shared: [selfhost/src/std/stdlib.nra, scripts/std/generate.nra, docs/reference/std/README.md]
reserves: []
provides: [std-property]
depends_on: []
---

# std/test/property: generators with recorded choices, search, check and shrinking

## Goal

Build `std/test/property` exactly as `contracts/std-property.md` describes (Design, Interface, Behavior), and freeze the contract.

## Context

- Written in Narra in `std/src/test__property.nra`. Register it as a std module the way other Narra-written modules are (`std/semver`, `std/log`); the generated files (`selfhost/src/std/stdtext.nra`, `docs/reference/std/test-property.md`) come from `--suite generated --update`.
- Closures cannot take `mutable` parameters, so `Draw` is a handle whose copies share one tape (as `std/cell` does). A spike on 2026-12-04 showed a `Cell<Tape>` handle with replay works; copying the whole tape on every draw is O(n) per choice, so keep the tape's parts in a form that does not copy on each choice.
- Shrinking on the tape follows minithesis: try deleting spans (largest first), then setting each choice to 0 (its low end), then halving it, keeping any edit that still fails, until nothing is kept or `maxShrinks` calls are used. A choice is stored as its offset from `low`, so a replayed choice outside its range is clamped.
- `list` draws one "continue?" choice per item, so deleting a span of choices removes whole items.
- Test the contract tests listed in the contract, in `std/tests/property*.nra`, run by the `std-tests` suite.
- Guide: a short section in `docs/guide/10-effects-and-testing.md` after the `std/test` part, with the first Usage sample from the contract. Guide rules: stand alone, no SPEC or D-number citations, no TypeScript assumed.

## Acceptance

- [ ] `std/test/property` matches the contract's Interface. Every sample in the contract's Design compiles and does what it says.
- [ ] The contract tests pass under the sanitizers.
- [ ] A shrunk counterexample for "no element above 10" is `[11]`, and its replay line reproduces it.
- [ ] Generated files and the reference page are updated; `sh scripts/test.sh` passes.
- [ ] The contract is set to `frozen` in the outcome (the orchestrator edits the file).
