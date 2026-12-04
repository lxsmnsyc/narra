# Outcome: test-differential

## Built

- `scripts/differential.sh <base-ref> [rounds]`: builds narrac at the ref (`git archive` + bootstrap) and at the working tree, builds the generator tool, runs it on JOBS processes, then compares every `testdata/**/*.nra` file. Exit 0 no difference, 1 differences, 2 setup failure.
- `scripts/differential/` (`narra.toml`, `src/main.nra`): the generated-program half. The script copies it and `selfhost/tests/src/gendecls.nra` into a scratch package, so the generator stays in one place. Program n has seed `SEED + n`. Both compilers run `check` and, when it checks clean, `emit` (the C) on the same path. Most generated programs have invalid types on purpose and stop at `check`: 30 of 200 (seeds 1 to 200) check clean and reach `emit`, up from 0 of 200 before the generator change. Generated programs are never run. A difference is shrunk with `shrinkProgram` (same command kind kept) and printed with its seed.
- `scripts/differential/compare-file.sh`: same comparison for one sample file (exit code, stdout, stderr of `check` and `emit`; `run` too with `DIFFERENTIAL_RUN=1` for files with `export function run`, the entry; the first version grepped for `function main`, which no testdata file has, so no run was ever compared. Checked on `testdata/distinct_traits.nra` with a wrapper that changes `run` output: reported).
- The generator is built with the old compiler, so a broken new compiler cannot break the runner. A base ref that starts with `-` is refused. Ctrl-C and `kill` stop the background jobs and remove the scratch folder.
- Env: `JOBS`, `SEED`, `OLD_NARRAC`, `NEW_NARRAC` (skip a build), `DIFFERENTIAL_RUN`, `DIFFERENTIAL_SAMPLES=0`.
- Rule added to `roadmaps/selfhost/CLAUDE.md`: a node that changes checker or emitter analysis, or skips work for speed, runs it. It compares `check` and `emit` on generated programs and testdata; `run` output only with `DIFFERENTIAL_RUN=1`, on testdata files.
- Not in `test.sh`: adds 0 s there.

## Proof

- Same base against itself (before the review fixes, `emit` was reached by almost no generated program): `sh scripts/differential.sh HEAD 5000`: 5000 generated programs, 0 differences; 2165 testdata files, 0 differences; 3 min 47 s on 8 jobs (includes two bootstraps).
- Planted change: copy of the tree with the E0509 report in `selfhost/src/check/traits.nra` (cannot derive X for Y: field does not implement) commented out, built and passed as `NEW_NARRAC`. `OLD_NARRAC=out/narrac NEW_NARRAC=<planted> DIFFERENTIAL_SAMPLES=0 sh scripts/differential.sh HEAD 200` reported differences from seed 1, e.g. shrunk to `enum item1 derives Equatable { V1(f0: item0) }` with old `cannot derive Equatable ... does not implement Equatable` against new `item1 does not implement Equatable`.

## Deviations

- `selfhost/tests/src/gendecls.nra` (shared with `nopanic`) changed: the `use<N>` functions are `export`, return text built from every value they compute, and the program imports `Shape` and `Hash` when a declaration derives them. Before, each use had unread locals, an unimported `Shape` and unused private functions, so 0 of 200 programs checked clean; now 30 of 200 do. `nopanic` passes on the branch compiler and still fails (segmentation fault) on the compiler built from f5f7fda1, from before #165.
- `roadmaps/selfhost/CLAUDE.md` edited (the brief's third criterion names it).
- The tool lives as a Narra package copied at run time instead of an import of `testrunner/gendecls`, because a second package cannot import the runner without a manifest change.

## Stubs left

- Generated programs have no `main` and no function bodies beyond the generated `use<N>` calls, so run output is compared only for testdata samples (opt-in, `DIFFERENTIAL_RUN=1`; not run here, one C build per sample).

## Gotchas

- `run(arguments)` gets the program name at index 0.
- Shrunk output may show a different diagnostic than the first report: the shrink keeps the command that differs, not the exact message.

## Proposed learnings

- None.

## Verification

- `out/narrac fmt scripts/differential/src/main.nra`: clean.
- Full `sh scripts/test.sh`: see the final report.

## Size

- Estimated M, actual M. Risk low.
