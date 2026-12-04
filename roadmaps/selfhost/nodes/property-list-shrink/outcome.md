# Outcome: property-list-shrink

## Built

- `std/src/test__property.nra`, no change to the Interface:
  - `list` and `string` first draw one choice, the typical length of that list, from `0` to `1.5 * maxLength`. It sets the span of each "one more item?" choice (span n continues with chance (n - 1) / n). Lengths spread over `0..maxLength` and average about `maxLength / 2`. Still one continue-choice per item.
  - Each list item records its tape start and end (a chain of cells, like the choices), so the `Draw` knows every item's choices at every nesting level. `Run` and `Shrinker` carry the spans of the tape they hold.
  - The shrinker first deletes runs of neighbouring items (chunks of n/2, n/4, ... 2 siblings, each size from the end of the tape), then single items (largest span first, among equal sizes from the end of the tape), re-reading the spans after each kept edit. Then the old choice-level passes. A candidate is kept only when the tape gets strictly smaller, as before.
- Doc comments of `list` and `string` describe the length spread. Regenerated `selfhost/src/std/stdtext.nra` and `docs/reference/std/test/property.md`.
- Guide `docs/guide/10-effects-and-testing.md`: the sample output now reads "shrunk in 12 steps", with the explanation adjusted, and a note on lengths.
- Tests in `std/tests/property.nra`: `checkListLengthsSpread`, `checkNestedListShrinks`, `checkLongListShrinks`, `checkOperationsShrink`.

## Proof

- base (cb82184a), `out/narrac run` on the tests with a non-panicking `expect`:
  - lengths of `list(maxLength: 700)` over 200 seeds: average 9, longest 48 (wanted 300 to 400): falls short.
  - operations (three choices per item, add 7 then remove 7): shrinks to 16 operations, wanted 2: stops above the minimum.
  - nested ints `[[7, 7]]`: passes on base (33 steps); flat 600 ints `[7, 7]`: passes on base (8 steps). They pass only because old lists are short (about 9 items).
- branch: average 357, longest 700; operations `[#[0, 7], #[1, 7]]` (407 steps, `maxShrinks: 5000`); nested `[[7, 7]]` (41 steps, 182 calls, default `maxShrinks`); long flat `[7, 7]` (21 steps, 86 calls, default `maxShrinks`). Before the chunk phase (items one by one): flat 607 steps and about 600 calls with `maxShrinks: 5000`, and 100 items left under the default; nested 85 steps; operations 407 steps. After: operations `[#[0, 7], #[1, 7]]` 22 steps, 103 calls. "No element above 10": 63 calls and 27 steps before, 50 calls and 12 steps after.

## Result

Not an experiment node. Cost per choice, `-release`, one round of N `int` draws: about 30 ns at 10,000,000 draws (whole run 0.6 s, compile included), flat against 1,000,000. The choice path is unchanged; an item adds one chain link at the end of the item, O(1). Item search in the shrinker scans the spans once per attempt (O(items) per call, not per choice).

## Deviations

- The "no element above 10" bounds are now `shrinks < 20` and calls `< 70` (measured 12 and 50).
- The nested and flat integer tests pass on base too (see Proof); the operations test is the one that reproduces the stuck shrink.

## Stubs left

- None.

## Gotchas

- A list item's choices need not be a multiple of 8, 4, 2 or 1 apart: that is why choice-span passes alone got stuck on items of 3 choices.
- Changing `std/src/test__property.nra` needs `--suite generated --update` and a bootstrap before `narrac` sees it.
- Deleting items one at a time costs one property call per item (a flat 600-item list ended at 100 items under the default `maxShrinks`). Chunks of neighbouring items cost about O(k log n) calls.

## Behavior line for the contract

`list` and `string` first draw one choice for the typical length of the list, from 0 to 1.5 times `maxLength`, then one "one more item?" choice per item. So lengths spread over `0..maxLength`, averaging about `maxLength / 2`. The shrinker first deletes whole items and runs of neighbouring items, largest first, at every nesting level. It keeps an edit only when the tape gets strictly smaller.

## Proposed learnings

- A shrinker pass that deletes fixed-size spans of choices cannot remove items with other widths | record item boundaries on the tape | std | yes

## Verification

- `--suite std-tests` 28 cases (with `checkLongListShrinksInFewCalls`), `--suite generated` 28, `--suite sources` 1: pass.
- `out/narrac fmt` on the edited `.nra` files.
- `sh scripts/test.sh`: `test.sh: PASS, 12600 cases in 705s`.

## Size

- Estimated M, actual M.
- Risk estimated medium, measured medium. The cost per choice is flat. The open risk is the longer lists in every user of `list`: tests run more work per round.
