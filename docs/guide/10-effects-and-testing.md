# 10. Effects and testing

This chapter writes a small module that converts temperatures, then tests it. On the way it explains the `uses alloc` that chapters 4 and 8 wrote on exported functions. An exported function says in its signature whether it allocates memory or does input and output, and the compiler checks it.

## What a function does, in its signature

Start with a conversion and a function that formats a reading:

```narra error
// error: 9:25: Function `describe` uses `alloc` (through `Int.toString`) but its signature does not declare it; write `uses alloc`
import * as Int from "std/int"

export function toFahrenheit(celsius: int): int {
  return celsius * 9 / 5 + 32
}

export function describe(celsius: int): string {
  return `${Int.toString(celsius)} C is ${Int.toString(toFahrenheit(celsius))} F`
}

export function run(args: Array<string>): int {
  print(describe(21))
  return 0
}
```

`toFahrenheit` compiles: it only computes a number. `describe` builds new strings, and a new string needs memory on the heap (chapter 9). Allocating memory is an effect: something a function does besides computing its result. An exported function must list its effects after the result type, with `uses`. The message says which call brought the effect and what to write.

There are two effects you will meet:

| Effect | The function may |
| --- | --- |
| `alloc` | allocate heap memory: build strings, arrays, maps, closures, or enum values with fields |
| `io` | do input or output: print, read or write files, run a process, read the environment |

A function that prints needs `io` as well. With both declared, the program runs:

```narra
import * as Int from "std/int"

export function toFahrenheit(celsius: int): int {
  return celsius * 9 / 5 + 32
}

export function describe(celsius: int): string uses alloc {
  return `${Int.toString(celsius)} C is ${Int.toString(toFahrenheit(celsius))} F`
}

export function announce(celsius: int) uses io, alloc {
  print(describe(celsius))
}

export function run(args: Array<string>): int {
  announce(21)
  announce(-40)
  return 0
}
```

```text
21 C is 69 F
-40 C is -40 F
```

Now each signature tells a caller what to expect. `toFahrenheit` has no `uses`, so it does nothing but compute, and calling it twice with the same number gives the same answer. `describe` may allocate but never prints. `announce` may print. `run`, the function a program starts from, may do anything, so it never needs a `uses` list.

A panic is not an effect. Any function may panic, whatever its `uses` list says.

## Private functions work it out themselves

Only exported functions write `uses`. For a private function, the compiler finds the effects from the body:

```narra error
// error: 7:6: Function `report` uses `io` (through `log`) but its signature does not declare it; write `uses io`
function log(message: string) {
  print(message)
}

export function report(reading: int): int {
  log("reading taken")
  return reading
}

export function run(args: Array<string>): int {
  return report(1)
}
```

`log` has no `uses` list, and the compiler accepts that. It still knows that `log` prints, so the exported `report`, which calls `log`, must declare `io`. Effects pass up through every call. To find out what a private function does, follow its calls, or read the error when an exported caller misses something.

The split follows how code changes. A private function is used only inside its file, where you can change it and its callers together. An exported function is used by other files, and its `uses` list is part of what they rely on. If you later add a `print` to it, its signature changes, and the change is visible to anyone who reads it.

## Functions that take functions

An exported function that calls a function it receives has a problem: its effects depend on what it is given. Here is a first try:

```narra error
// error: 13:25: the argument for `visit` of `eachReading` uses `io`, but its function type does not declare it; write `uses io` in the type, or `uses E` with `<effect E>` on `eachReading`
export function eachReading(readings: Array<int>, visit: (reading: int) => void) {
  for (const reading of readings) {
    visit(reading)
  }
}

export function run(args: Array<string>): int {
  const readings = [21, 23]
  const noisy = (_reading: int) => {
    print("visiting")
  }
  eachReading(readings, noisy)
  return 0
}
```

`void` in a function type is the result of a function that returns nothing. A function type always names its result, so it cannot be left out the way it is in a declaration. In an exported function, the function type `(reading: int) => void` with no `uses` means a function with no effects. `eachReading` itself then has no effects either, and passing it a function that prints breaks that.

The message offers two fixes. Writing `uses io` in the parameter's type would allow a printing `visit`. But then `eachReading` would have `io` even when `visit` only computes. The better fix says "`eachReading` has the effects of whatever `visit` does", with an effect variable. It is declared with the type parameters as `effect E`, attached to the parameter's function type, and repeated in the function's own `uses` list:

```narra
import * as Int from "std/int"

export function eachReading<effect E>(readings: Array<int>, visit: (reading: int) => void uses E) uses E {
  for (const reading of readings) {
    visit(reading)
  }
}

export function run(args: Array<string>): int {
  eachReading([21, 23, 19], (reading) => {
    print(Int.toString(reading))
  })
  return 0
}
```

```text
21
23
19
```

At each call, `E` becomes the effects of the function passed in. Here that function prints, so this call of `eachReading` has `io`. Passed a function that only computes, the same `eachReading` would have no effects. The `std/option` and `std/result` helpers from chapter 6 are written this way, which is why a callback that prints makes the call print.

A private function does not need this. A function-type parameter of a private function takes on the effects of whatever is passed in, without an effect variable.

A function type with more than one effect puts them in parentheses: `(reading: int) => void uses (io, alloc)`. A function's own list, after its result type, has none. The parentheses keep the list apart from what follows it, because a function type often sits in a list of its own, such as the parameters of another function:

```narra
import * as Int from "std/int"

export function eachLabel(readings: Array<int>, show: (label: string) => void uses (io, alloc), unit: string) uses io, alloc {
  for (const reading of readings) {
    show(`${Int.toString(reading)} ${unit}`)
  }
}

export function run(args: Array<string>): int {
  eachLabel([21, 23], (label) => {
    print(label)
  }, "C")
  return 0
}
```

```text
21 C
23 C
```

Without the parentheses, the `,` after `io` would end the type, and the compiler would report the `alloc` that follows. With one effect, `uses io`, the parentheses can be left out.

## Writing tests

Tests go in the same file as the code, in `test` blocks. Here is the temperature module with a parser, an average, and five tests. Save it as `temperature.nra`:

```narra fragment
import * as Arrays from "std/array"
import * as Int from "std/int"
import * as Str from "std/string"
import * as Test from "std/test"

export function toFahrenheit(celsius: int): int {
  return celsius * 9 / 5 + 32
}

export function parseCelsius(text: string): Result<int, string> uses alloc {
  if (!Str.endsWith(text, "C")) {
    return Err(`missing unit: ${text}`)
  }
  if (Str.slice(text, 0, Str.length(text) - 1) is Some(digits)) {
    return Int.parse(digits, 10)
  }
  return Err(`cannot cut the unit: ${text}`)
}

export function average(readings: Array<int>): int {
  let total = 0
  for (const reading of readings) {
    total = total + reading
  }
  const count = Arrays.length(readings)
  if (count == 0) {
    panic("no readings")
  }
  return total / count
}

test "water freezes at 32 F" {
  Test.eq(toFahrenheit(0), 32)
}

test "parse reads a reading" {
  Test.eq(parseCelsius("21C"), Ok(21))
}

test "parse rejects a missing unit" {
  Test.eq(parseCelsius("21"), Err("missing unit: 21"))
}

test "average of no readings panics" {
  Test.panicsWith(() => average([]), "no readings")
}

test "water boils at 211 F" {
  Test.eq(toFahrenheit(100), 211)
}
```

A `test "name" { ... }` block holds statements, like a function body with no parameters. The checks come from the module `std/test`:

- `Test.eq(actual, expected)` passes when the two values are equal. `Test.ne(actual, other)` passes when they differ.
- `Test.panicsWith(f, message)` calls `f` and passes when it panics with a message that contains `message`. `Test.panics(f)` passes on any panic.

Because errors are values (chapter 6), a test of a failure compares with an `Err` like any other value, as `"parse rejects a missing unit"` does. `Test.panicsWith` is for failures that stop the program, such as the empty list in `average([])`.

Run the tests with `narrac test`:

```sh
narrac test temperature.nra
```

```text
ok - water freezes at 32 F
ok - parse reads a reading
ok - parse rejects a missing unit
ok - average of no readings panics
FAIL - water boils at 211 F: expected 211, got 212 (temperature.nra:42:10)
4 passed, 1 failed
```

`narrac test` runs the tests in the order they appear and prints a line for each. A failure shows both values and the line and column of the check that failed. Here the test is wrong, since water boils at 212 F. The runner goes on after a failure. It exits with code 1 when any test failed and 0 otherwise, so a script can stop on a failure.

Each test runs in a process of its own. A test that crashes or runs longer than 10 seconds fails on its own, and the tests after it still run. With `NARRA_CHECK_LEAKS=1` set, a test that leaks memory fails the same way. To allow a slower test, set the limit in seconds with the `NARRA_TEST_TIMEOUT` environment variable.

To run some of the tests, give part of their names with `-filter`. `-time` adds how long each test took:

```sh
narrac test -filter parse temperature.nra
```

```text
ok - parse reads a reading
ok - parse rejects a missing unit
2 passed, 0 failed
```

A filter that matches no test prints `no tests match "..."` and exits with code 1, so a typo in the filter does not pass silently.

`narrac build` and `narrac run` leave the test blocks out, so tests add nothing to the program you ship. The file can import `std/test` and still build as a program.

### Comparing text with a file

A function that builds a long text is awkward to test with `Test.eq`. The expected text goes into the test, and a change to one line means editing a long string. `Test.golden(name, actual)` keeps the expected text in a file instead. Add a function that builds a table of readings, and a test for it:

```narra fragment
import * as Int from "std/int"
import * as Test from "std/test"

export function toFahrenheit(celsius: int): int {
  return celsius * 9 / 5 + 32
}

export function describe(celsius: int): string uses alloc {
  return `${Int.toString(celsius)} C is ${Int.toString(toFahrenheit(celsius))} F`
}

export function table(): string uses alloc {
  let text = ""
  for (const celsius of [0, 21, 100]) {
    text = `${text}${describe(celsius)}\n`
  }
  return text
}

test "table matches the golden file" {
  Test.golden("table", table())
}
```

The test compares `table()` with the file `table.golden`. For a single `.nra` file, that file sits in the same folder as the source. In a package, it sits in the package's `testdata` folder. A name with a `/` in it, such as `"reports/all"`, picks a file in a folder below that (`testdata/reports/all.golden`). A name that is empty or has a `..` part is an error.

The file does not exist yet, so the first run fails and says how to make it:

```sh
narrac test temperature.nra
```

```text
FAIL - table matches the golden file: golden file table.golden does not exist; run with NARRA_UPDATE_GOLDEN=1 to create it (temperature.nra:21:14)
0 passed, 1 failed
```

With `NARRA_UPDATE_GOLDEN=1` set, `Test.golden` writes the file from the value instead of comparing, and the test passes:

```sh
NARRA_UPDATE_GOLDEN=1 narrac test temperature.nra
```

```text
ok - table matches the golden file
1 passed, 0 failed
```

`table.golden` now holds the text:

```text
0 C is 32 F
21 C is 69 F
100 C is 212 F
```

Read the file before you keep it, because the test only checks that the code still gives what the file holds. Later runs, without the variable, compare. If someone changes the table so that the second line reads `21 C is 70 F`, the test fails on the first line that differs, and shows both:

```text
FAIL - table matches the golden file: golden table differs at line 2: expected "21 C is 69 F", got "21 C is 70 F" (temperature.nra:21:14)
```

`expected` is the line in the file and `got` is the line in the text the code built. When the change is wanted, run once more with `NARRA_UPDATE_GOLDEN=1`. Then look at what changed in the file before you commit it.

`Test.golden` reads and writes a file, so it has the `io` effect. A test block needs no `uses` list, so this costs the test nothing. Like the other checks, it works only in a test block.

### Values a test can compare

`Test.eq` prints both values when it fails, so their type needs `Show` as well as `==` (chapter 7). A struct without `Show` stops at the check:

```narra error
// error: Point does not implement Show
import * as Test from "std/test"

struct Point {
  x: int
}

test "points" {
  Test.eq(Point { x: 1 }, Point { x: 1 })
}

export function run(args: Array<string>): int {
  return 0
}
```

Adding `derives Show` to `Point` fixes it.

### Checks belong in test blocks

The `Test` functions only work inside a `test` block, including arrow functions written inside one. A helper function that calls `Test.eq` is an error, even when only tests call the helper:

```narra error
// error: 5:10: Test.eq can only be called inside a `test` block
import * as Test from "std/test"

function checkFreezing(celsius: int) {
  Test.eq(celsius * 9 / 5 + 32, 32)
}

test "freezing" {
  checkFreezing(0)
}

export function run(args: Array<string>): int {
  return 0
}
```

`checkFreezing` is an ordinary function, so it is part of every build of the file, and only `narrac test` builds include the code behind `std/test`. Have the helper return the value, and check it in the test: `Test.eq(toFahrenheit(0), 32)`.

A test block may print or do any other effect without a `uses` list.

## Testing with generated inputs

A test with a fixed input checks the cases you thought of. A property test checks a rule that must hold for every input, and tries many inputs that the computer makes up. The module `std/test/property` runs the rule on 100 random inputs. When one fails, it searches for a smaller input that still fails and reports that one, because a short failing input is easier to read than a long one.

Two functions describe a test. A generator takes a `Draw` and makes one input. A property takes that input and returns `true` when the rule holds. This test says that reversing a list twice gives the list back:

```narra fragment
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

`Property.int(draw, -100, 100)` draws a whole number from -100 up to but not including 100. `Property.list` draws a list of such items, up to 20 of them, and lists of every length from 0 to 20 turn up. The other choices are `Property.bool`, `Property.float`, `Property.pick` (one item of an array) and `Property.string`. A generator is an ordinary function, so a struct is built with ordinary code:

```narra fragment
function drawPoint(draw: Property.Draw): Point {
  return Point { x: Property.int(draw, 0, 10), y: Property.int(draw, 0, 10) }
}
```

A property that does not hold ends the test with the smallest failing input it found, and a line to run the same input again. Here the rule "no element is above 10" is wrong, and the test reports the smallest list that breaks it:

```text
FAIL - no element is above 10: property failed after 1 rounds, shrunk in 12 steps: [11]
replay: NARRA_PROPERTY_SEED=1 NARRA_PROPERTY_ROUNDS=1
```

The first round found some list with an element above 10. The 12 steps are the edits that made the failing input smaller, and together they cut that list down to `[11]`, the smallest list that still fails.

Run the test again with those two environment variables set and only that one round runs, with the same input. Set `NARRA_PROPERTY_ROUNDS` alone to run more rounds than the 100 of the default.

The property must return `false` to fail. `Test.eq` inside a property stops the program at the first failure, so the search cannot try smaller inputs. For an input the rule does not apply to, return `true`.

`Property.check` works in any function, not only in `test` blocks. When a program wants the failure as a value, to print its own report, call `Property.search` instead. It returns `Some(failure)` with the smallest `failure.value`, the `failure.seed` that makes it, and the number of `failure.rounds` and `failure.shrinks` it took, or `None` when every round held:

```narra fragment
if (Property.search(drawProgram, (program) => !crashes(program), rounds: 80) is Some(failure)) {
  print(`seed ${failure.seed}: ${render(failure.value)}`)
}
```

## Timing code

A benchmark is a program, so it needs no new syntax and no new command. The program builds a `Suite` from its command line arguments, adds a case for each piece of code to time, and returns the result of `Bench.finish`. Put it in a `bench` folder next to `src`:

```narra fragment
import * as Arrays from "std/array"
import * as Bench from "std/bench"

function makeInput(size: int): Array<int> uses alloc {
  let items: Array<int> = []
  for (let index = 0; index < size; index++) {
    Arrays.push(mutable items, (index * 7919) % 1000)
  }
  return items
}

export function run(args: Array<string>): int uses io, alloc {
  let suite = Bench.suite(args)
  const input = makeInput(1000)
  Bench.add(mutable suite, "sort 1000 ints", () => {
    let items = copy(input)
    Arrays.sort(mutable items)
    return items
  })
  return Bench.finish(suite)
}
```

Build and run it with `-release`, because a build without it times checks that the shipped program does not have, and the program says so on standard error:

```text
narrac run -release bench/sort.nra
sort 1000 ints   37.1 us/run  +/- 4.5%  4 allocs/run  15.9 KB/run  23552 runs
1 benched, 0 failed
```

Each case shows the median time of one run, how far the runs spread, how many allocations and bytes one run makes, and how many runs were timed. `Bench.add` runs the closure many times in batches. The batch grows until it lasts at least a millisecond, and batches then repeat until the time budget is spent, 1000 milliseconds by default, with at least 10 batches, so a case that is slower than the budget still runs at least 10 times and takes longer than the budget.

Only the closure is timed. What runs before `Bench.add`, such as `makeInput` above, runs once and is not timed. A run that must not start from the same input, such as a sort that changes its list, copies the input inside the closure, and the copy is part of the time.

The C compiler removes work whose result nobody reads, and it computes work on constants while compiling. `Bench.add` passes the value that the closure returns to `Bench.keep`, so the closure's work stays. A value that the compiler can see as a constant needs `Bench.keep` too, written where you make it. In the sum below, `Bench.keep(limit)` stops the compiler from replacing the loop with its formula:

```narra fragment
const limit = 1000
Bench.keep(limit)
Bench.add(mutable suite, "sum to a limit", () => {
  let total = 0
  for (let index = 0; index < limit; index++) {
    total += index
  }
  return total
})
```

The flags go after the file name. `--filter text` runs only the cases whose name contains the text, `--budget 300` spends 300 milliseconds on each case, and `--json` prints one object for a script to read, with the median, mean, minimum, maximum and standard deviation of the time per run in nanoseconds. `--help` lists them. The exit code is 0 when every case ran, 1 when a case failed or `--filter` matched no case, and 2 for a wrong flag.

Two runs of one machine differ by a few percent, and the numbers of a busy machine differ by more. Compare two versions by running each several times, and keep the JSON of each run so that a script can compare the medians.

Next: [11. Files and the system](11-files-and-the-system.md).
