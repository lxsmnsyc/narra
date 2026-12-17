---
"narrac": patch
---

A release build strips symbols and debug info from the executable, except on macOS and with `-sanitize`, so a `Wasi-Wasm32` release module is about 26 KB and not about 1 MB.
