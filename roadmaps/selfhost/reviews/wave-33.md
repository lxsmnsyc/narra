# Wave 33 report: batch-28, generated inputs for the compiler's own invariants

Batch-28 starts from `main` at 2a16a160. Local branch `feat/batch-28`, worktree `../narra-batch-28`. Maintainer request, 2026-12-02: issues #164, #165 and #166 were found only by hand-made mutations, not by `scripts/test.sh`.

## Landed

- test-check-no-panic: suite `nopanic`. Generated struct and enum declarations with derives never make `narrac check` panic, segfault or hang. The generator is `selfhost/tests/src/gendecls.nra`, seeded, with a shrinker that keeps the crash signature. On f5f7fda1 (before #165) all 8 cases fail. Fresh review: style only, fixed.
- test-std-models: model-based tests for `std/array`, `std/map`, `std/set` and `std/string`. Seeded operation lists, a shrinker, and a replay line. A planted off-by-one in a copy of Map removal is caught. Fresh review: style only, fixed.
- test-apply-fix-oracle: suite `fix-oracle`. Every offered fix on the error, habit and diagnostics samples is applied and checked: the result parses and checks, the target diagnostic goes away, the fix is not offered again, and nothing new appears. On 0fcbc644 (before #166) both #166 cases fail. The suite found broken "remove the semicolon" fixes, fixed here: a stray `;` now becomes a comma (call arguments, struct fields), a line break (more code follows, including a loop label or a block comment), or is removed. Two fresh reviews, findings fixed.
- test-fmt-comment-gaps: suite `fmt-comments`. One comment is put into a seeded sample of token gaps of each sample, and the `fmt-stable` invariants are checked. On d6bd1e70 (before #164) it fails on the #164 cases. It found 95 positions fmt got wrong, listed in `KNOWN_FAILURES` by group and failure kind. A `known-failures` case checks every entry directly.
- test-differential: `scripts/differential.sh <ref> [rounds]` builds the compiler at a ref and compares `check` and `emit` with the current one on generated programs and testdata (`run` too with `DIFFERENTIAL_RUN=1`). Not part of `test.sh`. `roadmaps/selfhost/CLAUDE.md` says when a node must run it. The review found that generated programs never checked clean, so `emit` was never compared; the generator now makes well-typed programs check clean (30 of 200 seeds).
- fmt-comment-drops-a and fmt-comment-drops-b: added mid-batch from the fmt-comments findings. fmt keeps comments after `function`/`test`/`export` (now above the declaration), inside parentheses, in empty function types, in `import`/`from`/`extern` clauses, before `match`, ternaries, or-patterns and `{`, and between arguments. 69 of the 95 entries are gone; 27 remain (22 G3, 4 G7, 1 new G6). Code without comments formats the same as before (checked over 358 files).

## Checks

- `sh scripts/test.sh`: PASS, 12590 cases, after the seed update.
- `sh selfhost/bootstrap.sh`: fixed point, seed current (regenerated in d158bce2).
- Time: the new and grown suites, each run alone with a prebuilt compiler on 8 jobs: `fmt-comments` 18 s, `fix-oracle` 7 s, `nopanic` 0 s, `std-tests` 3 s (all of it, models included), `habits` 2 s. About 30 s in all, under the 60 s target. This time figure is an estimate: the sum of single-suite runs, with no clean full-run comparison. Two full runs back to back (main 529 s, batch 793 s) ran at load averages of 15 to 17 and do not give a clean difference; CPU time grew by about 400 s across 8 cores.

## Not verified

- The interrupt trap of `scripts/differential.sh` was not exercised with a real Ctrl-C.
- `scripts/linux-check.sh` was not run.

## Process notes

- A device crash stopped wave 1. All worker worktrees survived with their uncommitted work; fresh workers resumed from each node's `log.md` and `git diff`.
- After the crash, gpg could not sign (`No pinentry`). Two workers committed unsigned with `-c commit.gpgsign=false` before being told not to; those commits were squashed into signed commits on landing. Worker briefs now say: never bypass signing, stage and report.
- Every generator suite found real bugs on first run. Schedule fix nodes for what a new suite finds in the same batch instead of only listing them.

## Still to do

- fmt-comment-fixed-point (should, next batch): 27 `KNOWN_FAILURES` entries left (22 G3, 4 G7, 1 G6), plus failures an exhaustive run finds on the new samples, six of them dropped comments.
- [ ] Push `feat/batch-28` and open its pull request.
- [ ] After it merges: set batch-28 to done in `main`'s roadmap and archive.
