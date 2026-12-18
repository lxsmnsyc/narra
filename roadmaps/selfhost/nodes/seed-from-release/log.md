# Log: seed-from-release

## 2026-12-18 PR 1: publish the seed (branch feat/seed-release-asset)

Done: `release.yml` builds `narrac-<version>.c` and `.sha256` in a `seed` job (read-only token) and the `release` job adds them to every compiler release. A manual run with `publish_seed` publishes a `seed-<YYYYMMDD>[-N]` prerelease with only those two assets (`seed-release` job); it builds no archive. `scripts/seed-update.sh` takes `--output <path>` and `--stage2 <file>` (reuse the stage 2 C that `select-mode` built, so the release workflow does not bootstrap twice; the `seed` job runs only for a compiler release or a seed prerelease). `publish_seed` runs only on `main`. D128 records the decision. Nothing else changed: `bootstrap.sh`, `seed/` and local builds are as before.

Before PR 2, the maintainer publishes one seed: after PR 1 merges, run the release workflow by hand with `publish_seed` on main, then read the tag and the sha256 from the release.

## PR 2 plan: pin the released seed, delete `seed/narrac.c`

Paths: `selfhost/` moves to `compiler/` later. Keep the seed paths in one place, the variable `seed_dir`/`root` at the top of `bootstrap.sh`, and have every other script call `bootstrap.sh` instead of naming `selfhost/` or `seed/narrac.c` itself.

### Pin file

`seed/version`, two lines, no comments, so a shell `read` parses it:

```
tag=seed-20261218
sha256=<64 hex digits>
```

The asset URL is `https://github.com/lxsmnsyc/narra/releases/download/<tag>/narrac-<tag-without-v>.c`: for `v0.4.0` the asset is `narrac-0.4.0.c`, for `seed-20261218` it is `narrac-seed-20261218.c`. `bootstrap.sh` derives the name from the tag (strip a leading `v`).

### bootstrap.sh

1. Read the pin. `NARRA_SEED=<path>` skips the download and uses that file (offline, distro builds). The hash is checked in every case, so the file must match the pin. A developer with a newer seed runs `sh scripts/seed-update.sh` to move the pin.
2. Else the cache file `${XDG_CACHE_HOME:-$HOME/.cache}/narra/seed/<tag>.c` is used when it exists and its hash matches. Otherwise download to a temp file in the cache directory with `curl -fsSL`, falling back to `wget -q -O`, then check the hash and `mv` it into place (so a partial download is never a cache hit). On Windows runners (Git Bash) `$HOME` works; no extra case.
3. Hash check before `cc`: `sha256sum` or `shasum -a 256`. A mismatch prints the expected and actual hash, the tag, and the file, deletes a downloaded file, and exits 1 before any compile. A missing downloader or network prints how to use `NARRA_SEED`.
4. Stages 0 to 3 stay. The "seed is current" block becomes a pin check: compare the stage 2 C with the seed file (minus its header) and print `seed is current` or `note: seed/version pins <tag>, older than the source; sh scripts/seed-update.sh moves the pin`. The note is not an error.
5. The seed is built with the same `cc` line as today.

### seed-update.sh

Bootstrap from the pin, then write the stage 2 C with the fixed header via `--output` to a temp file, and print the steps to publish it: the maintainer dispatches `release.yml` with `publish_seed`, and then runs `sh scripts/seed-update.sh --pin <tag>` to write `seed/version` with the tag and the hash of the published asset (downloaded and hashed, not the local file). The script never writes `seed/narrac.c`. A feature PR is therefore two steps: land the feature written without itself, publish a seed, bump the pin in a second small PR, then use the feature.

### Files to change

- Delete `seed/narrac.c`. `.gitattributes` (generated-file mark for the seed) goes with it. Add `seed/version`. Rewrite `seed/README.md` (pin, cache, `NARRA_SEED`, publishing a seed, the seed rule).
- `.gitignore`: no entry needed for the cache (it is outside the tree); keep `/out/`.
- `scripts/test.sh` (header, line 8, and the NARRAC-unset path): call `bootstrap.sh`; text only.
- `scripts/linux-check.sh` and `scripts/linux/Dockerfile`: the image has `cc` only and no network guarantee at build time. Download the seed on the host (cache), mount it, and pass `NARRA_SEED` into the container; the Dockerfile comment stops naming `seed/narrac.c`.
- `scripts/cross-check.sh` (lines 4, 354 to 417): `$root/seed/narrac.c` becomes the resolved seed path. Add a `seed_path` helper to `bootstrap.sh` (`sh selfhost/bootstrap.sh --seed-path` prints the verified file) and call it.
- `scripts/differential.sh`: builds the old compiler at a git ref from that ref's `seed/narrac.c`. A ref older than PR 2 has the file, a newer one has `seed/version`; support both (`git show <ref>:seed/narrac.c`, else the pin of that ref through `bootstrap.sh` run in the ref's checkout).
- `scripts/wasm-build.sh` (default `source_file`, line 23): default to the resolved seed path.
- `scripts/release-build.sh` (line 197, "build from the seed"): through `bootstrap.sh`, with `NARRA_SEED` set to the file the release run already holds when it has one.
- `.github/workflows/windows.yml`: the `paths` filter lists `seed/**`; keep it (the pin is under `seed/`) and drop the comment that says "committed seed". `release.yml` already builds from `bootstrap.sh`. Every workflow that builds narrac needs network to GitHub, which runners have; add `actions/cache` on `~/.cache/narra/seed` keyed by `seed/version` to cut downloads.
- `CLAUDE.md` (Commands, "Seed and bootstrap"), `selfhost/CLAUDE.md` (lines 3 and 21), `roadmaps/selfhost/CLAUDE.md` (lines 18 and 21, the seed rule: features of the pinned seed), `docs/install.md` (line 123 onward: build from source needs network or `NARRA_SEED`; `seed is current` becomes the pin note), `docs/reference/std/*` only if generated text names the seed (check with `--suite generated`).
- `DECISIONS.md` D89 gets an "Amended by D128" line.

### Acceptance checks for PR 2

- Fresh clone, empty cache: `sh selfhost/bootstrap.sh out` downloads, hashes, builds; second run uses the cache.
- `NARRA_SEED=<path>` with the network off builds.
- A pin with a wrong hash, and a tampered cache file, fail before `cc` with the message above.
- `sh scripts/test.sh`, `linux-check.sh`, `cross-check.sh`, `differential.sh` pass; the Windows workflow passes.
- A compiler PR that moves the seed diffs only `seed/version`.

### Gaps to settle in PR 2

- **Windows.** The cache path under Git Bash is `$HOME/.cache/narra/seed` (the windows workflow runs in bash, so `$HOME` works); set `XDG_CACHE_HOME` to override. One shared `sha256` helper in `bootstrap.sh` (sha256sum, else shasum -a 256, else `certutil`), used by every script. Mark `seed/version` `text eol=lf` in `.gitattributes` (the file stays, with only that line), because a CRLF checkout would put a carriage return in the hash.
- **Seed header.** The header written by `seed-update.sh` names `seed/narrac.c` and "Source: selfhost/". PR 2 changes it to say "seed asset narrac-<tag>.c" and the commit it came from, and keeps the move to `compiler/` in mind by naming no source folder. `seed-update.sh` owns it; the header is part of the hashed file.
- **Base URL.** `NARRA_SEED_BASE_URL` (default `https://github.com/lxsmnsyc/narra/releases/download`) for forks and mirrors, like `NARRA_BASE_URL` in `install.sh`.
- **differential.sh on old refs.** A ref before PR 2 bootstraps with its own `bootstrap.sh` and its own `seed/narrac.c`; a ref after it bootstraps with its own script and pin. The script runs the ref's `bootstrap.sh` in a checkout of the ref, never the current one.
- **Retention.** A pinned `seed-*` prerelease is never deleted, because an old commit's pin must keep building. Prune only unpinned ones, by hand.
- **Trust.** The pinned hash is the only trust anchor (D128). A pin change in a PR is reviewed as code. The `.sha256` asset is for people; `bootstrap.sh` checks the hash in the pin, never the one beside the download.

### Order

1. PR 1 merges. 2. Maintainer dispatches `release.yml` with `publish_seed`. 3. PR 2 writes the pin from that release and deletes the file.
