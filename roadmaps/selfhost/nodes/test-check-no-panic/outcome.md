# Outcome: test-check-no-panic

## Built

- Suite `nopanic` in `selfhost/tests/src/nopanic.nra`, registered in `selfhost/tests/src/registry.nra`. It runs in `scripts/test.sh`: 8 cases, 10 programs each, default 80 programs. Added time: `NARRAC=out/narrac sh scripts/test.sh --suite nopanic` measured with `/usr/bin/time -p`: real 25.2 s wall, of which the suite itself is 1 s (`PASS, 8 cases in 1s`) and the rest is building the test runner, which any single-suite run pays. In a full run only the 1 s is added.
- Rule: `narrac check` on each generated program must exit 0, or exit 1 with text on stderr. Exit 101 (panic), a signal (139 segfault), 127/128 or no exit within 30 s (killed, 137) fails the case. The program is shrunk first, then printed with its seed and the stderr.
- Env vars: `NARRA_NOPANIC_ROUNDS` (number of programs, default 80) and `NARRA_NOPANIC_SEED` (seed of the first program, default 1). Program n uses seed `SEED + n`. Replay a report with `NARRA_NOPANIC_SEED=<seed> NARRA_NOPANIC_ROUNDS=1 NARRAC=out/narrac sh scripts/test.sh --suite nopanic`.
- Known crashes: `KNOWN_CRASHES` in `nopanic.nra` (rows of `{ text, issue }`, matched against stderr). Empty: the generator found no crash other than #165's.
- Generator for reuse (test-differential): `selfhost/tests/src/gendecls.nra`, imported as `testrunner/gendecls`.
  - `generateProgram(mutable random: Random.Random, maxDeclarations: int): GenProgram` makes 1 to `maxDeclarations` structs and enums. Seed with `Random.seeded(seed)` from `std/random`; the same seed gives the same program. `nopanic.generateFromSeed(seed)` wraps it with max 4 declarations.
  - `renderProgram(program: GenProgram): string` writes the Narra source: the declarations, one `use<N>` function per declaration that calls `Show.show`, `Shape.toValue`, `Shape.fromValue<T>`, `Ordered.compare`, `Hash.of` and `==` for each derive, and `export function run`.
  - `shrinkProgram(program, stillFails: (GenProgram) => bool uses (io, alloc), maxChecks: int): GenProgram` drops declarations, derives, fields, variants and variant fields, then replaces a field type by `int` or by one of its type arguments, taking the first step that keeps `stillFails` true, until none does or `maxChecks` calls are used. nopanic's predicate keeps the crash signature (exit code, and for a panic the raising place) so a shrink does not slide to another crash.
  - Model: `GenProgram { declarations }`, `GenDecl { isEnum, name, traits, fields, variants }` (the field is `traits` because `derives` is a keyword), `GenVariant`, `GenField`, `GenType { name, arguments, isTuple }`.
  - Coverage: names `Node|Item|Expr|Tree` plus index, 1 program in 4 may use lowercase names; types of every leaf (`bool int f64 string char`), invalid ones (`u8 u32 i64 f32 Missing Value`, `FixedArray<int, 4>`, a function type), `Option Array Box Map Result` and tuples to depth 3, and references to any declaration of the program (self and forward), so recursion passes through each wrapper; derives drawn from `Show Ordered Shape Equatable Hashable`.
- Process helper in nopanic.nra: `guardedScript` (runs a command with a time limit through `sh`, kills it with -9 at the limit). Reusable by test-differential if it needs a limit on `narrac` runs.

## Proof

- base: commit f5f7fda1, used on purpose in place of the brief's 836938bd. It is the first parent of the #168 merge d6bd1e70, so it is the last commit before the fix in #168, where the crashes still show. Built with `git archive f5f7fda1`, unpacked in a scratch folder, `sh selfhost/bootstrap.sh <folder>/out`. Command: `NARRAC=<folder>/out/narrac sh scripts/test.sh --suite nopanic`. Result: `FAIL after 7s`, 8 of 8 cases fail with the default 80 programs:
  - lowercase struct name with `derives Shape` (seeds 13, 21, 62): `panic at src/check/deriveshape.nra:134:10: derives Shape: generated code does not parse: expected the end of the statement, found "{"`
  - unknown names in generics (seed 31, `#[string, Array<u32>]`; seed 41, `Array<Box<#[Item0, f32]>>`; seed 52, `Result<i64, string>`): same panic, other parse errors
  - recursive enum with a field that lacks Shape (seed 73, `enum Item3 derives Shape { V0(f0: Item3, f1: Tree1) }`): exit 139, Segmentation fault
  - seed 1: tuple `#[Option<item0>, item0]` in a lowercase enum: same panic
- branch: `NARRAC=out/narrac sh scripts/test.sh --suite nopanic`: `PASS, 8 cases in 1s`. Also clean with `NARRA_NOPANIC_ROUNDS=600` (5 s) and `NARRA_NOPANIC_ROUNDS=4000 NARRA_NOPANIC_SEED=100000` (400 cases, 58 s, load average above 12). No other panic found.

## Deviations

- `selfhost/tests/src/registry.nra` (not owned) got one import and one `Suite` row after `panics`. `main.nra` needed no change: the suite list lives in the registry.
- The brief's list of derive uses names "every derives list"; Equatable and Hashable are derived too although they are automatic for most types, so some programs only get diagnostics.

## Stubs left

- None. Not generated: user-written type parameters on declarations, `implement` blocks, distinct types, `Json.encode`/`decode` calls, multi-module programs.

## Gotchas

- `derives` is a keyword: it cannot be a field or a local name.
- A crash in the lowercase-name path hid the other two #165 crashes in the first design, so lowercase names are limited to 1 program in 4.
- `describeCrash` accepts exit 1 only with stderr text that does not start with `panic`; exit 1 with panic text fails the case. Exit 137 is reported as "killed (SIGKILL, likely the time limit)".
- A watcher process per run polls once a second and ends with the child. A first version used `sleep 30` and ran the machine out of processes at 2000 rounds.
- `Process.run` has no timeout, so the time limit lives in the `sh` script.
- The suite needs `narrac check` of a single file in a folder with no `narra.toml`; the temp folder from `Shell.makeTempDirectory` is that.

## Proposed learnings

- Shrink with the crash signature, not just "still fails" | a shrink otherwise slides to an easier crash and reports that one | selfhost/tests | no
- Cap the share of inputs that can trigger a known easy crash | one frequent crash hides the rest | selfhost/tests | no

## Verification

- `out/narrac fmt` on gendecls.nra, nopanic.nra, registry.nra: clean. `out/narrac check selfhost/tests`: clean.
- `NARRAC=out/narrac sh scripts/test.sh --suite nopanic`: PASS, 8 cases in 1s.
- Same command with the f5f7fda1 compiler: FAIL, 8 of 8 (above).
- `sh scripts/test.sh`: `test.sh: PASS, 11425 cases in 1360s` (machine under load average 20 to 37 from other agents).

## Size

- Estimated M, actual M.
- Risk estimated medium, measured low: test code only, no compiler change.
