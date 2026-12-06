# Outcome: deep-input-limits

## Built

### Nesting and chain limit (E0048)

The parser stops a tree that is too deep with E0048, in every build. Every pass after the parser (checker, `fmt`, emitter, language server, `query`, `audit`, AST dump) therefore recurses a bounded number of levels.

The unit is one source level. A level of nesting (a call argument, parenthesis, array element, closure body, match arm, template hole, block statement, pattern or type) costs two units; each link of a chain (binary or logical operator, `else if` branch, call, member access, index) costs one. Only an expression, a statement, a pattern or a type counts a level, so a call is one level (two units) plus its call link (one unit). The limit is 1600 units: 800 levels of nesting, or 1600 chain links, fewer when both occur. The message says that, and `narrac explain E0048` too.

How the limit was measured: a compiler built with the limit removed (`MAX_DEPTH` 100,000,000, release build, 8 MiB stack, macOS clang) was run with `check`, `fmt` and `build -sanitize` on generated shapes, and the largest size that does not crash was found by bisection.

| Shape | `check` crashes at | `build -sanitize` crashes at | New limit |
| --- | --- | --- | --- |
| nested parentheses | 3300 | 3300 | 798 |
| nested calls | 2450 | 1900 | 532 |
| nested closures (closure and parenthesis) | 1500 | 850 | 399 |
| nested arrays | 3300 | n/a | 798 |
| nested templates | 2500 | 2500 | 798 |
| nested `if` blocks | 3700 | 3700 | 796 |
| nested match statements | 1700 | 1000 | 399 |
| `+` or `||` chain | 6100 | 3900 | 1597 |
| `else if` chain | 6800 | C compiler fails at 2000 | 1591 |

The limit is at most half of the lowest crash depth of each shape on this machine. The same shapes at the limit pass `check`, `fmt` and `build -sanitize` (sample `testdata/nesting_within_limit.nra`). On Linux with gcc a level takes about 1.5 times the stack, which leaves about 1.3 times of headroom for the closure and match statement shapes in `build`. `fmt` already walks a flat chain in a loop, and a 128000-term `+` chain formats without crash.

Not done: walking left-leaning chains in a loop in every pass, so that chains stop counting. About thirty walkers recurse over `BinaryExpr`, `CallExpr`, `FieldExpr` and `else if` (checker, effects, closures, shared writes and results, operands, contracts, emitter, `fmt`, trivia, query, audit); they were not rewritten in the time of this fix. A `+` or `||` chain over 1600 terms, or an `else if` chain over 1600 branches, is E0048. This is a known remaining case: generated code with a longer chain must be split.

Known side effect, not changed: the C of a nested ternary or an `else if` chain grows with the square of its depth because the emitter indents each level (a 790-level ternary emits 15 MB and takes 9 s). Clang crashes on 790 nested `!` in the emitted C.

### Linear time on flat inputs

- `fmt` read byte offsets through a line table that walked each column; a long line was quadratic. The table now records whether a line is ASCII and reads a column as a byte offset then; a line with other text keeps the byte offset of each character, built once, and a column is a lookup (20000 string elements on one line with one `é`: 0.06 s, 10 s before on this machine; 70000: 0.24 s; 100000 elements on two lines: 0.35 s). One line is limited to 1048575 columns, so 100000 elements need more than one line. A flat array of 20000 elements formats in 0.05 s (5.4 s before), 50000 in 0.14 s (139 s before); 20000 one-line functions in 0.5 s.
- `reportErrorWithFixes` scanned every earlier error for each error that has a fix, so a file with 20000 diagnostics took 13 s to check. It keeps a map from the fix to its error, and the file checks in 0.2 s. A function with 20000 parameters checks in 0.15 s with 20000 diagnostics (3.8 s before).
- The lexer stops its look-back for a comment at the first non-blank byte.
- `isArrowAhead` scanned to the matching `)` at every `(`, so a run of nested parentheses cost the nesting limit times the file length (200000 parentheses: 4.2 s before the table, 0.03 s of CPU after). It reads the closing parenthesis from a table built once per parser.
- The lexer recursed once per template inside a template hole, and crashed (exit 139) at 200000 levels; it stops at 800 levels with E0048. Before that, 20000 nested templates took 8 s because the parser lexed the rest of the file again at each level.

### Match work limit (E0727)

- A row of only wildcards ends `findMissingCases` at once, which removes the exponential case (30 bool columns, `#[_, .., true, .., _]` arms).
- `CaseBudget.work` caps the whole check of a match (`MATCH_WORK_LIMIT`, 4,000,000). Only the sub-matrices that a wildcard, a constructor or an alternative builds are charged, not each call, so a flat table of literal arms does not reach the limit. A match with 5000 int arms (and 5000 string arms) passes the check in 0.01 s, where main takes 0.3 s for 5000 int arms; the sample `testdata/match_literal_table.nra` has 5000 int arms and 300 string arms, because clang at -O2 takes minutes on 5000 string comparisons. A 20000-arm match checked in 15 s with the per-arm scan.
- The earlier arms are kept as a trie (`ArmTrie`, `selfhost/src/check/patterns.nra`) over their flattened patterns: one token per node (`_`, `C<variant>`, `S<fields>` or a literal key). An arm without a wildcard is one walk down the trie, which also follows an earlier wildcard over a whole subtree, so literals at any depth inside enum variants, `Option`/`Result`, tuples and struct patterns are judged without a scan. An arm with a wildcard inside, or any arm that cannot be flattened (array patterns), still goes through the matrix check. Check times: 3000 `Some(literal)` arms 0.00 s (E0727 after 0.7 s before; main 1.3 s), 20000 arms 0.04 s (main 96 s), 5000 `#[literal, literal]` arms 0.01 s, a table of 3000 `Wrap.A(Some(int))` and 3000 `Wrap.B(Some(string))` arms 0.07 s. Samples: `testdata/match_constructor_table.nra`, `testdata/errors/match_constructor_table_duplicate.nra` and `..._missing.nra`.
- E0727 sample: twelve bool columns, one arm for each choice of six `true` columns (`testdata/errors/match_work_limit.nra`); it stops in 0.05 s.

### Constant chains in the emitter

`isStaticConstant` recursed once per constant in a chain `const C1 = C0 + 1`, and crashed (exit 139) at about 2000 constants in `narrac build`. The recursion carries a depth; past 1000 a constant is not static and gets a getter.

## Recursive paths and bounds

| Path | Bound |
| --- | --- |
| parser (expressions, statements, patterns, types, templates) | E0048 at 1600 units |
| checker walkers, `fmt`, emitter, LSP, `query`, `audit`, astdump | parser limit |
| const evaluator | own limits (`DEPTH_LIMIT`, `NESTING_LIMIT`) |
| `narrac query recursion` | iterative Tarjan |
| emitter constant chain | depth 1000, then getter |
| exhaustiveness | work budget, E0727 |

## Not done

- Chains are not walked in a loop in the checker and the emitter (see above); the chain limit is 1600 links.
- Alias chain `type A_i = Array<A_{i-1}>` is superlinear (4000 aliases: 1.6 s check, 12 s build; 20000: over two minutes). It does not crash.
- `struct S_i { v: Option<S_{i-1}> }` over 20000 types builds in about 95 s (superlinear, no crash).
