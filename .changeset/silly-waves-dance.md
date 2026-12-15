---
"narrac": minor
---

The compiler is released with changesets: it is the member narrac of the workspace, and a `tag` key in `[package]` (such as `tag = "v{version}"`) sets the release tag. `narrac changeset tag --dry-run` lists the tags it would create, and tags are annotated.
