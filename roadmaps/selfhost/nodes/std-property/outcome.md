# Outcome: std-property

## Built

- `std/test/property` in `std/src/test__property.nra`: `Draw`, `int`, `bool`, `float`, `pick`, `list`, `string`, `Failure<T>`, `search` and `check`, as in `contracts/std-property.md`. Registered through `selfhost/src/std/stdproperty.nra`, one `registerAll` line in `stdlib.nra`, and a `ModuleInfo` row in `scripts/std/generate.nra`. No seed change.
- Generated: `selfhost/src/std/stdtext.nra`, `docs/reference/std/README.md` and the page `docs/reference/std/test/property.md` (the generator puts a nested module in a folder).
- Contract tests: `std/tests/property.nra` (same seed, each choice to its low end, `[11]` for "no element above 10", `maxShrinks`, the Usage samples, the shrinker stopping when no edit makes progress, clamping on replay), `std/tests/property_replay.nra` and `std/tests/property_panics.nra` (`test` blocks with `Test.panicsWith`: `int` with `low >= high`, `pick` with an empty array, `float` with an inverted, infinite or NaN bound). `selfhost/tests/src/stdtests.nra` runs them in the `std-tests` suite; the replay case runs the program, reads the replay line, runs again with those variables and compares; the bad-environment case runs the replay program with `NARRA_PROPERTY_SEED` or `NARRA_PROPERTY_ROUNDS` set to `abc`, `0`, `-3` and `x1` and wants the panic that names the variable.
- Guide: section "Testing with generated inputs" in `docs/guide/10-effects-and-testing.md`.

How it works:

- A `Draw` holds a `Cell` for the replay tape (read only), a chain of `Link` cells for the tape being recorded, a position and the `Random` state. Copies share them.
- A choice is an offset from `low` in `[0, span)`. A replayed offset is clamped into the range; past the end of the replay tape it is 0. `list` and `string` draw one "one more?" choice per item (span 10, 0 stops, so lists average 9 items).
- Shrinking passes: drop spans of 8, 4, 2, 1 (largest first), set each choice to 0, bisect each choice between 0 and its value. Repeats until a pass keeps nothing or `maxShrinks` property calls are used. A candidate is kept only when the tape its run consumed is strictly smaller than the current tape (shorter, or the same length and lexicographically smaller); that tape replaces the current one. An edit that replays to the same tape counts as no progress.

## Proof

Not a fix node.

## Result

Not an experiment node. Measured results the brief asked for:

- Shrink of "no element above 10" on `list(int(-100, 100))`: `[11]`, in 3 kept steps and 31 property calls (the first round plus 30 shrink calls), found at round 1 (seed 1). Before the review fix (a candidate was kept whenever the property still failed, even when the tape did not change) it was 39 steps and 501 calls, because the loop ran until `maxShrinks`. Run with `narrac test`:
  `property failed after 1 rounds, shrunk in 3 steps: [11]` and `replay: NARRA_PROPERTY_SEED=1 NARRA_PROPERTY_ROUNDS=1`.
- An always-false list property with `maxShrinks: 100000` made 100001 property calls before the fix and 5 after.
- Replay: with "no element above 90" the failure is at round 4 (`[91]`, 9 steps, `replay: NARRA_PROPERTY_SEED=4 NARRA_PROPERTY_ROUNDS=1`). Running again with those two variables fails at round 1 with the same `[91]`. The `std-tests` case `property/property_replay.nra` checks this.
- Cost per choice (`-release`, one round of N `int` draws, `search` with an always-true property): 27 ns at 1,000 draws, 22 ns at 10,000, 22 ns at 100,000, 26 ns at 1,000,000. The cost is flat, so a draw is O(1): a draw allocates one `Link` and one `Cell`; the chain is read into an array once per run and freed as it is read, so a 1,000,000 choice tape does not recurse deeply.
- Shrinking a 1,000-item-limit list property to length 8: 187 us, 48 kept edits (measured before the progress fix; the count is lower now).

## Deviations

Accepted by the review:

- The contract writes effects as `uses (E, alloc)` and `: void`. The syntax is `uses E, alloc`, and a function with no result has no return type. The rows in the generated page read `uses E, F, alloc, io`. Same effects, different notation.
- `Failure.shrinks` is the number of edits kept that made the tape smaller, not the number of property calls. `maxShrinks` bounds property calls. The contract does not say which `shrinks` counts; "shrunk in 12 steps" reads as kept edits.
- The contract's third shrink step says "halving". A plain halving of 150 cannot reach 111 (the offset of 11), so the pass bisects between 0 and the value. It is a superset of halving and costs `log n` calls per choice.
- A span `high - low` that does not fit in `int` is cut to the largest `int`, so a range wider than that draws only from `low` up to `low + maxInt`. Values stay inside `[low, high)`; the `int` doc comment says so.
- `std/tests/property*.nra` needed a runner hook, so `selfhost/tests/src/stdtests.nra` (not in this node's `owns`) has new cases and helpers (replay, panics, bad environment).
- `Property.pick` returns `copy(item)` (see Gotchas), and the reference page is `docs/reference/std/test/property.md`, in a folder, because the generator nests a module by its path.

## Stubs left

- None.

## Gotchas

- Closures cannot hold a `mutable`, and E0978 rejects pushing to an array taken out of a `Cell` (it would need a `copy`, which is O(n) per choice). The linked chain of cells avoids it. A later std module that wants shared growing state can reuse the pattern.
- Source of a std module is embedded in `stdtext.nra`, so a change to `std/src/test__property.nra` needs `--suite generated --update` and a bootstrap before `narrac` sees it. A parse error there shows as `panic at src/driver/modules.nra:...: std source std/test/property: ...` with no line.
- A generator must be deterministic except through its `Draw`. Hidden randomness or clocks make the shrink runs disagree with the first run.
- `Property.pick` returns `copy(item)`: the checker rejects a result that shares a parameter without `from`, and the contract's signature has no `from`.

## Proposed learnings

- A std source module's parse errors have no position in the panic message | adding the path and line to the `modules.nra:727` panic would save a bootstrap per typo | selfhost/src/driver | no

## Verification

- `NARRAC=out/narrac sh scripts/test.sh --suite generated --update`: 28 cases pass; `--suite std-tests`: 26 cases pass (includes `property/property.nra` and `property/property_replay.nra`).
- `out/narrac run -sanitize std/tests/property.nra`: `model ok`.
- `out/narrac test` on the guide's usage sample: the reverse test passes; the "no element above 10" test fails with `[11]`.
- `out/narrac fmt` on every edited `.nra` file.
- `sh scripts/test.sh` (before the review fixes): first run failed on ten goldens that list the std modules (nine updated with `--suite errors --update` and `--suite dumps --update`, the same files the std-semver commit changed) and `programs/windows_process.nra/debug`, which passes alone and failed under load. Second run: `test.sh: PASS, 12598 cases in 501s`.
- After the review fixes: `--suite std-tests` 28 cases, `--suite generated` 28, `--suite sources` pass; `sh scripts/test.sh`: `PASS, 12600 cases in 412s`.

## Size

- Estimated M, actual M.
- Risk estimated medium, measured medium. The cost per choice was the risk; it is flat. The open risk is the shape of a recorded tape under long generators (list of lists): spans of 8 choices may not align with item boundaries, so shrinking is less complete there, never wrong.
