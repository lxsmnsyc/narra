# chain-iteration log

- Parser: chain links cost nothing; `else if` read in a loop (`parseIfBody`); E0048 message and explanation say only nesting counts.
- Checker, effects, closures, shared writes and results, operands, contracts, stmts, typesdump, pathends, deadcode: left chains and `else if` branches walked in loops (see outcome.md).
- Emitter: arguments of a chain held by a pre-pass, `else if` chains of more than 64 branches written flat with `goto` to one end label, indentation capped at 40 levels.
- Tools: idcheck, astdump, audit, query, fmt (flat print for chains of 64 or more links).
- `checkMutableConflicts` compared every use with every use; it now compares with the mutable uses only.
- Samples: `testdata/chain_plus`, `chain_logical`, `chain_else_if`, `chain_calls`; chain `nesting_*` error samples removed, `nesting_calls` made 810 levels deep.
- Generator for the 100000-term runs: `chains.py` in this folder.
- The machine was short of memory and the 100000 timing run was reaped; see outcome.md.
- Second worker: `UseCollector` arms are a shared list (`ArmList`), not a copy per link; this was the quadratic path in `check` of `||` chains (41 s at 25000, 0.05 s now).
- Parser `finishFacts` copied the use list of a name on each `Name.` token; a run of `e is E.A` was quadratic (18 s at 60000 uses, 0.2 s now).
- Emitter: the temporary of an arithmetic or logical left side is reused for the result, and one flag holds the conditions of a flat `else if` chain. clang at -O0 was quadratic in the number of locals of one function (54 s at 20000 terms, 0.5 s now).
- Flat `else if` chain with `is` conditions: `emitIfIs` sets a flag and the caller jumps, so the subject is released before the jump.
- Loops: `collectConcatLeaves`, `scanBinaryChain` (const functions), `evaluateBinaryChain` (build conditions), `countParameters` (contracts), `emitLvaluePointer` (path of fields and indexes). Contract rewrite hints are skipped for a negated condition of more than 200 links.
