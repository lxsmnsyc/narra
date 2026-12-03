# Outcome: test-apply-fix-oracle

## Built

- `selfhost/tests/src/fixoracle.nra`: suite `fix-oracle`, registered in `selfhost/tests/src/registry.nra` (one import and one Suite entry).
- Cases: every `.nra` of `testdata/errors`, `testdata/habits` and `testdata/diagnostics`, every folder of `testdata/packages/errors`, and one `known-failures` case. None of the three sample folders has subfolders (checked with `find -type d`), so the flat listing covers them.
- For each diagnostic of `check --json` that has fixes, and each fix: `apply-fix --diagnostic D --fix F` on a scratch copy, written over the copy, checked again, copy restored. The oracle:
  1. the result parses and checks (a parse error shows as a new diagnostic);
  2. the diagnostic (same code and message) occurs fewer times than before;
  3. the diagnostics with that code and message offer the fix title fewer times than before (catches the #166 cases, where a fix leaves its own diagnostic and offer in place);
  4. no other diagnostic (code and message) occurs more often than before.
- `LATE_CODES` (E0921, E0922, E0946, E0947, E1510) are lints the checker reports only when nothing else is wrong. A late code that appears after a fix does not count as new only when the file had another, non-late error before the fix. A fix that creates one in an otherwise clean file fails.
- `KNOWN_FAILURES`: entries keyed by case, diagnostic code and fix title, each with a reason. An entry that no longer matches a failure fails its case, and the `known-failures` case fails when an entry names a case that does not exist. Two entries, below.
- A package case that offers fixes but runs none (every diagnostic is in a dependency file) fails with that message.
- Compiler fixes for a statement-level `;` (lexer, `buildStatementSemicolonFix`): a `;` with nothing, a comment or `}` after it on the line is removed; a `;` followed by a name and a colon (struct literal fields) becomes a comma; any other code after it moves to its own line ("replace the semicolon with a line break"). A `;` inside brackets (`add(1; 2)`) becomes a comma, reached through the parser (`buildSemicolonToCommaFix`). Habits samples `semicolon_call`, `semicolon_statement` and `semicolon_field` cover the three; their goldens show the fix texts.
- Review fixes to the statement `;` fix: a name and a colon followed by `for` or `while` is a loop label, so it gets the line break and not the comma (`semicolon_label`). A `/* ... */` after the `;` is skipped, with the blanks behind it, and the code after it decides; only `//` (or an unclosed `/*`) gives "remove the semicolon" at once (`semicolon_block_comment`). The blank between a name and its colon may be a tab. The line break fix repeats the leading blanks of the line that held the `;`.
- `KNOWN_FAILURES` entries also carry the text the failure must contain, so a different failure of the same fix is not hidden.
- The full set runs in about 26 s on 8 jobs, so no seeded sampling or env var was added.

## Proof

- base: commit 0fcbc644 (parent of fix commit 612006de, PR #167), compiler built with `sh selfhost/bootstrap.sh` from a detached worktree. Command: `NARRAC=scratch-prefix/out/narrac sh scripts/test.sh --suite fix-oracle --filter <name>`. Results on base: `--filter habits/mutable_read_in_args` FAIL (E0929 same fix offered again), `--filter errors/unused_yield_binding` FAIL (E0921 `Rename to _input` gives E0013).
- branch: `NARRAC=out2/narrac sh scripts/test.sh --suite fix-oracle`: PASS, 977 cases. Full `sh scripts/test.sh`: PASS, 12406 cases in 388s.

## Broken fixes found

- E0003 on `add(1; 2)`: the fix removed the semicolon and left `add(1 2)`. Fixed (see Built).
- E0003 on `const a = 1; const b = 2`: the fix gave `const a = 1 const b = 2`. Now a line break.
- E0003 on `P { x: 1; y: 2 }`: the fix gave `P { x: 1 y: 2 }`. Now a comma.

## Known failures that are not broken fixes

- `errors/prelude_value.nra`, E0908 `import std/array`: the import shows E1013 (`Arrays.length` used as a value), which the missing import hid.
- `diagnostics/ts_number.nra`, E0113 `use f64`: the type name is replaced; `double(1)` then passes an int where an f64 is wanted (E0119, no fix). Only the author can turn the argument into a float. The entry matches that message only.

## Deviations

- `selfhost/tests/src/registry.nra` is outside the owned paths; the suite needs one import and one entry there.
- `selfhost/src/driver/fixes.nra` (shared), `selfhost/src/syntax/parser.nra` and `selfhost/src/syntax/lexer.nra` changed for the E0003 fixes. The lexer chooses the fix by looking at the text after the `;`: a heuristic (a name and a colon means struct literal fields; a shorthand field `P { x; y }` gets a line break). The moved line gets the indentation of the line that held the `;`; `narrac fmt` still fixes the rest. A label before a loop is told apart by the word after the colon (`for` or `while`, the only loops a label can precede).
- `seed/narrac.c` is not regenerated (older than the source already; the changes use no new feature).
- Places are not mapped through the edit. Diagnostics are matched by code and message (messages name the identifiers). A fix that moves a diagnostic onto an equal-message diagnostic elsewhere could pass.
- No seeded sampling: the whole set fits the budget.

## Stubs left

- None.

## Gotchas

- `mktemp` can fail with "Resource temporarily unavailable" when the machine is overloaded; rerun.
- Fixes in a dependency's file are skipped and counted; a package case where none ran fails.

## Proposed learnings

- A new fix needs a sample under `testdata/errors` or `testdata/diagnostics`; the `fix-oracle` suite then checks it with no extra code | the oracle runs over every sample | testdata | yes

## Verification

- Commands and results are under Proof.

## Size

- Estimated M, actual M.
- Risk estimated medium, measured low: test code, one registry entry and a two-line fix change.
