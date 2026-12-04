---
name: std-property
version: 2
status: frozen
audience: public
approved: 2026-12-04
defined_by: std-property
---

# Contract: std/test/property

## Purpose

A std module for property-based tests: generate many random inputs, check a property on each, and shrink a failing input to a small one. It replaces the five hand-written seed, round and shrink loops in `nopanic` (`gendecls.nra`), the four std model programs, `fmt-comments` and `fix-oracle`. Users get it for their own `test` blocks.

## Design

- **Usage**:

  ```narra
  import * as Arrays from "std/array"
  import * as Property from "std/test/property"

  test "reverse twice gives the list back" {
    Property.check(
      (draw) => Property.list(draw, (inner) => Property.int(inner, -100, 100)),
      (items) => {
        let twice = copy(items)
        Arrays.reverse(mutable twice)
        Arrays.reverse(mutable twice)
        return twice == items
      },
    )
  }
  ```

  A failure panics with the shrunk input, the seed and a replay line:

  ```
  property failed after 37 rounds, shrunk in 3 steps: [0, 1]
  replay: NARRA_PROPERTY_SEED=36 NARRA_PROPERTY_ROUNDS=1
  ```

  A generator is a plain function of a `Draw`, so a struct is built with ordinary code:

  ```narra
  function drawPoint(draw: Property.Draw): Point {
    return Point { x: Property.int(draw, 0, 10), y: Property.int(draw, 0, 10) }
  }
  ```

  Outside a `test` block (a test runner, a script), `search` returns the failure instead of panicking:

  ```narra
  if (Property.search(drawProgram, (program) => !crashes(program), rounds: 80) is Some(failure)) {
    print(`seed ${failure.seed}: ${render(failure.value)}`)
  }
  ```

- **Follows**: Hypothesis (Python) and minithesis. Every random choice a generator makes is recorded on a tape. Shrinking edits the tape (drops spans, moves choices toward their low end) and runs the generator again, so every generator shrinks with no shrinker written for it. Differs from fast-check, proptest and QuickCheck: there is no `Arbitrary` trait and no generator objects with `map` or `filter`. A generator is a function and composes with code.

- **Name**: `std/test/property`, next to `std/test`, so a reader finds it with the other testing tools and the import says what it is for. It is a separate module because `std/test` can be called only inside `test` blocks, and `search` must also work in test runners and scripts. Every planned use is testing: unit tests, the compiler's generated-input suites, model tests of std collections and the differential runner.

- **Why each part**:
  - `Draw`: the handle a generator reads choices from. It records and replays them. It is opaque.
  - `int`, `bool`, `float`, `pick`: the choices every generator is built from. Each shrinks toward its low end: `low`, `false`, `low`, the first item.
  - `list`: lists are the common case, and their length shrinks best when each item has its own "one more item?" choice, so deleting an item's choices deletes the item. `maxLength` bounds the size.
  - `string`: text is common in compiler and parser tests. It draws characters from a mix of ASCII, whitespace and some multibyte characters, and shrinks toward short text of `a`.
  - `check`: the call in a `test` block. It panics with the shrunk value written with `Show` and a replay line. It reads `NARRA_PROPERTY_SEED` and `NARRA_PROPERTY_ROUNDS`, so a long run and a replay need no code change.
  - `search`: the same loop, with no panic and no environment, for programs such as the compiler's test runner, which need the failure as a value to print their own report.
  - `Failure<T>`: what `search` gives back. `value` is the shrunk input, `seed` replays it, `rounds` and `shrinks` say how far the search went.
  - `rounds`, `seed`, `maxShrinks`: the bounds every run needs. Defaults: 100 rounds, seed 1, 500 shrink attempts.

- **Left out**:
  - An `Arbitrary` trait or `derives Arbitrary`: a type-driven generator needs a new derive. Write the generator function. It can come later.
  - `map`, `filter`, `oneOf` combinators: a function already does these, with an `if` or a `pick`.
  - A message from the property: the property returns `bool`. An assertion such as `Test.eq` inside a property panics and ends the process, so it cannot be shrunk. Return `false` instead.
  - Discarding inputs (`assume`): return `true` for an input the property does not apply to.
  - Stateful or model-based test helpers, coverage statistics, parallel rounds.

## Interface

```narra
// std/test/property

export opaque struct Draw

export function int(draw: Draw, low: int, high: int): int uses alloc            // low <= value < high
export function bool(draw: Draw): bool uses alloc
export function float(draw: Draw, low: f64, high: f64): f64 uses alloc         // low <= value < high
export function pick<T>(draw: Draw, items: Array<T>): T uses alloc              // panics on an empty array
export function list<T, effect E>(
  draw: Draw,
  item: (draw: Draw) => T uses E,
  maxLength: int = 20,
): Array<T> uses E, alloc
export function string(draw: Draw, maxLength: int = 20): string uses alloc

export struct Failure<T> {
  value: T
  seed: int
  rounds: int
  shrinks: int
}

export function search<T, effect E, effect F>(
  generate: (draw: Draw) => T uses E,
  property: (value: T) => bool uses F,
  rounds: int = 100,
  seed: int = 1,
  maxShrinks: int = 500,
): Option<Failure<T>> uses E, F, alloc

export function check<T: Show, effect E, effect F>(
  generate: (draw: Draw) => T uses E,
  property: (value: T) => bool uses F,
  rounds: int = 100,
) uses E, F, alloc, io
```

## Behavior

- Round `n` (from 0) generates from seed `seed + n`. The same seed gives the same value on every run and platform (`std/random` is SplitMix64).
- `check` uses `NARRA_PROPERTY_SEED` for `seed` and `NARRA_PROPERTY_ROUNDS` for `rounds` when they are set. A value that is not a positive integer is a panic that names the variable.
- `int` with `low >= high`, and `float` with `low >= high` or a non-finite bound, panic with the call's arguments. `pick` panics on an empty array.
- `list` and `string` first draw one choice for the typical length of the list, from 0 to 1.5 times `maxLength`, then one "one more item?" choice per item. So lengths spread over `0..maxLength`, averaging about `maxLength / 2`.
- Shrinking first deletes whole items and runs of neighbouring items, largest first, at every nesting level. It keeps an edit only when the tape gets strictly smaller.
- Shrinking runs the property again on each candidate tape. A candidate is kept when the property still returns `false`. It stops when no edit is kept, or after `maxShrinks` property calls. On replay a choice outside its range is moved into the range, and a tape that runs out gives the low end of each choice. So every edited tape gives a valid value.
- A generator or property that panics is not caught: the panic ends the test.
- `check` is callable anywhere, not only inside `test` blocks, because it does not use `std/test`.

## Stub

None. The module is small enough to build first; the adoption nodes wait for it.

## Contract tests

`std/tests/property*.nra` (in the std-tests suite):
- The same seed gives the same values.
- Each choice shrinks to its low end.
- A list property, "no element above 10", shrinks to `[11]`.
- `maxShrinks` bounds the shrink calls.
- Replay through the env vars reproduces a failure.

## Changes

- v2 (2026-12-04, property-list-shrink): list length distribution and item-level shrinking in Behavior. No Interface change.
- v1: initial. Frozen 2026-12-04 by std-property; notation fixed to the real effect syntax (`uses E, alloc`, no `void`), no change to the interface. `Failure.shrinks` counts kept shrink edits. Implementation: `std/src/test__property.nra`.
