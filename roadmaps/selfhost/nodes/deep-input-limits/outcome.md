# Outcome: deep-input-limits

## Built

### Nesting limit (E0048)

The parser counts depth and height. Depth is how many nodes it is inside; height is the longest chain of links (operators, `else if` branches, calls, member accesses, index or postfix links) in the node being parsed. Either above 256 stops the parse with E0048, in every build. Every pass after the parser therefore recurses at most 256 levels: checker, `fmt`, emitter, language server, `query`, `audit` and the AST dump. Template holes carry the depth into their inner parser.

A flat chain counts one level per link, so a chain of more than 256 terms or `else if` branches is rejected instead of recursing per element in the later passes.

### Linear time

`fmt` read byte offsets through a scan from the start of the source on every call, which made a flat chain quadratic. `getPrinterOffset` uses the line table. The lexer stops its look-back for a comment at the first non-blank byte.

### Match work limit (E0727)

- A row of only wildcards ends `findMissingCases` at once, which removes the exponential case (30 bool columns, `#[_, .., true, .., _]` arms).
- `CaseBudget.work` caps the whole exhaustiveness and reachability check of a match (`MATCH_WORK_LIMIT`); past it the match gets E0727. About three thousand arms over one column go past it.

### Constant chains in the emitter

`isStaticConstant` recursed once per constant in a chain `const C1 = C0 + 1`, and crashed (exit 139) at about 2000 constants in `narrac build`. The recursion carries a depth; past 1000 a constant is not static and gets a getter.

## Recursive paths and bounds

| Path | Bound |
| --- | --- |
| parser (expressions, statements, patterns, types, templates) | E0048 at 256 |
| checker walkers, `fmt`, emitter, LSP, `query`, `audit`, astdump | parser limit |
| const evaluator | own limits (`DEPTH_LIMIT`, `NESTING_LIMIT`) |
| `narrac query recursion` | iterative Tarjan |
| emitter constant chain | depth 1000, then getter |
| exhaustiveness | work budget, E0727 |

## Not done

- Alias chain `type A_i = Array<A_{i-1}>` is superlinear (4000 aliases: 1.6 s check, 12 s build; 20000: over two minutes). It does not crash.
- `struct S_i { v: Option<S_{i-1}> }` over 20000 types builds in about 95 s (superlinear, no crash).
- A chain over 256 terms is an error, so generated code with a long `+` or `||` chain must be split.
