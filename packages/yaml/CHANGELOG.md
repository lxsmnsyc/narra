# yaml

## 0.1.2

### Patch changes

- Private modules and the package checks moved into nested folders (`check/main.nra` is the new check entry). Public module paths and behavior are unchanged.

## 0.1.1

### Patch changes

- Alias expansion has a byte budget (1 MiB plus 16 times the input), so a small input with a large anchor and many aliases fails fast with an error instead of using gigabytes.
