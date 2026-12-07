"""Generate a long chain as a Narra program.

  python3 chains.py <shape> <length> > chain.nra

Shapes: plus, or, and, elseif, calls (members and calls: `step.go().value` repeated).
Each program exits 0 when the chain gives the expected value.
"""

import sys

shape = sys.argv[1]
length = int(sys.argv[2])

if shape == "plus":
    print("function sum(value: int): int {\n  return value" + " + value" * length + "\n}")
    print(
        "export function run(args: Array<string>): int {\n  return sum(1) == %d ? 0 : 1\n}"
        % (length + 1)
    )
elif shape in ("or", "and"):
    operator = "||" if shape == "or" else "&&"
    print(
        "function anyOf(value: bool): bool {\n  return value"
        + (" %s value" % operator) * length
        + "\n}"
    )
    print(
        "export function run(args: Array<string>): int {\n  return anyOf(%s) ? 0 : 1\n}"
        % "true"
    )
elif shape == "elseif":
    print("function pick(value: int): int {\n  if (value == 0) {\n    return 0")
    for index in range(1, length):
        print("  } else if (value == %d) {\n    return %d" % (index, index))
    print("  } else {\n    return -1\n  }\n}")
    print(
        "export function run(args: Array<string>): int {\n  return pick(%d) == %d ? 0 : 1\n}"
        % (length - 1, length - 1)
    )
elif shape == "calls":
    print(
        """import * as Boxes from "std/box"

struct Step {
  depth: int
  go: () => Box<Step> uses alloc
}

function make(depth: int): Step {
  return Step { depth: depth, go: () => Boxes.new(make(depth + 1)) }
}

export function run(args: Array<string>): int {
  const step = make(0)
  return (step"""
        + ("\n    .go().value" * length)
        + ").depth == %d ? 0 : 1\n}" % length
    )
else:
    sys.exit("unknown shape " + shape)
