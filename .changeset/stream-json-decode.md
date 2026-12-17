---
"narrac": minor
---

`Json.decode` builds the type straight from the text, with no `Value` tree in between, so decoding 18 MB of JSON peaks near the size of the text and the result. `Shape` has a third function, `readJSON`, which `derives Shape` writes; an `implement Shape` block must add it (it can read a `Value` and call `fromValue`). An error is the first one in the text, not the first in declaration order, and a later `"type"` key in an enum is skipped.
