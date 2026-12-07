# chain-iteration outcome

Status: done, review findings fixed (async chains, fmt of long chains), pending fresh review.

## Done

- The parser charges nothing for the links of a chain; E0048 counts real nesting (800 levels). An `if` used as a value nests each `else if` in the tree, so it still costs one unit per branch (as on main).
- Every walker that recursed once per link walks the left side of the chain in a loop (checker, effects, closures, shared writes and results, operands, contracts, const functions, build conditions, `collectConcatLeaves`, type dump, id check, AST dump, audit, query, `fmt`, emitter, lvalue pointer paths). `else if` statement chains are read, checked, formatted and emitted in a loop; chains of more than 64 branches, with plain or `is` conditions, are written flat with a jump to one end label.
- The const evaluator walks a chain of operators in a loop (a 100000-term `const X = 1 + 1 + ...` checks and runs). Its own limit of 5000 stays for nesting of calls, blocks and expressions and reports E1056; it does not crash.
- Quadratic paths removed:
  - `check` of `||` and `&&` chains: `checkMutableConflicts` copied the list of enclosing steps for every use, 41 s at 25000 terms, 207 s at 50000. The steps are a shared list (`ArmList`); 0.05 s at 25000 and 0.2 s at 100000.
  - `check` of a run of `x is E.A` tests: the parser copied the list of uses of a name for each `Name.` token (18 s at 60000 uses, 0.2 s now).
  - C compile time of one long function: the time was in the C compiler, not in narrac (`narrac emit` of a 20000-term `+` chain takes 0.04 s; `cc -O0` took 54 s, `cc -O2` 1.7 s). clang at -O0 is quadratic in the locals of one function, and the emitter made one local per link. Now the temporary of an arithmetic or logical left side holds the result, and one flag holds the conditions of a flat `else if` chain. `cc -O0 -g` of 20000 terms: plus 0.6 s, or 0.6 s (was 54 s and 25 s).
- Async functions: the emitter walks chains in a loop there too. The pre-pass for chains no longer stops in a task body; it stops only at a link whose index or call arguments hold an `await`, and the left operand still runs before an `await` on the right (`holdArgument`). `containsAwait` reads the left side in a loop. `narrac emit` and `build` of 100000-term `+`, `||`, `&&` chains, and of a `+` chain with an `await` at the end, in `async` functions: 0.08 to 0.25 s for `emit`, 6 to 13 s for `build`, all run and exit 0; `run -sanitize` at 20000 terms exits 0 for all four. The temporaries that hold an operator result are recorded in `Emitter.operatorTemporaries`, not found by reading their names.
- Samples: `testdata/chain_async` (order of `await` inside `+`, `&&`, `||` and index chains, equal to the output of the base compiler, and 1700-link chains in async functions), `testdata/chain_plus`, `chain_logical`, `chain_else_if`, `chain_else_if_is`, `chain_calls`, `errors/nesting_else_if_value`.

## Checks

- `sh selfhost/bootstrap.sh`: stage 1 and stage 2 emit identical C (304362 lines), and the seed is current.
- `NARRAC=<built> sh scripts/test.sh`: `PASS, 13197 cases`.
- `root check .` and `fmt --check .`: clean.
- `sh scripts/differential.sh origin/main`: 5000 generated programs, 0 differences. The `.nra` files under `testdata`: 2239 files, 108 differences, all intended:
  - 4 `check` differences (`chain_plus`, `chain_logical`, `chain_calls`, `chain_async`): E0048 on the base, clean now.
  - 10 `check` differences (`errors/nesting_*`): only the E0048 text changed, from "nested or chained" to "nested".
  - 1 `check` difference (`errors/nesting_else_if_value`, new sample): the base crashes (exit 139), the branch gives E0048.
  - 93 `emit` differences: temporary names move because a chain reuses its temporaries and a flat `else if` chain uses one flag. The text of the C changes, not what it does. Every sample runs under AddressSanitizer in `test.sh`.

## Timings

CPU seconds (user + sys) of `narrac` built at -O2, on a machine with a load of 30 to 50, so they are noisy. Base (`origin/main`) gives E0048 for every shape above 1600 links (1591 `else if` branches), and takes the same time as the branch below that.

| shape | terms | check base | check branch | fmt base | fmt branch |
| --- | --- | --- | --- | --- | --- |
| plus | 25000 / 50000 / 100000 | E0048 | 0.03 / 0.06 / 0.12 | E0048 | 0.41 / 0.84 / 1.78 |
| or | 25000 / 50000 / 100000 | E0048 | 0.03 / 0.07 / 0.14 | E0048 | 0.38 / 0.79 / 1.85 |
| and | 25000 / 50000 / 100000 | E0048 | 0.04 / 0.07 / 0.15 | E0048 | 0.39 / 0.81 / 1.73 |
| else if | 25000 / 50000 / 100000 | E0048 | 0.19 / 0.40 / 0.85 | E0048 | 0.88 / 2.07 / 6.13 |
| call and field | 25000 / 50000 / 90000 | E0048 | 0.09 / 0.18 / 0.36 | E0048 | 0.52 / 1.14 / 2.17 |

Before the loops (the previous commit of this branch), `check` of `or` took 41 s at 25000 and 207 s at 50000, and `run` of `plus` 69 s at 25000 and 494 s at 50000.

`build` (the default: `-O0 -g`), compiler built at -O1, load 30 to 100: plus 100000 terms 20 s, or 10 s, and 14 s, else if 43 s; each program runs and exits 0. `run -sanitize` at 20000 terms: plus 2.6 s, or 10.8 s, and 15.1 s, else if 32.7 s, all exit 0; plus at 100000 also exits 0. Base: E0048.

`fmt` of a call chain at 100000 links: 1.0 s (25000: 0.2 s, 50000: 0.5 s), idempotent, and the output passes `check`. For chains the base can print (up to 533 links of `.go().value`, one line) the output equals the base's, byte for byte. The base stops with E0048 above that and leaves the file as written, so the one-member-per-line text that a chain keeps from its source is not the base's output. A chain of more than 1600 links is now printed with the dot at the end of the line and one `go().value` per line (`step.` then `go().value.`), which needs no parentheses and stays under the line limit.

`fmt` of the `else if` shape is 2.1 s at 50000 and 6.1 s at 100000: a little more than linear and over the 2 s target (`printDocument` is a quarter of the samples; not profiled further). The other shapes are linear and under 2 s at 100000. 

## Limits that remain

- A chain of calls whose results are owned (the `calls` shape: `step.go().value` over boxes) keeps one C local per link alive until the end of the statement. The C compiler is quadratic in that: `cc -O0` 1500 links 1.4 s, 3000 links 5.8 s, 6000 links 25 s, 20000 links 147 s; `-O2` is slower still. `check`, `fmt` and `emit` of the same chain are linear. Fixing it needs the emitter to release an intermediate before the statement ends, which changes when values are dropped; not done.
- The hint of a contract error that rewrites a negated condition (`!(a || b)` as `!a && !b`) is cut off for a condition of more than 200 links (`REWRITE_LINKS` in `check/contracts.nra`): the error is still reported, without the rewritten text, so the message does not grow with the chain.
- An `await` in every link of a chain (`v + await f(v) + await f(v) + ...`) is quadratic in `emit` (4000 links 0.5 s, 8000 links 3.4 s): each await keeps the values live in the task frame. It no longer overflows the stack.
- An `if` used as a value still counts nesting per `else if`.
