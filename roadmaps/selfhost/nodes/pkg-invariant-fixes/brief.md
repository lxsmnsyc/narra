---
id: pkg-invariant-fixes
title: "Package versions, manifests, module sources and changeset keep their invariants"
status: done
priority: must
type: fix
story: 
early: false
outline: false
milestone: p4-packages
target:
ship: pr
land: auto
from:
size: M
risk: medium
spike: false
hypothesis:
verify: 
exclusive: []
fulfilled_by: PR #179
gate: false
added: 2026-12-06
spent:
owns:
  - roadmaps/selfhost/nodes/pkg-invariant-fixes/**
  - selfhost/src/driver/manifest.nra
  - selfhost/src/driver/depresolve.nra
  - selfhost/src/driver/lockfile.nra
  - selfhost/src/tools/changeset*.nra
  - packages/yaml/**
  - packages/http/src/message.nra
shared: [selfhost/src/driver/**, selfhost/src/driver/diagnostics.nra, docs/reference/errors.md, testdata/**, seed/narrac.c]
reserves: []
provides: []
depends_on: []
---

# Package versions, manifests, module sources and changeset keep their invariants

## Goal

- Versions with leading zeros (`01.1.0`) are accepted; the compatibility line compares text, so the lock holds foo 1.0.0 and foo 01.1.0.
- Duplicate keys and tables in narra.toml are accepted, last wins; `changeset version` rewrites the first `version` line, so the version never changes. `[ package ]` parses but changeset cannot find its version.
- `.nra` files and directories under `src/` reached through a symlink that leaves the package are compiled (C sources already check real paths). A symlink loop compiles ~32 copies. Git dependencies can carry symlinks.
- `changeset version` writes manifests before it removes the changesets; a failure after the writes bumps again on rerun.
- yaml: alias expansion is capped by node count only; 1 MB input took 485 MB and 39 s, and the cap allows about 100 GB.
- http: `Transfer-Encoding: chunked` accepted on HTTP/1.0.

## Acceptance

- [ ] Leading zeros rejected in versions (SemVer rule) with a coded error; lock parsing rejects them too.
- [ ] Duplicate keys and duplicate tables in a manifest are a coded error; changeset edits the line the parser reads.
- [ ] Module sources resolve through real paths; anything outside the package root is a coded error; cycles do not repeat modules.
- [ ] `changeset version` is safe to rerun after a failure at any step (plan written once, or changesets removed in the same commit point).
- [ ] yaml alias expansion has a byte or total-node budget that rejects billion-laughs-style input quickly.
- [ ] http rejects chunked on HTTP/1.0 (RFC 9112 6.1) or treats it per spec; check in `checkframing`-style test.
- [ ] Seed regenerated if the compiler changed; `sh scripts/test.sh` passes; `out/narrac run -sanitize packages/http` and `packages/yaml` pass.
