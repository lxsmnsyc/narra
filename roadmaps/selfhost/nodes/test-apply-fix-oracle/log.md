# Log: test-apply-fix-oracle

- Branch renamed to feat/test-apply-fix-oracle, reset to feat/batch-28 (277a146e). No earlier work found.
- Built out/narrac from the seed on the branch.
- Wrote selfhost/tests/src/fixoracle.nra (suite `fix-oracle`), registered in registry.nra (outside the owned paths: one import and one Suite entry).
- Cases: every .nra of testdata/errors, habits, diagnostics, and every folder of testdata/packages/errors (973). A sample is copied to a scratch folder; each fix of each diagnostic is applied with `apply-fix --diagnostic D --fix F`, written over the copy, checked with `check --json`, and the copy is restored.
- Whole set runs in 25 s on 8 jobs, so no sampling or seed is needed.
- First full run: 30 failures, all "new diagnostic". 27 were late lints (E0921, E0922, E0946, E0947, E1510) that the checker reports only once nothing else is wrong; they are skipped as new diagnostics (LATE_CODES). 3 remain in KNOWN_FAILURES.
- Real broken fix found: E0003 on `add(1; 2)` (errors/semicolon_in_call.nra).
- Review round: oracle now fails when the fix title is offered as often as before (catches #166 cases), late lints skipped only when another error hid them, KNOWN_FAILURES keyed by code and title and checked for staleness, package cases that run no fix fail. semicolon_in_call fixed in the compiler (`buildSemicolonToCommaFix`).
- Base (0fcbc644, scratch-prefix/out/narrac): habits/mutable_read_in_args FAIL, errors/unused_yield_binding FAIL.
- Branch (out2/narrac): fix-oracle PASS, 974 cases in 12s. Full `sh scripts/test.sh`: PASS, 12391 cases in 411s.
- Review fixes: judge checks the target diagnostic count again and the offer count; header matches. Removed the function-level comment. KNOWN_FAILURES entries carry a message to match and a reason (both are correct partial steps). Statement `;` fixes: comma for struct fields, line break for statements; samples habits/semicolon_{call,statement,field}.
- Full sh scripts/test.sh: PASS, 12406 cases in 388s. Base: both #166 filters FAIL.
- Review fixes 2: labeled loop after `;` gets the line break (was comma, E0013); `/* */` after `;` is skipped before deciding (was remove, E0013); line break keeps the indentation. Samples habits/semicolon_label and semicolon_block_comment; semicolon_statement golden now has the indent. fix-oracle, habits, errors, sources PASS on out2/narrac.
