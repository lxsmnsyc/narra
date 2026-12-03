# Outcome: fmt-comment-drops-b

## Built

- G2 (import clause): `printImport` (`fmt.nra`) puts the dangling comments of `import * as` above the import when a line comment is followed by another comment (they cannot share a line in source order). New helper `hasLineCommentBeforeLast` (`fmtprinter.nra`). `printAttribute` takes `keepTrailing`: the attribute of an extern block prints a comment that trails it (`extern { // c` attaches there), so it is no longer lost.
- G6: a comment before the condition of a returned ternary (`return /* c */ a ? 1 : 2`). The parser turns it into an `if`; `Collector.convertedAnchors` (`trivia.nra`, set in `parser.nra`) maps the conditional's key to an anchor `w<pos of ?>`, `buildTrivia` moves its comments there, and `printTernaryChain` prints them. A comment inside a leaf pattern (`Token./* c */Plus`, `Token/* c */.Plus`) is moved to the pattern's edges by `moveDanglingToEdges` (block leads, line trails), used by `printPattern`. A comment before `match {` is fixed by the attach rule below.
- G8: `attachComments` (`trivia.nra`): an end-of-line comment right after a comment that leads the next node leads it too (order kept; fixes `else // c` after `// before else`, and `/* c */ // d` before a match arm). `withComments` (`fmtprinter.nra`): after a line comment, later trailing comments start a new line (`_b: int /* x */// c` then `, /* more */`). `printIfValue` (`fmtexprs.nra`): a line comment after the then block puts `else` on the next line.
- Lone header block comment: `takeHeaderComments` now moves any header comment above the declaration, not only when a line comment is present. Chosen placement: above the declaration (`/* c */` then `export function f() {}`). Reason: one rule for line and block comments, stable on a second run, and no new anchor between the keywords (oxfmt's `export /* c */ function` would need one per keyword).
- Goldens: `testdata/fmt/comment_import_lines`, `comment_before_tokens`, `comment_line_between_parts`, `comment_header_block` (`.nra`, `.fmt`). No existing golden changed.
- `fmtstable.nra`: `MOVING_COMMENTS` rows for `comment_import_lines.nra` (7) and `comment_header_block.nra` (3), moves made on purpose.
- `KNOWN_FAILURES`: removed 16 of G2, G6, G8 and 1 of G7 (`comment_bracket_index.nra 2:14`, fixed by the same change). Added one entry.

## Proof

- base: 4562d84a (batch-28), 17 entries of G2, G6 and G8 removed, `NARRAC=out/narrac sh scripts/test.sh --suite fmt-comments`: FAIL, 7 files, for example `comment_import_alias.nra 1:8 line` (`comment not printed: // c`), `or_pattern_is.nra 9:27 block`, `expr_comments.nra 22:25 block`, `expr_ternary_w30.nra 8:42 line` (formatting twice differs). `export /* c */ function f() {}` printed `export function f() /* c */ {}`.
- branch: same command: `PASS, 133 cases`.

## Deviations

- Added one `KNOWN_FAILURES` entry: `testdata/errors/or_pattern_is.nra 9:39 line` (G6, formatting twice differs). A line comment inside the last alternative of an or-pattern in an `is` condition (`Token.Plus is Token.Plus | Token.// c` then `Minus`). The first run breaks the alternatives, the second run reads the comment as a trailing comment of the whole `is` and prints it flat. It failed before too (the sampling did not reach it); fixing it needs the comment attached to the `is`. Kept, not fixed small.
- `fmtstable.nra` and `trivia.nra`/`parser.nra` are outside the owned paths (`fmtstable.nra` is a list append; the trivia and parser edits are the attach rule and the converted-ternary anchor). `selfhost/tests/src/fmtcomments.nra` is shared, as the brief says.

## Stubs left

- The `or_pattern_is.nra 9:39 line` entry above.

## Gotchas

- `NARRA_FMT_COMMENTS_GAPS=-1` (every gap) on the four new samples still finds failures of the same families, not in the default sampling: a comment on a line of its own before `,` in a parameter list; `else /* c */ // x` then `{` on the next line; `a ? 3 /* c */: b` moves the block comment across `:`; a block comment after the attribute of an extern block with a line comment after the brace splits across two lines on the second run; a line comment after `as` in `import` with a later line comment. They are not in `KNOWN_FAILURES`; a later node can add them or fix them.
- Comments of a returned ternary live under the anchor `w<line>:<col>` (position of the `?`), not under the expression key.
- Seed not regenerated.

## Proposed learnings

- None.

## Verification

- `sh selfhost/bootstrap.sh out`: fixed point holds.
- `out/narrac fmt --check .`: clean.
- Comment-free diff: `fmt --stdin` of the base compiler and the branch compiler over 318 files (`testdata/fmt/*.nra`, `selfhost/src/**/*.nra`): only the four new samples differ (the base fails or prints the comments elsewhere).
- `--suite fmt-comments` PASS, 133 cases; `--suite fmt-stable` PASS, 2382 cases (before the last edits to leaf patterns; the full run below covers the final tree); `--suite fmt` PASS, 113 cases; `--suite sources` PASS.
- Full `sh scripts/test.sh`: `PASS, 12590 cases in 304s`.

## Size

- Estimated M, actual M.
- Risk estimated medium, measured medium: the attach rule runs for every comment, but no existing golden changed.
