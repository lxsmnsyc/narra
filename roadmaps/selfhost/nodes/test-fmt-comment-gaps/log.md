# Log

- Branch feat/test-fmt-comment-gaps reset to feat/batch-28 (277a146e). Work did not exist yet.
- Design: new suite `fmt-comments` (selfhost/tests/src/fmtcomments.nra). Gaps are token starts from `narrac <file>`; variants `/* c */` and `// c\n`; line variant skipped when the parse tree changes.
- Shared change: fmtstable.nra exports `checkFormatted` (new parameter `movingFile`) and `stripPositions`.
- Pre-fix compiler: worktree at d6bd1e70 (parent of PR #169 merge), built into scratch-prefix/out.
- Resumed after crash. Suite kept path-hash sampling (no std/random). Cut sampling (stride 96, 5 or 3 gaps per file) to keep time small; 124 cases.
- Proof base d6bd1e70: `NARRAC=scratch-prefix/out/narrac sh scripts/test.sh --suite fmt-comments` FAIL (19 variants). Branch: `NARRAC=out/narrac ... --suite fmt-comments` PASS, 124 cases, 27s with runner build.
- Real fmt bugs still on the branch are listed in KNOWN_FAILURES (about 60); not fixed here.
- Full `sh scripts/test.sh` on branch: PASS, 11541 cases in 294s (machine shared with other workers).
