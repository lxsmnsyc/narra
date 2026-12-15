# yaml

## 0.1.1

### Patch changes

- Alias expansion has a byte budget (1 MiB plus 16 times the input), so a small input with a large anchor and many aliases fails fast with an error instead of using gigabytes.
