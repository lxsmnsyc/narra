# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Narra is a compiled language with Rust-style semantics, built to native binaries through C, with syntax that looks like TypeScript but is not TypeScript. The compiler, `narrac`, is written in Narra (`selfhost/`). There is no Go compiler any more; `compiler/` holds only `README.md`, the list of what the compiler supports and where it differs from `SPEC.md`.

More detailed rules live next to the code: `selfhost/CLAUDE.md` (compiler code rules), `roadmaps/selfhost/CLAUDE.md` (roadmap node rules), `bench/CLAUDE.md` (performance numbers). Read the one for the folder you work in.

## Commands

```sh
sh selfhost/bootstrap.sh out          # build narrac from seed/narrac.c with cc only; out/narrac
sh scripts/test.sh                    # every suite, sharded, plus the bootstrap fixed point (1 to 3 minutes)
NARRAC=out/narrac sh scripts/test.sh --suite fmt          # one suite with a compiler already built
NARRAC=out/narrac sh scripts/test.sh --filter errors/foo  # cases whose suite/name contains the text
NARRAC=out/narrac sh scripts/test.sh --suite fmt --update # rewrite the goldens that differ
out/narrac fmt <paths>                # format edited .nra files; the `sources` suite fails on unformatted ones
out/narrac check . && out/narrac fmt --check .            # the root workspace: selfhost, its tests, packages, examples
out/narrac run -sanitize packages/http                    # a first-party package's own checks
sh scripts/seed-update.sh             # regenerate seed/narrac.c after a compiler change
```

Read the final line of `test.sh` (`PASS, N cases`), not a shard line. A shard with no case of the chosen suite prints `0 passed`. The runner's other flags (`--skip`, `--shard I/N`, `--list`, `--verbose`) are listed at the top of `selfhost/tests/src/main.nra`.

Releases: a change to the compiler or a package adds a changeset (`out/narrac changeset add narrac:minor -m "..."`); see `docs/releasing.md`. Nobody tags by hand.

Scripts outside `test.sh`: `scripts/cross-check.sh` (every target row, needs zig and docker/wasmtime/wine), `scripts/linux-check.sh` (tests in a Linux container), `scripts/release-build.sh`, `scripts/differential.sh` (compares the compiler at a git ref with the current one), `bench/run.sh`. The website (`website/`, pnpm and Vite) builds with `pnpm build`.

## How the pieces fit

- **Seed and bootstrap.** `seed/narrac.c` is generated C of the compiler; never edit it. `bootstrap.sh` builds it (stage 0), compiles `selfhost/` with it (stage 1), compiles `selfhost/` again (stage 2), and requires stages 1 and 2 to emit identical C. So `selfhost/src` may use only language features the committed seed compiles: land a feature in the compiler written without itself, regenerate the seed, then use it. `seed/README.md` explains this.
- **Compiler layout.** `selfhost/src/` has seven groups: `syntax/`, `check/`, `emit/` (C emitter), `runtime/` (generated text of the C runtime in `selfhost/runtime/`), `std/` (builtin std tables, checks, emitters), `tools/` (fmt, lsp, query, audit) and `driver/` (CLI, manifest, modules, lockfile, diagnostics and fixes). A module `src/<group>/<name>.nra` is imported as `narrac/<group>/<name>`.
- **Std.** Modules written in Narra are in `std/src/`. Builtins are rows in `selfhost/src/std/modules/<module>.nra`. `selfhost/src/std/source/text.nra`, the files of `selfhost/src/runtime/` except `text.nra`, and `docs/reference/std/*.md` are generated (`--suite generated --update`, `scripts/std/generate.nra`); edit their sources, not them.
- **Tests.** `selfhost/tests` is a Narra program, the test runner. Suites are registered in `selfhost/tests/src/registry.nra`; each suite file has a header comment saying what it checks. Most compare against goldens next to the samples in `testdata/` (`.out`, `.err`, `.fmt`, and the `astdump`, `declsdump`, `typesdump`, `pkgdump` text dumps). Every sample program runs under AddressSanitizer and the leak check.
- **Diagnostics.** Every error has a code from the table in `selfhost/src/driver/diagnostics.nra`; `docs/reference/errors.md` is generated from it. Fixes (`narrac apply-fix`) are in `selfhost/src/driver/diagnostics/fixes.nra`.
- **Workspace.** The root `narra.toml` is a workspace of `selfhost`, `selfhost/tests`, the first-party packages under `packages/` and `examples/*`. `std/`, `bench/` and `testdata/` are not members. Packages are tagged `<name>/v<version>`.
- **Design records.** `SPEC.md` is the language specification. `DECISIONS.md` holds the design decisions (D-numbers) with rejected alternatives. Follow the spec, and record any difference in `compiler/README.md`.
- **Planning.** Work is planned as a parallel roadmap in `roadmaps/selfhost/` (`GOAL.md`, one folder per node under `nodes/`, wave reports under `reviews/`). A node's `status` in its `brief.md` is the only place its state is kept. Related nodes land together on a story branch (`feat/batch-N`) that merges to `main` as one pull request.

## Conventions

- Narra code reads like the maintainer's JS/TS: full descriptive names (`parser`, `expression`, never `p`, `e`), functions named for their action (never `<noun>Of`), for-of loops where Narra allows, short comments on the steps inside a function and none on the function itself. No D-numbers in code.
- `narrac fmt` follows oxfmt, not Prettier.
- Syntax and std can still change: removed or replaced syntax gets no migration error, fix or shim. Remove the old form and update its users.
- No operator overloading and no implicit calls: the language rejects hidden implementations.
- Learner docs in `docs/guide/` stand alone: no SPEC or D-number citations, no assumed TypeScript knowledge. Comparisons with other languages go in their own chapter.
