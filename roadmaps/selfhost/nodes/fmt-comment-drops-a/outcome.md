# Outcome: fmt-comment-drops-a

## Built

- G1: `takeHeaderComments` (`fmtprinter.nra`). When a line comment sits between `export`/`async`/`function` (or `test`) and the name, all comments of that header move to lines above the declaration (the oxfmt placement). Used by `printTest` and `printFunctionWithHeader` (`fmt.nra`), which covers top-level, `implement` and trait members.
- G4:
  - `moveEmptyParenthesesComments`: comments between a function name and the `)` of an empty parameter list dangle on the function, also after an attribute (they were trailing comments of the attribute and were lost).
  - `adoptTrailingComments` takes a placement; comments after the `(` of a call with arguments lead the first argument (before, they trailed the callee and merged with a line comment before the `(`).
  - `fmtdoc.nra` writer: no text follows a line comment on its line (it starts a new line). Two comments waiting for one line end no longer merge into one.
  - `withComments`: a block comment ending a statement's line waits behind the line comments that came out of the statement, so the order is kept.
- G5: an empty function type prints its dangling comments inside the parentheses (`printFunctionType`).
- Goldens: `testdata/fmt/comment_declaration_keywords`, `comment_function_type_empty`, `comment_paren_ends` (`.nra` and `.fmt`).
- All 35 entries of G1 (14), G4 (17), G5 (4) are removed from `KNOWN_FAILURES`. The writer rule also fixed 16 entries of other groups (G2 5, G3 7, G7 1, G8 3); they are removed too, because the `known-failures` case fails on stale entries.

## Proof

- base: 3572bbda (batch-28), 35 entries of G1, G4 and G5 removed, `NARRAC=out/narrac sh scripts/test.sh --suite fmt-comments`: FAIL, 11 variants in 7 files (for example `comment_target_attribute.nra 11:20`, `trivia_comments.nra 37:10` `function // c` output does not parse, `type_uses_parens_w40.nra 5:34`).
- branch: same command on this branch's compiler: `PASS, 129 cases`.

## Deviations

- `selfhost/tests/src/fmtstable.nra` got `MOVING_COMMENTS` entries for the new goldens (the header comments move to the declaration by design). It is outside the brief's owned paths; the change is a list append.
- Entries of G2, G3, G7, G8 were removed from `KNOWN_FAILURES` (shared file) because the writer rule fixed them.

## Stubs left

- None. No G1, G4 or G5 entry stays.

## Gotchas

- A block comment in the header is only moved when a line comment is in the same header; alone it stays where the old code put it.
- Another node that edits `KNOWN_FAILURES` or `MOVING_COMMENTS` may conflict on neighbouring lines.
- The call layout `add // a` then `(` then a comment on its own line indents the comment at the level of `(`; it is stable but plain.

## Proposed learnings

- None.

## Verification

- `out2/narrac fmt` clean on edited files (formatted with the batch compiler).
- `--suite fmt-comments` PASS, 129 cases; `--suite fmt-stable` PASS, 2378 cases; `--suite fmt` PASS, 109 cases; `--suite sources` PASS.
- Full `sh scripts/test.sh`: `PASS, 12570 cases in 369s`.

## Size

- Estimated M, actual M.
- Risk estimated medium, measured medium: the writer rule touches every output, but no existing golden changed.
