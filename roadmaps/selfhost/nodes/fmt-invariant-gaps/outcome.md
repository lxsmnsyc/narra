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
- `scripts/fmt-comments-exhaustive.sh` runs the suite with stride 1 over every `.nra` file of testdata, with an empty KNOWN list.
- Two fmt bugs that the full sweep found, fixed at the cause: a comparison (`<`, `>`) keeps its written parentheses when a comment is inside (without them `both((/* c */ low < N), N > (high))` became `both(/* c */ low<N, N>(high))`, a call with type arguments), and a `requires` condition with a leading line comment is wrapped like a return value (`requires // c` and a line break does not parse). Samples `comment_compare_parens` and `comment_requires_paren`.
- The token check (`fmtstable.nra` and `fmtgaps.nra`) treats a `(` that starts a line, follows `requires` or follows `>` as a grouping pair.
- Samples in `testdata/fmt` for every repro of the invariants report: `comment_after_derives`, `comment_after_uses`, `comment_call_named_after_arg`, `comment_const_value_line`, `comment_generic_args_line`, `comment_generic_close`, `comment_implement_for`, `comment_let_type`, `comment_map_value`, `comment_member_access`, `comment_mid_expression`, `comment_named_argument`, `comment_result_type`, `comment_ternary_before_colon`, `expr_template_crcrlf`, `expr_template_crlf_print`.

## Proof

- Base compiler (seed of origin/main), repros of the report run through `fmt --stdin` twice: 12 of the 16 comment repros change on the second run (`const_value_comment` and `mid_expr_comment` are stable on base, the other two do not parse); `len.nra` prints `x\ny` where the source prints `x\r\ny`; `cr_template.nra` loses a `\r`.
- Branch: all stable, and `len.nra` and `cr_template.nra` keep their bytes.
- `member2.nra` and `requires_comment.nra` do not parse on base or branch, so they have no sample.
- Base and branch `fmt --stdin` over every tracked `.nra` file outside `testdata/fmt`: no difference in output.
- Old and new path agree: on the compiler of the base commit (buggy fmt) plus `fmt-gaps`, the old process-based suite (`NARRA_FMT_COMMENTS_GAPS=-1`) and `fmt-gaps` report the same failing gaps for `comment_after_derives` (11), `comment_after_uses` (26), `comment_let_type` (25), `comment_generic_close` (22), `comment_map_value` (28), and none for `comment_requires`.
- Full sweep, `fmt-gaps` over every eligible file (2130 `.nra` files of testdata that are at most 3000 bytes and ASCII; 194 of them do not parse and have no gaps): 1936 files, 229171 token gaps, 458342 variants (block and line comment), 47209 skipped because the tree changes, 411133 checked, 0 failed. The first full sweep found 45 failing variants in 6 files: the 2 fmt bugs above and a grouping-parenthesis blind spot of the token check.
- Time: the old path took 93 minutes for one file in 20, so a full run would take about 30 hours. The new full sweep took 765 s wall on a loaded machine (load 40 to 130, 8 processes at a time, 2135 s of CPU), about 1 s of CPU per file.
- Full `sh scripts/test.sh` with the regenerated seed: `PASS, 13025 cases in 595s`.

## Deviations

- The default of `scripts/test.sh` is not the full sweep (about 35 minutes of CPU): it tries every gap of all of `testdata/fmt` and of one other file in eight. `sh scripts/fmt-comments-exhaustive.sh` runs all files.
- The exhaustive run skips a sample over 3000 bytes or with a non-ASCII byte, as before.

## Gotchas

- A comment printed after a token that is not a node attaches to another node when the output is read again, so one pass can move it. The multi-pass loop is what makes this a fixed point.
