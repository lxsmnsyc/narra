# Log: fmt-comment-fixed-point

- Built `out/narrac` from main (d0c2fbf7), emptied `KNOWN_FAILURES`: `--suite fmt-comments` failed in 10 files (G3 and G7 positions).
- Read the exhaustive failures the brief lists with a script (`out/exh.py`, not committed) that tries every gap with a block and a line comment and checks: fmt exits 0, a second run gives the same text, the tree is unchanged. Base: 93 failing positions over `testdata/fmt/comment_*` (the 11 `comment_label` tree rows are a false positive of the script).
- G3 root cause: a line comment in a header waits for the end of the line (`LineSuffix`), which is after the `{` of the block that follows. Read again, it is the first comment inside the block. Fix in the doc printer: `Doc.OpenLine` (a hard line after `{`) and `Doc.OpenSoftLine` (after the `(` or `[` of `printBracketed`) print the waiting suffixes below the opening, indented as the block.
- G7: `isFollowedByOperator` took the `/` of the next comment for an operator, so the first comment of a run went behind the node on its left and the others in front of the node on its right. A `>>` that closes two types was split in the token array, and the inner type ended before the comment, so the comment trailed the type instead of staying inside it (`splitIndex` in the parser). A map key written as `["a"]` lost its brackets on a second run when a comment stood after the `[` (`isBracketed` now skips comments).
- G6 and `shared_write_scope_end_copy_replaced.nra 21:51`: a line comment deep in an operand broke the binary chain on the first run only. `printBinaryChain` and `printAlternatives` take such comments out of the chain and put them after it.
- Drops: the comment after an attribute (`@target`) was a trailing comment of the attribute because its range runs up to the next token; a comment after `import * as` plus a later comment printed in the wrong order; a comment on a line of its own before `,` led the result type because `isBeforeCloser` stopped at the comma; a line comment in a returned ternary came out after a block comment that follows it.
- Order guard in the doc printer: a block comment that is about to be written while a line comment waits for the end of the line is queued behind it on a line of its own. It turns several "comment not printed" errors into output that a second run may still move.
- Goldens changed: `comment_paren_ends`, `comment_import_lines`, `comment_callee_paren` (comments stay with their node). New samples: `comment_dropped_positions`, `comment_fixed_point`.
- Compared base and branch `fmt --stdin` over 2287 `.nra` files (testdata, std, packages, examples, bench): only the three goldens above and the two new samples differ.

Second pass (coordinator follow-up):

- Rebuilt, then ran the exhaustive script again on the 51 old samples. Blocks that split a token were failing in the script only, so the suite now skips them like the script does. Base: 92 positions.
- Tree changed (1): `return (// c` / `x // t` / `).y` printed `return // c` then `x.y`. `printReturned` wraps a value that starts with a line comment in parentheses.
- fmt errors (3): `((1 // c` / `// d` / `) /* x */ + 2)` came out in the wrong order; `for await` and conditional cases with a comment before the parenthesis; fixed with the attach rule for an own-line block comment inside parentheses, `printKeptParentheses`, and the doc printer queueing every comment behind a waiting line comment.
- Also fixed while reading the new sample: dropped comments in `for (const #[a, mutable b /* c */] of xs)` and `break /* c */ label`; a callee comment that put `(` on the next line; the `uses` line break; a comment before the body brace of a function.
- Family "second comment next to a line comment that waits for the end of the line": the waiting comment goes inside the block (`OpenLine`) and every other comment moves with it, on its own line, in source order. Per node, the comment that follows a line comment moves to where a second run attaches it (next alternative, pattern, before `else`, first argument).
- oxfmt 0.66.0 (npx) on an equivalent TypeScript snippet for `comment_paren_ends.nra 4:4`: keeps the comments and is stable on a second run, so the `KNOWN_FAILURES` entries are gone.
- Left: 7 positions (see outcome.md). They need comments on the head of `for await` or on the subject of `is` to attach to nodes that do not exist.
- Compared base and branch `fmt --stdin` over 2288 files: only the seven comment samples differ.
- Full test run: `PASS, 12615 cases`.
