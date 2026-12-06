# Outcome: fmt-invariant-gaps

## Built

- String, character and template literal text is printed byte for byte. `normalizeLineEnds` (`fmt.nra`) rewrites CRLF to LF only outside those tokens.
- `formatSource` formats again until a pass changes nothing (at most 5 passes), so the output is a fixed point. A text that does not settle is an error.
- Comment placement, so that a second read keeps the comment where the first pass put it:
  - after `uses`, `derives`, the `:` of a named argument or map value, the `:` before a result type, `let x:`, `implement w for`;
  - inside and after generic arguments (`printTypeArguments`);
  - in a member access and a call chain;
  - a block comment before the `:` of a ternary;
  - the head of `for (;;)` (`moveLeadingToDangling`).
- `fmtstable.nra`: ten `MovingComment` rows for the new samples, whose comment attaches to another node after fmt.
- `narrac fmt-gaps <file>` (`tools/fmtgaps.nra`, a developer command that is not in `--help`): puts `/* c */` and `// c` in every token gap of a file in memory and runs the fmt-stable checks (same tree else skip, fixed point, tokens, comment texts and order, tree) in one process. It prints a block per failing gap (`line:column style kind`) and `gaps G variants V skipped S (block B, line L) failed F`.
- `fmtcomments.nra`: one `fmt-gaps` process per sample, every gap. `NARRA_FMT_COMMENTS_STRIDE` sets how many files outside `testdata/fmt` it tries (default 8, 1 for all). The per-gap sampling and its seed are gone.
- `scripts/fmt-comments-exhaustive.sh` runs `fmt-gaps` over every `.nra` file of testdata and every tracked `.nra` elsewhere and prints the totals. `fmt-gaps` also tries the gap after the last token (with and without the final line end: 5 variants) and takes `--limit N` (every k-th gap). Gap offsets walk characters, because lexer columns count characters (the old byte arithmetic was wrong for non-ASCII lines).
- Two fmt bugs that the full sweep found, fixed at the cause: a comparison (`<`, `>`) keeps its written parentheses when a comment is inside (without them `both((/* c */ low < N), N > (high))` became `both(/* c */ low<N, N>(high))`, a call with type arguments), and a `requires` condition with a leading line comment is wrapped like a return value (`requires // c` and a line break does not parse). Samples `comment_compare_parens` and `comment_requires_paren`.
- The token check (`fmtstable.nra` and `fmtgaps.nra`) treats a `(` that starts a line, follows `requires` or follows `>` as a grouping pair.
- Samples in `testdata/fmt` for every repro of the invariants report: `comment_after_derives`, `comment_after_uses`, `comment_call_named_after_arg`, `comment_const_value_line`, `comment_generic_args_line`, `comment_generic_close`, `comment_implement_for`, `comment_let_type`, `comment_map_value`, `comment_member_access`, `comment_mid_expression`, `comment_named_argument`, `comment_result_type`, `comment_ternary_before_colon`, `expr_template_crcrlf`, `expr_template_crlf_print`.

## Proof

- Base compiler (seed of origin/main), repros of the report run through `fmt --stdin` twice: 12 of the 16 comment repros change on the second run (`const_value_comment` and `mid_expr_comment` are stable on base, the other two do not parse); `len.nra` prints `x\ny` where the source prints `x\r\ny`; `cr_template.nra` loses a `\r`.
- Branch: all stable, and `len.nra` and `cr_template.nra` keep their bytes.
- `member2.nra` and `requires_comment.nra` do not parse on base or branch, so they have no sample.
- Base and branch `fmt --stdin` over every tracked `.nra` file outside `testdata/fmt`: no difference in output.
- Old and new path agree: on the compiler of the base commit (buggy fmt) plus `fmt-gaps`, the old process-based suite (`NARRA_FMT_COMMENTS_GAPS=-1`) and `fmt-gaps` report the same failing gaps for `comment_after_derives` (11), `comment_after_uses` (26), `comment_let_type` (25), `comment_generic_close` (22), `comment_map_value` (28), and none for `comment_requires`.
- Claim: at no token gap that was tried is a comment lost, reordered or unstable under fmt; one comment (block or line) per variant. Variants that change the tree are skipped.
- Final sweep (`sh scripts/fmt-comments-exhaustive.sh`, final compiler): 2638 `.nra` files (every one under testdata, every tracked one elsewhere), 201 do not parse and have no gaps; 2437 swept. 1204584 gaps (the end of the file counts as one), 384075 tried, 775461 variants, 73236 skipped because the tree changes, 702225 checked, 0 failed. No failure turned up in the widened part (75 testdata files over 3000 bytes or non-ASCII, the end-of-file gaps, 427 tracked files outside testdata), so there was no new fmt fix.
- Not swept: 820509 gaps, in 220 tracked files outside testdata that are too large for every gap (selfhost/src, packages/http/src and others; they get a fixed stride, every k-th gap plus the end, under a 12 s CPU budget per file, listed by the script). Every file under testdata gets every gap. Two comments in one file, comments inside a template or string, and other comment text are not tried.
- Time: 9244 s CPU, 1828 s wall (8 jobs, loaded machine). Every gap of every file would cost a few CPU days: one variant costs about 0.022 s * (bytes / 9700) ^ 1.4.
- Full `sh scripts/test.sh` with the regenerated seed: `PASS, 13025 cases in 542s`.

## Deviations

- The default of `scripts/test.sh` is not the full sweep: it tries every gap of all of `testdata/fmt` and of one other testdata file in eight. `sh scripts/fmt-comments-exhaustive.sh` runs all files.
- The 3000-byte and ASCII limits are gone. Large files outside testdata get a stride (see above).

## Gotchas

- A comment printed after a token that is not a node attaches to another node when the output is read again, so one pass can move it. The multi-pass loop is what makes this a fixed point.
