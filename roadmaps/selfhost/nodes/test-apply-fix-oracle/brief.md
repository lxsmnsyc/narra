---
id: test-apply-fix-oracle
title: "apply-fix: every offered fix removes its diagnostic and is not offered again"
status: active
priority: should
type: test
story: batch-28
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
added: 2026-12-02
spent:
owns:
  - roadmaps/selfhost/nodes/test-apply-fix-oracle/**
  - selfhost/tests/src/fixoracle.nra
shared: [selfhost/tests/src/habits.nra, selfhost/tests/src/main.nra, selfhost/src/driver/fixes.nra]
reserves: []
provides: []
depends_on: []
---

# apply-fix: every offered fix removes its diagnostic and is not offered again

## Goal

Every fix that `narrac check --json` offers, on every sample that has diagnostics, is checked against an oracle: after `apply-fix --fix N` the file parses, the diagnostic the fix belongs to is gone, no new diagnostic appears, and running the same fix again is not possible (no matching fix is offered).

## Context

- `selfhost/tests/src/habits.nra` checks only the first fix of selected samples, and asks for a file that checks clean. Many files under `testdata/errors` (about 1765) have several diagnostics, so "checks clean" is the wrong oracle there.
- Issue #166 and PR #167: the E0921 rename after `const x = yield 0` printed `_const x`, and the E0929 hoist added a line on every run without removing the error.
- Fix code: `selfhost/src/driver/fixes.nra` (`applyFix`), diagnostics in `selfhost/src/driver/diagnostics.nra`.

## Design

- Inputs: `testdata/errors`, `testdata/habits` and `packages/errors`. For each diagnostic with fixes, and each fix:
  1. Apply it. The result must parse.
  2. Check the result. The diagnostic with the same code at the same mapped place must be gone, and the set of other diagnostics must not grow (compare code and message, with places mapped through the edit).
  3. The fixed file must not offer the same fix at the same place again.
- Run it in shards like the other suites; it is many `narrac` calls. Seeded sampling plus an env var for the full set if the full set is over the time budget.

## Acceptance

- [ ] The suite runs in `scripts/test.sh`.
- [ ] On 836938bd (before PR #167) it fails on the #166 cases; on the branch it passes. Recorded in the outcome.
- [ ] A fix that breaks the oracle today is fixed here when small, or listed with an issue number in a known-failures list that the suite reads.
