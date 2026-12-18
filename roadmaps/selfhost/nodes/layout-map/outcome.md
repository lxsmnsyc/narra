# Outcome: layout-map

## What the contract holds

`roadmaps/selfhost/contracts/file-layout.md` (status `draft`, `approved:` empty) has:

- Design: naming rules, the target tree of each folder, what follows the maintainer's other repos, what is left out.
- Interface: a path table of 327 files (`selfhost/src` 216, `selfhost/tests/src` 50, `scripts` 18, `packages/http/src` 22, `packages/websocket/src` 13, `packages/yaml/src` 8), the public API of each package, and the import alias rule with every std module and its alias.
- What follows the move: every file and place that names a moved path or an alias.

`python3 roadmaps/selfhost/nodes/layout-map/check-map.py` compares the table with `git ls-files` and passes (327 rows, 327 tracked, no duplicate old or new path, kebab-case names).

Choices that shape the work:

- The hub module of a feature stays beside its folder (`tools/fmt.nra` and `tools/fmt/`). A file and a folder of one name build side by side (tested), so `narrac/tools/fmt` and the other hubs keep their paths.
- Public package modules (the `[exports]` keys: 9 in http, 4 in websocket, 1 in yaml) do not move. Only the private `check*.nra` files and a few helpers do, and the `entry = "checks.run"` line of each manifest becomes `entry = "check/main.run"`.
- `scripts/` is unchanged (already feature folders and kebab-case). `std/src` keeps its `__` module-path names.
- The generated runtime files follow `std_<name>.c` to `runtime/std/<name>.nra` (`_` to `-`), which changes `runtimeTarget` in the `generated` suite.

## Alias clashes

Upper bound, counted by script over every non-testdata `.nra` file that imports the module: 440 local bindings or parameters in 79 files whose name equals the new alias. By name: `path` 249, `random` 107, `set` 33, `array` 16, `map` 14, `url` 8, `json` 3, `cell` 3, `thread` 3, `result` 2, `coroutine` 1, `range` 1. Testdata is not counted. Narra does not report the shadowing at the binding (tested): `path.join(path, "a")` fails at the call with a type error, so the compiler finds every clash that matters, and a local that never meets `alias.fn(...)` in its scope needs no rename.

## Type-name aliases (tested with `out/narrac check` of this branch)

- Rejected with `the import alias X is also a type name`: `int`, `string`, `char`, `bytes`, `i8`, `i16`, `i32`, `u8`, `u16`, `u32`, `u64`, `f32`. Proposed: plural (`ints`, `strings`, `chars`, `i8s`, ..., `f32s`), `byteStrings` for `bytes` (the plural is `bytess`).
- Rejected by the parser (keywords): `test`, `async`. Proposed: `tests`, `asyncs`.
- Accepted: `float` (the type is `f64`), `array`, `map`, `set`, `option`, `result`, `range`, `box`, `cell`, `shape`, `path`, `time`, `net`, `thread` and the rest. `std/bool` does not exist.

## Open questions for the maintainer

1. `asyncs`, `i8s`, `byteStrings`, `fixedArray`, `cString`: acceptable, or do you want other names (for example `tasks` for `std/async`)? `fixedarray` and `cstring` count as multi-word, so they get camelCase here.
2. Hub beside the folder (`tools/fmt.nra` plus `tools/fmt/`) or a hub inside it (`tools/fmt/fmt.nra`)? The first keeps the import path of every hub.
3. Packages: moving the test program from `checks.nra` to `check/main.nra` changes the manifest `entry`. Keep `checks.nra` where it is instead?
4. `std/modules/<name>.nra` and `std/source/text.nra` for the builtin std tables: fine, or flatter (`std/<name>.nra`)?
5. Package namespace imports (`Wire` for `http/framing`, `Bodies` for `http/body`) follow the same rule (alias = last segment, camelCase): `framing`, `body`. 84 files import `narrac/...` or `testrunner/...` this way too.
6. Aliases in `testdata` goldens: 843 sample files and the diagnostics text that spells an alias change together; confirm that this lands in the story, not later.
7. Shell scripts under `scripts/` stay where they are; say if you want `std-reference.sh` and `error-index.sh` moved into `scripts/std/` and `scripts/errors/`.
