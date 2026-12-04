# Outcome: fmt-comment-fixed-point

## Built

- Doc printer (`fmtdoc.nra`): `Doc.OpenLine` and `Doc.OpenSoftLine`. Line comments that wait for the end of a header line are printed as the first lines inside the block that follows (`printBraces`, `printEmptyBraces`, `printBracketed`). This is G3 (22 entries in `KNOWN_FAILURES`, plus the same cause in `generator_bound_nested`, `comment_empty_map` and others).
- Doc printer: a block comment that comes while a line comment waits for the end of the line is queued behind it, on a line of its own, so comments keep their order (this was a "comment not printed" error).
- G7: `isFollowedByOperator` (`trivia.nra`) skips a following block comment instead of reading its `/` as an operator; the parser ends the first type of a split `>>` before the second `>` (`splitIndex`, `parser.nra`); `isBracketed` (`fmtexprs.nra`) skips comments before a map key.
- G6 and `shared_write_scope_end_copy_replaced.nra 21:51`: `printBinaryChain` hoists line comments inside an operand (behind a name, a dot) out of the chain when they are the only comments in it; `printAlternatives` does the same for the last alternative.
- Dropped comments (the four of the brief): a comment between an attribute and `extern` (`printAttribute`, `moveTrailingToDangling`, and an attribute is no longer the preceding node of a comment after its own range); a line comment after `import * as` with a later comment (`hasDanglingLineComment`); a comment on its own line before `,` (`isBeforeCloser` looks past a comma); a line comment in a returned ternary (`takeTernaryComments`: every comment of the statement moves above it when one of them is a line comment).
- Attachment (`trivia.nra`): a comment inside the parentheses written around the next node, or right after `(` or `[`, leads that node. A comment after `from` of an extern block that is followed by comments of the library name joins them (`printExternBlock`), and a leading comment that follows a moved one moves with it (`moveLineCommentsToTrailing`). `hoistTrailingComments` puts a block comment after a line comment on its own line.
- `fmtcomments.nra`: `KNOWN_FAILURES` went from 27 entries to 2 (one position, block and line comment).
- Goldens: new `testdata/fmt/comment_dropped_positions` and `comment_fixed_point` (`.nra`, `.fmt`); changed `comment_paren_ends.fmt`, `comment_import_lines.fmt`, `comment_callee_paren.fmt` (the comment stays with its node, for example `extern {` then `// after the brace` inside the block).
- Seed regenerated (`sh scripts/seed-update.sh`). `compiler/README.md` fmt notes updated.

## Proof

- base d0c2fbf7 with the 27 entries removed, `NARRAC=out/narrac sh scripts/test.sh --suite fmt-comments`: FAIL, 10 files (for example `generator_bound_nested.nra 8:35 line`: formatting twice differs).
- branch: the same suite passes with 2 entries.
- The four dropped positions of the brief fail on base with `error <stdin>:...: comment not printed` (`comment_import_lines.nra 9:1`, `4:22`, `comment_line_between_parts.nra 4:1`, `comment_before_tokens.nra 6:18`) and format on the branch. `testdata/fmt/comment_dropped_positions.nra` shows them: base prints `error <stdin>:1:13: comment not printed: // after as`.
- Exhaustive run (own script, every gap, block and line comment; checks: fmt exits 0, second run equal, tree equal) over the 51 `testdata/fmt/comment_*` samples that existed on main, without the 11 `comment_label` rows that are a false positive of the script: base 93 failing positions (39 fmt errors, 53 second run differs, 1 tree differs); branch 32 (3 fmt errors, 28 second run differs, 1 tree differs).

## Deviations

- `KNOWN_FAILURES` is not empty and the exhaustive run is not clean. Two entries stay (G8, `comment_paren_ends.nra 4:4`, block and line). I did not check what oxfmt does for it, so the entry says "open", not that oxfmt drops the comment.
- Outside the owned paths: `selfhost/src/syntax/trivia.nra` and `parser.nra` (attachment, split `>>`), `selfhost/tests/src/fmtcomments.nra` (shared). The seed is regenerated in this node, as the task said.

## Stubs left

Positions still found by the exhaustive run, not in `KNOWN_FAILURES` (only the one in the default sample is):

- fmt refuses (no comment is lost on disk, fmt exits 1): `comment_for_head_line.nra 5:11 block` (output does not parse), `comment_paren_conditional.nra 16:8 line` (output does not parse), `comment_paren_expr.nra 8:5 block` (`comment not printed: // d`).
- Second run differs: `comment_before_tokens.nra 12:11`, `comment_callee_paren.nra 8:12, 8:13, 9:7`, `comment_extern_from.nra 14:4`, `comment_is_subject.nra 3:8, 5:5, 5:8`, `comment_line_between_parts.nra 28:37 (block and line), 29:1`, `comment_paren_conditional.nra` (6 positions), `comment_paren_ends.nra 4:4`, `comment_paren_expr.nra` (9 positions), `comment_bracket_return.nra 14:11` (tree differs).
- The two new samples have 58 positions of the same families (a comment inserted next to a comment the sample already has). They are not in the default sample except as covered by the passing suite.
- Cause shared by most: a line comment waits for the end of the line and a second comment next to it lands on another line or anchor on the second run. The order guard keeps the order but the moved comment attaches elsewhere when read again.

## Gotchas

- `Doc.OpenLine` ignores a hard line at the start of the moved suffix, so a suffix that starts with a line break does not leave a blank line.
- `getEndPos` of the first type of a split `>>` is only changed when trivia is collected.
- `fmt-comments` prints only the first failure of a file in its summary line list per run of the replay; use `NARRA_FMT_COMMENTS_GAPS=-1 ... --filter <file>` to see more.

## Proposed learnings

- A comment kind that waits for the end of the line needs a place where the printer puts it that the parser reads back to the same anchor; the exhaustive runs find the ones that do not.

## Verification

- `sh selfhost/bootstrap.sh out`: fixed point holds.
- `out/narrac fmt --check .`: clean.
- Base and branch `fmt --stdin` over 2287 `.nra` files: only the 3 changed and 2 new golden samples differ.
- `--suite fmt`, `--suite fmt-stable`, `--suite fmt-comments`: pass.
- Full `sh scripts/test.sh`: `PASS, 12610 cases`.

## Size

- Estimated M, actual L.
- Risk estimated medium, measured medium: the printer and the comment attachment run for every file; no comment-free output changed.
