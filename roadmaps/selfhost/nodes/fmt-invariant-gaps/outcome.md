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
- `fmtcomments.nra`: `NARRA_FMT_COMMENTS_STRIDE` sets how many files outside `testdata/fmt` the suite tries (default 96, 1 for all).
- `scripts/fmt-comments-exhaustive.sh` covers every `.nra` file of testdata, not only `testdata/fmt/comment_*`, with an empty KNOWN list.
- Samples in `testdata/fmt` for every repro of the invariants report: `comment_after_derives`, `comment_after_uses`, `comment_call_named_after_arg`, `comment_const_value_line`, `comment_generic_args_line`, `comment_generic_close`, `comment_implement_for`, `comment_let_type`, `comment_map_value`, `comment_member_access`, `comment_mid_expression`, `comment_named_argument`, `comment_result_type`, `comment_ternary_before_colon`, `expr_template_crcrlf`, `expr_template_crlf_print`.

## Proof

- Base compiler (seed of origin/main), repros of the report run through `fmt --stdin` twice: 12 of the 16 comment repros change on the second run (`const_value_comment` and `mid_expr_comment` are stable on base, the other two do not parse); `len.nra` prints `x\ny` where the source prints `x\r\ny`; `cr_template.nra` loses a `\r`.
- Branch: all stable, and `len.nra` and `cr_template.nra` keep their bytes.
- `member2.nra` and `requires_comment.nra` do not parse on base or branch, so they have no sample.
- Base and branch `fmt --stdin` over every tracked `.nra` file outside `testdata/fmt`: no difference in output.
- `NARRA_FMT_COMMENTS_STRIDE=20 sh scripts/fmt-comments-exhaustive.sh`: every token gap, block and line comment, in 234 files (all 143 samples of `testdata/fmt` and one in 20 of the other files, 2197 `.nra` files in testdata): `PASS, 0 known gaps fail, no other`, 5583s. Samples over 3000 bytes or with a non-ASCII byte are skipped.
- Full `sh scripts/test.sh`: `PASS, 12802 cases in 2383s`.

## Deviations

- The sweep over all 2197 files (`NARRA_FMT_COMMENTS_STRIDE=1`, the script default) was not run: the one in 20 run took 93 minutes on a loaded 8-core machine, so a full run takes about 30 hours. The suite in `scripts/test.sh` keeps the sampled mode (all of `testdata/fmt`, one file in 96 of the rest, 4 gaps each).
- The exhaustive run skips a sample over 3000 bytes or with a non-ASCII byte, as before.

## Gotchas

- A comment printed after a token that is not a node attaches to another node when the output is read again, so one pass can move it. The multi-pass loop is what makes this a fixed point.
