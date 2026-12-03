# Log

- Branch feat/fmt-comment-drops-a reset to feat/batch-28 (3572bbda).
- Proof: `sh selfhost/bootstrap.sh out`, 35 entries of G1 (14), G4 (17), G5 (4) removed from `KNOWN_FAILURES`, then `NARRAC=out/narrac sh scripts/test.sh --suite fmt-comments` at 3572bbda: FAIL, 11 variants in 7 files (`comment_target_attribute.nra 11:20`, `comment_list_empty.nra 1:11`, `comment_paren_binary.nra 5:4`, `6:8`, `type_uses_parens_w40.nra 5:34`, `trivia_comments.nra 37:10`, `comment_callee_paren.nra 9:2`, `panics_with_other_message.nra 12:6`). The other removed entries are not reached by the sampling of that seed; the `known-failures` case checked them before the removal.
- Fixes: header comments (G1), empty parameter list comments (G4 part, with attribute), comments after the callee's `(` (G4), a line comment ends its line in the doc writer (G4), statement block comment waits behind line comments (G4), empty function type (G5).
- The writer rule also fixed 16 entries of G2, G3, G7, G8; they are removed from `KNOWN_FAILURES`.
- Full `sh scripts/test.sh` at the end: PASS, 12570 cases in 369s.
