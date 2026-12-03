# Log: fmt-comment-drops-b

- Branch `feat/fmt-comment-drops-b` reset to `feat/batch-28` (4562d84a).
- `sh selfhost/bootstrap.sh out`: fixed point holds.
- Removed the 17 G2, G6 and G8 entries from `KNOWN_FAILURES`. `NARRAC=out/narrac sh scripts/test.sh --suite fmt-comments`: FAIL, 7 files (`comment_import_alias.nra 1:8` and `1:13`, `comment_import_alias_parts.nra 1:16`, `or_pattern_is.nra 9:27` block and line, `expr_comments.nra 22:25`, `expr_ternary_w30.nra 8:42`).
- Lone header block comment: `printf 'export /* c */ function f() {}\n' | out/narrac fmt --stdin` prints `export function f() /* c */ {}`.
- Fixes, one per cause, each checked with a replay of the gap through `fmt --stdin` twice.
- Exhaustive run (`NARRA_FMT_COMMENTS_GAPS=-1`) on the four new samples shows more failures of the same families (see outcome, Gotchas).
