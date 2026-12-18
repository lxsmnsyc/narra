---
"narrac": patch
---

std/digest runs SHA-256 and SHA-1 on the CPU's hash instructions when it has them (ARMv8 SHA2 on arm64, SHA-NI on x86_64), with the portable code as the fallback. `Digest.sha256` of 64 MiB takes about 75 ms on an Apple M2, down from about 340 ms. Digests are unchanged.
