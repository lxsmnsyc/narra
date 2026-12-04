# Outcome: fmt-comment-fixed-point

## Built

- Doc printer (`fmtdoc.nra`): `Doc.OpenLine` and `Doc.OpenSoftLine`. Line comments that wait for the end of a header line are printed as the first lines inside the block that follows (`printBraces`, `printEmptyBraces`, `printBracketed`). This is G3 (22 entries in `KNOWN_FAILURES`, plus the same cause in `generator_bound_nested`, `comment_empty_map` and others).
- Doc printer: a comment (`/*` or `//`) that comes while a line comment waits for the end of the line is queued behind it, on a line of its own at its own indent, and the space before it is dropped, so comments keep their order and no `a , // c` is printed. A comment that follows a line comment on the same line goes back to its own indent, not the indent of the line before.
- G7: `isFollowedByOperator` (`trivia.nra`) skips a following block comment instead of reading its `/` as an operator; the parser ends the first type of a split `>>` before the second `>` (`splitIndex`, `parser.nra`); `isBracketed` (`fmtexprs.nra`) skips comments before a map key.
- G6 and `shared_write_scope_end_copy_replaced.nra 21:51`: `printBinaryChain` hoists line comments inside an operand (behind a name, a dot, a callee) out of the chain when every later comment of the chain is hoisted too (`hoistSpineComments`); `printAlternatives` does the same for the last alternative.
- Dropped comments (the four of the brief): a comment between an attribute and `extern` (`printAttribute`, `moveTrailingToDangling`, and an attribute is no longer the preceding node of a comment after its own range); a line comment after `import * as` with a later comment (`hasDanglingLineComment`); a comment on its own line before `,` (`isBeforeCloser` looks past a comma); a line comment in a returned ternary (`takeTernaryComments`: every comment of the statement moves above it when one of them is a line comment).
- Found by the exhaustive run on the old samples and fixed in the second pass:
  - Tree changed: `return (// c` then `x // t` then `).y` was printed `return // c` and `x.y`, which ends the return. `printReturned` puts parentheses around a value that starts with a line comment (`hasLeadingLineComment`).
  - fmt refused: a comment after the closing parenthesis of `((1 // c` then `// d` then `) + 2)` (an order break); a conditional with a comment before its parentheses (`printKeptParentheses` keeps comments that stand before the parenthesis outside it).
  - Dropped: a comment in the head of `for (const #[index, mutable player /* c */] of ...)` (moved above the loop); a comment between `break` or `continue` and its label (printed after the statement, `printJump`).
  - A call whose callee has a line comment (`add // c` then `(3, 4)`, `Int // c` then `.toString(...)`) used to put the `(` on the next line, which ends the statement outside of brackets. The comment now waits for the end of the call, or, when the call holds a later comment, moves inside the parentheses (`moveSpineCommentsInside`).
  - A comment that follows a line comment behind an alternative, the subject of `is`, or the then block of an if value moves where a second run reads it (the next alternative, the pattern, before `else`): `getTrailingLineEnd`, `moveLeadingToTrailing`, `adoptTrailingComments`.
  - A line comment after `uses`, after `from`, or before the `{` of a function body goes inside the block like the other header comments (`takeLeadingAsSuffixes`, `printUses`); the hard break after `uses` is gone.
  - A line comment behind the value of a struct field waits behind the field (`printStructLiteral`), so the field does not break differently on a second run.
  - Attachment (`trivia.nra`): a comment after a comment that leads a node leads it too; a block comment inside the parentheses of a node, after a comment that trails it, trails it too.
- `fmtcomments.nra`: `KNOWN_FAILURES` went from 27 entries to 0. The suite now skips a block comment that splits a token, as it already skipped a line comment that changes the tree.
- `scripts/fmt-comments-exhaustive.sh`: the `fmt-comments` suite with every gap of every `testdata/fmt/comment_*` sample (about 4 minutes). Not part of `scripts/test.sh`.
- Goldens: new `testdata/fmt/comment_dropped_positions`, `comment_fixed_point`, `comment_known_limits` and `comment_statement_ends` (`.nra`, `.fmt`); changed `comment_paren_ends.fmt`, `comment_import_lines.fmt`, `comment_callee_paren.fmt`, `comment_uses_line.fmt` (the comment stays with its node, for example `extern {` then `// after the brace` inside the block, and `add(` then `// a` inside the parentheses).
- Seed regenerated (`sh scripts/seed-update.sh`). `compiler/README.md` fmt notes updated.

## Proof

- base d0c2fbf7 with the 27 entries removed, `NARRAC=out/narrac sh scripts/test.sh --suite fmt-comments`: FAIL, 10 files (for example `generator_bound_nested.nra 8:35 line`: formatting twice differs).
- branch: the same suite passes with an empty `KNOWN_FAILURES`.
- The four dropped positions of the brief fail on base with `error <stdin>:...: comment not printed` (`comment_import_lines.nra 9:1`, `4:22`, `comment_line_between_parts.nra 4:1`, `comment_before_tokens.nra 6:18`) and format on the branch. `testdata/fmt/comment_dropped_positions.nra` shows them.
- Tree changed (base): `return (// c` / `x // t` / `).y` formats to `return // c` and `x.y // t`, which is a `return` with no value and an expression statement. Branch: `return (` / `// c` / `x.y // t` / `)`. Sample: `comment_statement_ends.nra`; the position is `comment_bracket_return.nra 14:11 line`.
- More dropped comments on base: `for (const #[index, mutable player /* c */] of xs)` and `break /* c */ outer` both fail with `comment not printed`. Sample: `comment_statement_ends.nra` (the loop head case is covered by its exhaustive run).
- Exhaustive run (`scripts/fmt-comments-exhaustive.sh`; a script of my own that did the same, with the block comments that split a token skipped, gave the base numbers): the 51 `testdata/fmt/comment_*` samples that existed on main: base 92 failing positions (38 fmt errors, 53 second run differs, 1 tree differs); branch 1 (`comment_paren_expr.nra 20:7 line`, second run differs). The three new samples: base 909 positions, branch 6 (all in `comment_known_limits.nra`, the sample that holds the known limits; `comment_fixed_point.nra` is clean). The script takes about 4 minutes.

## Deviations

- The exhaustive run is not clean: 7 positions are left (below), 6 of them in the new `comment_known_limits` sample. `scripts/fmt-comments-exhaustive.sh` lists them as known and passes; it fails on any other gap and on a known gap that now passes. `KNOWN_FAILURES` is empty because none of them is in the default sampled run. I did not check what oxfmt does for them, except `comment_paren_ends.nra 4:4` (below).
- `comment_paren_ends.nra 4:4` was the last `KNOWN_FAILURES` entry. oxfmt 0.66.0 keeps both `// c` / `y + 1; // d` and a comment after the closing parenthesis, and both are stable on a second run (it moves the comment behind the statement and swaps their order, which fmt does not do). fmt now keeps the order and is stable too, so the entry is gone.
- Outside the owned paths: `selfhost/src/syntax/trivia.nra` and `parser.nra` (attachment, split `>>`), `selfhost/tests/src/fmtcomments.nra` and `fmtstable.nra` (shared). The seed is regenerated in this node, as the task said.

## Stubs left

Positions the exhaustive run still finds (second run differs, nothing is dropped):

- `comment_paren_expr.nra 20:7 line`: `(a + b // needed` then `) * // c` then `2`. The `// c` after the operator trails the left operand on the first run, and leads the right operand on the second, because an own-line comment inside parentheses leads the next node. Attaching a comment after an operator as leading of the right operand needs to know that the token before it is a binary operator; `i++ // c` and `import * // c` show why a character test is not enough.
- `comment_known_limits.nra 5:13, 5:14, 5:20, 5:25 block`: `for await (const pair of // after of` with a block comment in the head. The line comment stays in the head on the first run and moves into the block on the second. The `for` head has no node of its own for `await`, `(` or `of`, so the comments attach to other nodes by position.
- `comment_known_limits.nra 9:18, 9:21 block`: a block comment between the subject of `is` and the keyword, with a line comment behind the last alternative. The pattern goes to its own line on the first run and stays on the line on the second.

## Gotchas

- `Doc.OpenLine` ignores a hard line at the start of the moved suffix, so a suffix that starts with a line break does not leave a blank line.
- `getEndPos` of the first type of a split `>>` is only changed when trivia is collected.
- `fmt-comments` lists every failing gap of a file, the second and later ones indented by four spaces; `grep '^testdata'` shows only the first.
- The tree dump of `for` loops with a pattern holds a hidden name with the line and column (`__for_9_36`), so a comment that moves a loop changes the dump. `comment_label` shows this in a script that compares dumps, not in the suite.

## Proposed learnings

- A comment kind that waits for the end of the line needs a place where the printer puts it that the parser reads back to the same anchor; the exhaustive runs find the ones that do not.

## Verification

- `sh selfhost/bootstrap.sh out`: fixed point holds.
- `out/narrac fmt --check .`: clean.
- Base and branch `fmt --stdin` over 2288 `.nra` files (testdata, std, packages, examples, bench): only the comment samples listed under Built differ.
- `--suite fmt`, `--suite fmt-stable`, `--suite fmt-comments`: pass.
- Full `sh scripts/test.sh`: `PASS, 12615 cases in 744s`.

## Size

- Estimated M, actual L.
- Risk estimated medium, measured medium: the printer and the comment attachment run for every file; no comment-free output changed.
