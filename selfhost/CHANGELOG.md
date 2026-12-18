# narrac

## 0.4.0

### Minor changes

- `std/bench` times code from a program: `Bench.suite(args)`, `Bench.add(mutable suite, name, () => ...)` and `Bench.finish(suite)` print the median time, the spread, the allocations and the bytes of one run for each case, as text or with `--json`. Run it with `narrac run -release`.
- `from` and `async` are accepted as struct field names and as parameter names, including in extern blocks, so a field called `from` keeps its name in `derives Shape` JSON.
- The compiler is released with changesets: it is the member narrac of the workspace, and a `tag` key in `[package]` (such as `tag = "v{version}"`) sets the release tag. `narrac changeset tag --dry-run` lists the tags it would create, and tags are annotated.
- `Json.decode` builds the type straight from the text, with no `Value` tree in between, so decoding 18 MB of JSON peaks near the size of the text and the result. `Shape` has a third function, `readJSON`, which `derives Shape` writes; an `implement Shape` block must add it (it can read a `Value` and call `fromValue`). Four behaviors differ from decoding a parsed tree: an error is the first one in the text, not the first in declaration order; a tuple reports an item error before its length error; a key that repeats is read each time, so an error in an earlier copy is reported; and a later `"type"` key in an enum is skipped.

### Patch changes

- std/digest runs SHA-256 and SHA-1 on the CPU's hash instructions when it has them (ARMv8 SHA2 on arm64, SHA-NI on x86_64), with the portable code as the fallback. `Digest.sha256` of 64 MiB takes about 75 ms on an Apple M2, down from about 340 ms. Digests are unchanged.
- A release build strips symbols and debug info from the executable, except on macOS and with `-sanitize`, so a `Wasi-Wasm32` release module is about 26 KB and not about 1 MB.
