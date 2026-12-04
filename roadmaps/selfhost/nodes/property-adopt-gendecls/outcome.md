# Outcome: property-adopt-gendecls

## Built

- `selfhost/tests/src/gendecls.nra`: `drawProgram(draw: Property.Draw, maxDeclarations)` replaces `generateProgram(mutable random, ...)`. `shrinkProgram` and its helpers (`listSimplerTypes`, `dropAt`, `replaceDeclaration`, `replaceField`, `replaceVariant`, `listSimplifications`) are gone. `renderProgram` and the model structs are unchanged.
  - Every choice comes from the draw. The low end of each choice is the simple form: no derive, a struct, a leaf type of `bool`, an uppercase name, no declaration but the first.
  - Declarations are slots. All `maxDeclarations` slots draw a "present" flag and a lowercase flag first, then every slot draws its body, present or not, so clearing one flag drops a declaration and the other slots keep their place on the tape. If no slot is present the first is kept. Names come from the slot number and the lowercase flag, so references (self and forward) still reach any declaration of the program.
  - Coverage kept: names `Node|Item|Expr|Tree` plus the slot number, lowercase names in 1 program of 4, every leaf, invalid leaves, `FixedArray`, a function type, `Option Array Box Map Result` and tuples to depth 3, derives from `Show Ordered Shape Equatable Hashable`.
- `selfhost/tests/src/nopanic.nra`: `runCase` calls `Property.search` over the case's seeds (`rounds: count`, `seed: first`, `maxShrinks: 0`) to find the first crash, then `reportFailure` runs a second `search` on that seed with the property "not this crash signature" (exit code, and the raising place for a panic) and `maxShrinks: 1000`. `NARRA_NOPANIC_SEED` and `NARRA_NOPANIC_ROUNDS` are read as before; the replay line is unchanged. `generateFromSeed` is removed (nothing else used it).
- `scripts/differential/src/main.nra`: the same two searches around `compareProgram`, with the property "the compilers agree" and then "not this kind of difference". The loop restarts from the failing seed plus one, so every difference in a block is reported.
- `scripts/differential.sh`: builds the generator tool with the old compiler, and with the new one when the old one cannot (a base from before `std/test/property`).

Lines (before, after): gendecls 502, 365; nopanic 190, 208; differential main 167, 192; differential.sh 143, 144. Removed: the shrinker, about 160 lines, and the random helpers; added: the slot code and the two-search pattern.

## Proof

- base: f5f7fda1 (before #165), built with `git archive` and `selfhost/bootstrap.sh` in a scratch folder. The runner now imports `std/test/property`, which that compiler lacks, so `NARRAC=<base> sh scripts/test.sh --suite nopanic` cannot build it. The runner built with the branch compiler was run against the base compiler instead: `<runner> --narrac <base>/out/narrac --repository . --suite nopanic`. Result: FAIL, 8 of 8 cases (default 80 programs), all `derives Shape: generated code does not parse` panics from `src/check/deriveshape.nra:134`.
- shrunk size, programs printed per failure (lines of the program text): old runner (efb32d95) 20 19 19 20 20 20 19 20, mean 19.6; new runner 20 19 20 21 20 20 19 19, mean 19.8. The same seed gives a different program in the old and new generator, so the comparison is by size, not by seed. Typical shrunk program in both: one declaration with `derives Shape` and one or two fields.
- A first design with a fixed first declaration and a count choice gave shrunk programs of 20 to 31 lines (extra declarations stayed); the slot flags fixed it.
- branch: `NARRAC=out/narrac sh scripts/test.sh --suite nopanic`: `PASS, 8 cases`.

## Review fixes

- Generator size: the presence flag now draws at 65% (was 50%). Seeds 1 to 50, mean declarations 2.62 (old generator 2.58, first version of this node 1.94) and mean program length 45.2 lines (old 45.2, first version 35.0).
- Coverage over seeds 1 to 50, programs with the feature (old generator / first version / now): self reference 25 / 14 / 24, forward reference 16 / 12 / 18, tuple 33 / 22 / 31.
- Name base is its own choice per slot, so any base and slot number combine.
- Base proof again: f5f7fda1 FAIL 8 of 8, shrunk programs 19 21 21 19 20 19 20 21 lines.
- `scripts/differential.sh` falls back to the new compiler only when the old build log names `std/test/property`; any other old failure prints the old log and exits 2. Each build keeps its own log. Tested: `HEAD` base builds with the old compiler (no new build call); base 0d83d780 falls back and runs clean; an `OLD_NARRAC` wrapper that exits 1 with another message exits 2 with that message shown.

## Deviations

- The base proof runs the branch-built runner against the base compiler (see Proof), because the base compiler cannot build a runner that imports `std/test/property`.
- `scripts/differential.sh` falls back to the new compiler to build the generator tool, for the same reason. A broken new compiler can then break the runner only when the old one also cannot build it.
- The maximum shrink calls are 1000 (was 150 checks): a tape edit is smaller than a structural step, and a shrink only runs on a failure.
- The generator's random stream changed, so seeds do not give the programs they gave before.

## Stubs left

- None.

## Gotchas

- A std module's choices are positional: a shrink that reduces a count shifts the choices after it. Slots with a fixed number of flags first, bodies after, keep drops clean. A field list is still one count choice, so a field in the middle is dropped only by span edits (a planted-change run kept `f0: bool` to `f2: bool` next to the field that mattered).
- `Property.search` needs a `Draw` generator whose effects are `alloc`; the closures passed to it may use `io`.
- A closure that returns `!(a && b)` is the way to say "still this failure": `search` shrinks while the property returns `false`.

## Proposed learnings

- Draw flags for optional parts first and the parts after, so clearing a flag drops a part and the others keep their tape positions | positional tape | selfhost/tests | no

## Verification

- `out/narrac fmt` on the edited `.nra` files; `out/narrac check selfhost/tests`: clean.
- check-clean share, seeds 1 to 200, `narrac check` exit 0: 34 of 200 (17%; 30 of 200 before).
- `NARRAC=out/narrac sh scripts/test.sh --suite nopanic`: PASS, 8 cases.
- `sh scripts/differential.sh HEAD 200`: 200 generated programs, 0 differences; 2172 testdata files, 0 differences.
- Planted change (`NEW_NARRAC` wrapper that prints a line after `emit` when the program has `Option<`): 7 differences in 200 programs, shrunk to one declaration with an `Option<bool>` field, 4 fields, kind `emit`.
- `--suite sources`: PASS.
- `sh scripts/test.sh`: `FAIL after 389s`, one case of 12600: `programs/io_fs_more.nra/release`. The sample writes a fixed folder under `$TMPDIR`, and its debug and release cases run in different shards at once, so they race. It passes alone (`--filter programs/io_fs_more`: PASS, 2 cases; it failed on two earlier reruns, then passed). Every other case passed. Not caused by this node.

## Size

- Estimated M, actual M.
- Risk estimated medium, measured low: test code and a script only, no compiler change.
