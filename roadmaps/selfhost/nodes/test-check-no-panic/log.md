# Log: test-check-no-panic

- Branch feat/test-check-no-panic reset to feat/batch-28 (277a146e). Nothing of the node existed before.
- Pre-fix commit for PR #168: f5f7fda1 (first parent of merge d6bd1e70). Built with `git archive f5f7fda1`, `sh selfhost/bootstrap.sh prefix-src/out`.
- Wrote selfhost/tests/src/gendecls.nra (generator, renderer, shrinker) and nopanic.nra (suite), registered `nopanic` in registry.nra.
- Field name `derives` is a keyword, so GenDecl uses `traits`.
- First version had all names mixed-case, so every pre-fix case died on the lowercase crash and hid the other two. Now 1 program in 4 may use lowercase names.
- The shrinker keeps the crash signature (exit code, and for a panic the raising place), so a shrink does not slide from one crash to another.
- The first guard script left a `sleep` per program; 2000 rounds ran out of processes. The watcher now polls once a second and ends with the child.
- Unused-parameter diagnostic on `use<N>` when nothing is derived: parameter is `_value` then.
- Runs of the new compiler: 80 rounds (default), 600 rounds, 4000 rounds (seed 100000, 58 s): all clean, no new panic.
- Pre-fix run: see outcome.md.
