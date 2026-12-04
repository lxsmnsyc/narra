# Log: test-differential

- Branch feat/test-differential reset to feat/batch-28.
- Design: `scripts/differential.sh` builds old (git archive of the ref) and new (tree) compilers, builds `scripts/differential/` (Narra generator/compare tool) beside a copy of `gendecls.nra`, runs it on JOBS processes, then runs `compare-file.sh` on every testdata `.nra`.
- Program arguments include the program name at index 0 (testrunner does the same).
- Planted change: copy of the tree with the E0509 report in `check/traits.nra` commented out; the tool reported differences with shrunk programs.
