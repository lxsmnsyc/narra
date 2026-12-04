# Log: std-property

- 2026-12-04: branch renamed to feat/std-property and reset to feat/batch-29.
- The tape is a chain of `Link` structs joined by `Cell`s. A first version took the array out of a `Cell`, pushed and put it back; the checker (E0978) rejects it ("may change tape, which draw.recorded still holds"), and `copy` would make every choice O(n). The chain appends in O(1) and is read into an array once per run.
- Interface notation: the contract writes `uses (E, alloc)` and `: void`. The syntax is `uses E, alloc` and no return type.
- Shrinking: delete spans of 8, 4, 2, 1 (largest first), set each choice to 0, then bisect each choice between 0 and its value. Plain halving cannot reach 111 (the offset of 11) from 150, so the third pass searches between a passing 0 and the failing value.
- `Failure.shrinks` counts the edits kept, not the property calls. `maxShrinks` bounds the property calls.
- Std module path: `std/test/property` and `std/test` coexist; the generated page is `docs/reference/std/test/property.md`.
