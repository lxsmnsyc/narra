# Design decisions

Each entry states the decision first, then the reason and the rejected alternatives. Section numbers refer to `SPEC.md`.

## D1. Memory safety through reference counting, not a borrow checker or a garbage collector

Decision: immutable values with compiler-inserted reference counting and in-place reuse (section 6).

- **Reason.** Safe code has no references, so there is nothing to annotate and no borrow rules to learn. Frees are deterministic and there are no collector pauses.
- **Rejected: borrow checker with lifetimes (Rust).** Safe and fast, but lifetime annotations and borrow errors are the main source of complexity in Rust.
- **Rejected: tracing garbage collector (OCaml, Go).** Simple to use. But it adds a runtime, pauses and memory overhead that do not fit a native target.
- **Taken in part: mutable value semantics (Hylo).** Narra adds one optional parameter convention, `mutable` (D27). Parameters default to constant values, so most signatures carry no convention.
- **Cost.** Reference count updates in hot code that shares data. A prototype must benchmark this early, on numeric and string-heavy code.

## D2. TypeScript-style syntax with Rust-style semantics

Decision: braces, `const` and `let`, arrow functions, `import`, template strings and type annotations follow TypeScript. Types and semantics follow Rust: enums with fields, `match`, `Option` and `Result`, no `null`, sized numbers (section 2).

- **Reason.** TypeScript syntax is the most widely read syntax among the target users and in model training data.
- **Rule.** Where Narra's meaning differs from TypeScript's, Narra uses different syntax or a compile error with a fix (D42). The same text never means two different things.

## D3. Explicit imports with package-rooted paths

Decision: one file is one module, names are private unless exported, and every external name comes from an `import` declaration (section 3).

- **Reason.** The import list gives the dependency graph without name resolution, which keeps build scheduling simple.
- **Reason.** Every name in a file is either declared there or listed at the top. Reading the file or a text search finds where it comes from.
- **Rejected: globals.** Any file can read or write any global, so dependencies are implicit and typos create new variables.
- **Rejected: relative paths.** They break when a file moves. Package-rooted paths plus `narra move` avoid that.

## D4. No import cycles, no re-export statement, no default exports, no import side effects

Decision: the restrictions listed in section 3.

- **No cycles.** Modules compile in dependency order and in parallel. No module ever sees a partly initialized dependency.
- **No re-export statement.** Exporting is done only with an `export` declaration, so every exported name appears as a declaration in its file. Wildcard re-exports slow builds and hide where names come from, which is a known problem with barrel files in TypeScript. A named re-export form was also dropped, because `import` plus `export const` or `export type` already does the same job.
- **No default exports.** A default export gets a different name in each importing file, so text search misses uses.
- **No import side effects.** Initialization order can never matter, and startup runs no code before the entry function.

## D5. Traits implemented only where the type is declared

Decision: traits exist, but a type's trait implementations must be in the module that declares the type and listed with `implements` on its declaration. Trait functions are called through the trait name, such as `Show.show(x)` (section 4).

- **Reason.** Formatting, serialization, ordering and mixed-type collections all need a shared interface. Without traits, each needed its own workaround.
- **Reason.** With implementations only next to the type, there is exactly one place to look and no coherence or orphan rules are needed.
- **Reason.** Calling through the trait name keeps one call form (D12) and makes every use searchable.
- **Reason.** Constrained generic code receives the implementation table as a hidden argument, so generic functions are still compiled once (D7).
- **Cost.** No retroactive implementations. Adding a trait to another module's type requires a wrapper type.
- **Rejected: Rust-style traits with implementations anywhere.** They need global coherence rules, and finding the implementation that runs needs tooling.
- **Rejected: no user traits, only compiler-derived abilities.** Simpler, but users could not define `Ordered`-like contracts of their own.

## D6. No functors or module parameters at first

Decision: modules cannot be parameterized by other modules in the first version.

- **Reason.** Parameterized modules are a large feature. Generics plus explicit function arguments cover most uses.
- **Revisit when.** Real code shows repeated patterns that generics cannot express.

## D7. Generic code with layout tables, specialized in release builds

Decision: unspecialized generic code receives a layout table per type parameter. Debug builds compile each generic function once. Release builds specialize within a package. `@specialize`, `@inline` and `generics = "compact"` adjust this (section 11).

- **Reason.** Debug builds stay fast to compile, since each generic function is compiled once.
- **Reason.** Release builds get direct code for the generic calls inside a package, where most hot code is.
- **Reason.** Calls across packages use layout tables by default. Binary size and build time do not grow with every use, as they do with C++ templates and Rust generics.
- **Cost.** Unspecialized generic code copies values through table functions instead of direct moves.

## D8. A fixed set of effects in signatures

Decision: `alloc`, `io` and `unsafe`, declared on exported functions and inferred elsewhere (section 7). Suspension is marked by `async` and `function*` instead of an effect.

- **Reason.** A reader, human or agent, sees what a function may do from its signature alone.
- **Rejected: a general effect system (Koka).** User-defined effects and handlers add a large feature to learn. A fixed set covers the questions readers ask most.

## D9. Errors as return values, checked by the caller

Decision: functions that can fail return `Result<T, E>`. The caller checks it with `if ... is Err(e)` or `match`. There is no `try`, no `catch` and no early-return operator. Panics cannot be caught (section 5).

- **Reason.** Every way a function can fail is in its return type, and every place an error is handled is a visible branch.
- **Reason.** One way to handle errors. A propagation operator would be a second, shorter way.
- **Reason.** Uncatchable panics need no unwinding tables, which keeps binaries small and C output simple.
- **Cost.** Each fallible call takes three or four lines when the error is passed up, as in Go.
- **Rejected: exceptions (`throw`, `try`, `catch`).** The failure paths are invisible in signatures.
- **Rejected: Go-style `value, err` pairs.** Both values can be set or both empty at once. `Result` makes exactly one of them present.

## D10. C as the compile target

Decision: emit one C file per module (section 11). The goal is native binaries, the same target as C, Rust and Go.

- **Reason.** Every platform with a C compiler is a target from the start, and debug builds can use a fast C compiler.
- **Revisit when.** C compile time dominates debug builds. A native debug backend, like Go's and Zig's, is the next step.
- **Rejected for now: a bytecode VM.** Useful for scripting and hot reload, but slower than native code. It stays a possible later target (section 16).

## D11. Tooling made for agents

Decision: JSON diagnostics with exact fix edits, stable error codes, and a query CLI (section 14).

- **Reason.** An agent calls commands and reads their output. Exact edits remove a step where the agent rewrites a fix in its own words and can get it wrong.
- **Reason.** Explicit signatures (D22), explicit imports (D3) and declared effects (D8) work together. An agent understands a function from its file and its imports alone.

## D12. One call form and built-in operators

Decision: a call passes every argument. There is no currying, partial application, pipe, method call, varargs or optional parameters. Labeled arguments were ruled out too; D87 later added named arguments, which the checker puts back in parameter order. Operators are built in, and there are no operators for joining strings, length or powers (section 2).

- **Reason.** Each call has one reading and one form, `f(x, y)`. Code has one call form to read, search and generate.
- **Reason.** A function compiles to one C function with a fixed parameter list. No closures are allocated for partly applied calls.
- **Rejected: method calls such as `xs.push(v)`.** They are a second way to pass the first argument. They also make the called function depend on the value's type.
- **Rejected: varargs and optional parameters.** A struct with defaults covers optional settings with one rule.
- **Rejected: `+` for strings.** An operator's meaning would depend on its operand types. Template strings join text instead.
- **Rejected: `#` or `.length`.** Named functions such as `Array.length` say which type they work on.
- **Cost.** Data transformations read inside out or need named intermediate values. Fixing arguments needs an arrow function.

## D13. Layout tables instead of boxing in generic code

Decision: generic code handles values of a type parameter through a table with size, alignment, copy, drop and move functions. Values are never boxed for generic code, and containers store raw values (section 11).

- **Reason.** `Array<int>` holds raw integers in all code. A boxed design would allocate one heap object per element in generic containers.
- **Reason.** `i64` stays a full 64-bit integer that matches C's `int64_t`.
- **Prior art.** Swift's value witness tables work the same way.
- **Rejected: a uniform one-word form with boxing for large values.** It made generic containers of numbers and structs allocate per element.
- **Rejected: 63-bit `int` (OCaml).** Fast generic code, but `int` no longer matches a C type.

## D14. Effect variables for higher-order functions

Decision: signatures declare effect variables with `effect E` in the type parameter list and use them after `uses`. Each one is bound by a function parameter (section 7).

- **Reason.** `map` with a pure function has only `alloc`, and `map` with an I/O function has `alloc, io`. A fixed effect list cannot state both.
- **Reason.** Inference writes the variable for private code. Only exported higher-order functions show it.
- **Rejected: higher-order functions accept only pure functions.** Too strict. Mapping over files to read them is common.
- **Extended by D78.** A parameter of generator type binds an effect variable too.

## D15. Strings indexed by checked byte offsets

Decision: string positions are `ByteIndex` values starting at 0, and slicing panics on a position inside a character (section 4).

- **Reason.** Byte offsets make slicing take constant time. Positions returned by searches are always valid.
- **Reason.** A distinct `ByteIndex` type stops a character count from being used as a position.
- **Rejected: character offsets.** Indexing by character would take time proportional to the index, which hides slow loops.
- **Rejected: iterators only.** Safe, but simple parsers need positions.

## D16. Git dependencies with minimal version selection

Decision: dependencies are git repositories pinned to tags, versions resolve with minimal version selection, and `narra.lock` stores hashes (section 15).

- **Reason.** Resolution needs no solver and gives the same result on every machine.
- **Reason.** No registry to run at the start.
- **Revisit when.** The number of packages makes discovery or name squatting a problem.

## D17. `async` and `await` on an explicit event loop

Decision: async functions use TypeScript's `async function` and `await`. Every call to an async function needs `await`. Tasks run on an event loop from `std/async`, started with `Async.run` and `Async.spawn` (section 8).

- **Reason.** `await` marks every point where a task can suspend, at the call itself. A reader does not need to look up the called function.
- **Reason.** A call without `await` is an error, so there are no forgotten background tasks. Concurrent work is started on purpose with `Async.spawn` or `Async.all`.
- **Reason.** The runtime stays small. The event loop is library code, and there is no work-stealing scheduler.
- **Cost.** Function coloring. An async function can only be called from another async function or through the event loop. Higher-order functions such as `Array.map` do not take async callbacks, so `std/async` has its own versions.
- **Rejected: a `yield` effect for suspension.** It showed suspension only in signatures, not at calls, and it did not match the TypeScript-style syntax.
- **Rejected: green threads with a runtime scheduler (Go).** No coloring. But the scheduler and growable stacks go against a small runtime and a C target.
- **Rejected: TypeScript's eager start and `Promise`.** An unawaited call that runs in the background is a common source of lost errors.

## D18. Indexes start at 0

Decision: arrays and string positions start at 0 (sections 4 and 6).

- **Reason.** C, the byte offsets of D15 and most other languages start at 0. Code that calls C or ports algorithms needs no index shifting.
- **Reason.** Counting loops use `Range.upTo(n)`, which stops before `n`, so loops over an array need no `- 1`.

## D19. Generators with `function*` and `yield`, compiled to state machines

Decision: generators use TypeScript's `function*`, `yield` and `yield*`. `yield` is valid only directly inside a generator body. The compiler turns each generator into a state machine (section 8).

- **Reason.** The syntax is familiar from TypeScript.
- **Reason.** Because `yield` cannot cross a normal call, only generator bodies need the state-machine form. Every other function compiles as a plain C function, and generic code needs no special copies for generators.
- **Reason.** No separate stack is allocated per generator, and no platform-specific context switching is needed in the runtime.
- **Rejected: stackful coroutines (Go).** They allow yielding from any call depth. But each coroutine needs its own stack, and switching stacks needs platform-specific code.

## D20. Structs stored inline

Decision: `struct` types are stored inline, like C structs. `Box<T>` puts a value on the heap (sections 4 and 6).

- **Reason.** Small data such as points, ranges and colors needs no allocation and no reference count.
- **Reason.** `@repr(C)` structs match C layouts directly for interop.
- **Cost.** Copying a large struct copies all its fields. `Box<T>` exists for large or recursive data.

## D21. No truthiness and no `null`

Decision: conditions must be `bool`. A missing value is `None` of type `Option<T>`. There is no `null` or `undefined` (section 4).

- **Reason.** TypeScript treats values such as `0`, `""` and `null` as false in conditions. A typed condition removes that source of bugs.
- **Reason.** A plain `T` always holds a value, so the compiler checks every place a missing value is possible.

## D22. Every function signature is written

Decision: function parameters and return types are always written. Local variable types are inferred (section 4).

- **Reason.** Each function can be type-checked from its signature without reading other bodies. This keeps checking fast and local.
- **Reason.** A reader sees a function's contract without running inference in their head.
- **Exception.** Arrow functions passed as arguments take their types from the parameter they are passed to.

## D23. Type syntax uses names, not symbols

Decision: types are written as named generics: `Option<T>`, `Array<T>`, `Map<K, V>`, `Result<T, E>`, `Generator<T>`. Tuples are the exception: their type is `#[A, B]`, like their literal (D53). There is no `T?`, `T | null`, `{T}` or `{K: V}` type syntax, and no `??` operator (section 4).

- **Reason.** A name says what the type is. A reader who has not seen the language before can read `Option<string>`, but not `string?` or `{string}`.
- **Reason.** Names are easy to search for. Symbols such as `?` appear in many other places.
- **Cost.** Signatures are longer.
- **`T[]` was considered and rejected (2026-10-28).** In a function type it is ambiguous, because `() => int[]` can mean either a function returning an array or an array of functions. It would also make `Array` the only collection type written with a symbol, unlike `FixedArray<T, N>` and `Map<K, V>`; tuples (D53) are not a collection. TypeScript accepts `Array<T>` as well, so the named form costs TypeScript users nothing. `T[]` gets a diagnostic with a fix instead (section 2).

## D24. `const` and `let`

Decision: `const` declares a binding that cannot be reassigned, and `let` declares one that can (section 2).

- **Reason.** The keyword says whether the name can change.
- **Reason.** TypeScript uses the same words. Narra goes further, since a `const` value can never change, not only its binding. Section 2 lists this as a difference from TypeScript.
- **Note.** A top-level `const` must be a compile-time constant. Inside a function, `const` accepts any expression (section 10).

## D25. TypeScript import syntax, with namespace and named imports only

Decision: `import * as Name from "path"` and `import { a, b } from "path"`. There are no default imports and no dynamic `import(...)` (section 3).

- **Reason.** These are TypeScript's own forms, so they read correctly with no new rules.
- **Reason.** `import X from "m"` means a default import in TypeScript. Narra has no default exports, so that form is a compile error instead of a different meaning.
- **Rejected: a call-style import such as `const Name = import(...)`.** It looks like a runtime call, but importing runs nothing.
- **Note.** D72 adds renaming to named imports: `import { map as mapArray } from "std/array"`.

## D26. Struct literals, defaults, spread updates and destructuring

Decision: structs use typed literals (`Point { x: 1.0, y: 2.0 }`), constant field defaults, `{ ...s, field: value }` for updated copies, destructuring in `const` and `match`, and `Box.new` with `.value` for boxes. Field shorthand in literals is not allowed (section 4).

- **Typed literals.** Without `Point { ... }`, every struct literal would need an annotation or a context that gives the type.
- **Constant defaults.** Optional settings need no builder functions. Constant values keep building a struct free of hidden calls.
- **Spread updates.** `{ ...s, port: 9000 }` is the TypeScript form for an updated copy. Narra limits it to one spread, first, with the same struct type, so it cannot merge unrelated values.
- **Destructuring.** `const { x, y } = p` and `{ x: 0.0, y } =>` read several fields in one step, using TypeScript's pattern syntax.
- **No literal shorthand.** `{ name: name }` is always written in full. `{ name }` in a literal would be a second way to write a field. In a pattern, `{ name }` is the only way to bind a field to its own name, so it stays.
- **Rejected: positional struct literals such as `Point(1.0, 2.0)`.** They depend on field order, and that form already means an enum constructor.

## D27. `mutable` parameters, marked at the declaration and the call

Decision: a function changes a caller's variable only through a parameter declared `mutable`. The call writes `mutable` before the argument. Access is exclusive for the call, and the parameter cannot escape (section 6).

- **Reason.** Every change to a caller's data is visible in the signature and at the call. A reader of either file knows the value changes.
- **Reason.** In-place updates are part of the language, not an optimization. The compiler passes a pointer, with no copies.
- **Reason.** Exclusive access and no escaping keep it memory safe with one local check per call. The reference ends when the call returns, so no lifetimes are needed.
- **Reason.** It gives generators and collections one explicit form: `Co.resume(mutable g, x)` and `Array.push(mutable xs, v)`.
- **Rejected: guaranteeing in-place updates for `x = f(x)`.** The fast path would depend on a pattern that is not visible. `y = f(x)` looks almost the same and copies.
- **Rejected keywords.** `inout` describes the mechanism instead of the meaning. `mut` is an abbreviation. `ref` suggests references that could be stored.
- **Amended by D94.** Passing a `mutable` argument that another live name shares is a compile error (E0978), not a copy. Write `copy(x)` where the sharing starts.
- **Cost.** Two ways to produce changed data: a `mutable` parameter or a returned value. The rule is `mutable` to change the caller's data, and a return value to build new data.

## D28. Scoped threads

Decision: threads start inside `Thread.scope`, which waits for all of them before it returns. A `Scope` cannot escape (section 8).

- **Reason.** No thread outlives the scope that started it, so no thread is leaked and no result is forgotten.
- **Reason.** Every value is immutable or copied, so any value can be passed to a thread. No `Send` or `Sync` traits are needed.
- **Rejected: detached `Thread.spawn`.** It allows threads that run past the code that started them, with results nobody reads.

## D29. A few identity types for shared state

Decision: `Sender<T>`, `Receiver<T>`, `Shared<T>` and `Atomic<T>` are the only safe types with identity. `Shared<T>` is used through `Shared.update` and `Shared.read` callbacks (section 8).

- **Reason.** A lock must be one object that every copy refers to. Plain values cannot express that, so these types are named and few, and easy to find with a search.
- **Reason.** Callbacks release the lock when they return, so a lock cannot be left held.
- **Reason.** Callbacks cannot be `async`, so a task cannot suspend while holding a lock.
- **Cost.** Deadlocks are still possible with nested locks. `narra audit` lists nested `Shared.update` calls.

## D30. Literals, equality constraints and floats

Decision: strings use `"..."`, template strings use backticks, and characters use `'...'`. Literals must fit their type. `Equatable` and `Hashable` are standard traits implemented automatically when possible. `==` on floats follows IEEE 754, and floats cannot be hashed (sections 2 and 4).

- **Reason.** One quote style for plain strings, and `char` needed a literal form. `'abc'` is a compile error with a fix, because TypeScript reads it as a string.
- **Reason.** Generic code that uses `==` or hashing must know its type argument supports them. The constraints `<T: Equatable>` and `<T: Hashable>` say this.
- **Reason.** Float keys break maps when `NaN` is involved, because `NaN` is not equal to itself.

## D31. Iterators are generators

Decision: `for (const x of iter)` takes a `Generator<T>`. Collections return generators (section 2).

- **Reason.** No new protocol or trait is needed. Generators already define suspend and resume.

## D32. Maps keep insertion order

Decision: map iteration follows insertion order (section 4).

- **Reason.** Output, tests and builds are the same on every run.

## D33. Slices share memory

Decision: `Str.slice` and `Array.slice` return views into the original buffer. `copy` functions make a separate copy (section 4).

- **Reason.** Parsers slice often, and a copy per slice is slow.
- **Cost.** A small slice keeps a large buffer alive until the slice is dropped.

## D34. Entry points set in `narra.toml`

Decision: each `[[binary]]` in `narra.toml` names an entry function as `"module.function"`. Its signature is `(args: Array<string>): int` (section 15).

- **Reason.** One package can build several binaries without a special `main` name or file.
- **Reason.** A package with no `[[binary]]` is a library, which needs no extra marker.

## D35. C interop details

Decision: `@repr(<integer type>)` enums with explicit values, `@export(C, "name")` for callbacks, `CString` in `std/ffi`, and a `[link]` table in `narra.toml` (sections 9 and 15).

- **Reason.** These cover calling C libraries that take flags, callbacks and strings, which most C libraries do.

## D36. Runtime failures abort

Decision: running out of memory, stack overflow and integer division by zero abort the program, in every build (sections 4, 6 and 11).

- **Reason.** These failures cannot be handled where they happen in a useful way. Aborting matches panics (D9).

## D37. Recursion is found by the compiler, and self tail calls are loops

Decision: there is no `recursive` keyword. The compiler finds recursion from each module's call graph. A self-call in tail position compiles to a loop in every function (section 2).

- **Reason.** The compiler already builds the call graph. Imports cannot form cycles (D4), so recursion never spans modules except through function values.
- **Reason.** A keyword would repeat what the compiler knows. Accidental recursion is rare in Narra, since names are not shadowed and imported functions are called with a module prefix.
- **Reason.** The tail-call guarantee covers every function, not only marked ones.
- **Cost.** Recursion is not visible in a declaration. `narra query recursion MODULE` lists recursive functions.
- **Rejected: a `recursive` keyword.** It made recursion visible, but added a keyword for information the compiler already has.
- **Rejected: `@tailcall` attribute.** It marked only the optimization, not the recursion.

## D38. No shadowing, and unused names are errors

Decision: a name cannot be declared again in the same function while an earlier binding is in scope. Unused locals, parameters, imports and private functions are compile errors unless they start with `_` (section 2).

- **Reason.** Each name in a function means one thing, so a reader or an agent never has to work out which binding is meant.
- **Reason.** Unused code is removed as soon as it appears instead of accumulating.

## D39. Opaque structs

Decision: `export opaque struct` exports a struct type without its fields. Only the declaring module can build, read or change the fields (section 4).

- **Reason.** A library can enforce rules on its values, such as `start <= finish`. Without it, any module could build an invalid value.
- **Reason.** The standard library needs it for types such as `Handle<T>`.
- **Rejected: per-field visibility.** It adds a keyword to every field, and a struct with some hidden fields still cannot be built from outside.

## D40. Distinct types

Decision: `distinct type A = B` declares a new type with the representation of `B`, converted only through generated `from` and `to` functions (section 4).

- **Reason.** IDs, units and indexes with the same representation cannot be mixed up by accident.
- **Reason.** No runtime cost, since the C type is the same.
- **Reason.** With `opaque`, only the declaring module can create values, which is how `ByteIndex` is defined.

## D41. Build conditions in code instead of per-platform files

Decision: platform differences use `if` on compile-time constants from `std/build` and `@target` on declarations. Every branch is type-checked on every build (section 12).

- **Reason.** Shared code is written once. Small platform differences stay inside one function.
- **Reason.** Checking every branch on every build stops code for other platforms from breaking unnoticed, which is the main problem with C's `#if`.
- **Reason.** A reader or an agent sees every platform's behavior in one place.
- **Rejected: per-platform file suffixes (Go).** Small differences need a whole separate file, and shared logic gets copied between files.
- **Rejected: a preprocessor.** Code inside an inactive branch is never checked.

## D42. TypeScript forms with a different meaning are errors with fixes

Decision: code that is valid TypeScript but would mean something different in Narra is a compile error. The diagnostic includes an exact fix (sections 2 and 14).

- **Reason.** People and models will write TypeScript habits. A compile error with a fix is cheap. A silently different meaning causes bugs.
- **Examples.** `===` becomes `==`. `null` becomes `None`. `xs.push(v)` becomes `Array.push(mutable xs, v)`. `import X from` becomes `import * as X from`. `'abc'` becomes `"abc"`.

## D43. No semicolons

Decision: a line break ends a statement when the line could end there. A line that ends with an operator, `,`, `(`, `[` or `{` continues. A `;` is a compile error (section 2).

- **Reason.** The rule depends only on the last token of the line, as in Go, so there is one reading.
- **Reason.** The known problems with semicolons in TypeScript come from making them optional with guessing rules. Narra has no optional form.
- **Rejected: required semicolons.** They add a token to every line without removing any ambiguity the line rule leaves.

## D44. Tuples instead of multiple return values

Decision: a function that returns several values returns a tuple or a struct. The caller destructures with `const #[a, b] = f()` (section 4).

- **Reason.** One concept covers both returning several values and grouping values.
- **Reason.** A tuple can be stored, passed and returned like any value.
- **Rejected: multiple return values (Go).** A second concept for the same job, and the values cannot be stored as one value.

## D45. Counting loops through `Range`

Decision: there is no C-style `for (init; cond; step)`. Counting uses `for (const i of Range.upTo(n))` (section 2). Amended by D76: the C-style loop exists; `++` and compound assignment are still open there.

- **Reason.** One loop form, `for ... of`, covers arrays, maps, ranges and generators.
- **Reason.** `Range.upTo(n)` stops before `n`, which fits 0-based indexes.
- **Rejected: `++` and compound assignment.** They are a second way to write `x = x + 1`.

## D46. Function parameters cannot escape by default

Decision: a function-type parameter can only be called during the call. `escaping` allows it to be stored, returned, captured or sent to a thread. `@inline` copies a function's body into callers (section 2).

- **Reason.** A non-escaping closure's environment lives on the caller's stack, so passing an arrow function to `Array.map` allocates nothing.
- **Reason.** The cost of an escaping closure, one heap allocation, is visible in the signature.
- **Reason.** `@inline` on small higher-order functions removes the indirect call, so `Array.map` with an arrow function compiles like a loop.
- **Prior art.** Swift makes closure parameters non-escaping by default and requires `@escaping`.
- **Rejected: escape analysis without a marker.** It would give the same speed. But a change inside one function could turn a free closure into an allocation for every caller, with no visible sign.

## D47. Fixed-size arrays and vector types

Decision: `FixedArray<T, N>` is stored inline, with `const N: int` generic parameters. `std/simd` provides vector types compiled to vector instructions (section 4).

- **Reason.** Small arrays such as a 4x4 matrix or a 16-byte key need no heap allocation and can live inside structs.
- **Reason.** Numeric code needs vector instructions without writing C.

## D48. Regions for bulk allocation

Decision: `Region.run(f)` allocates every heap value created during `f` from one block and frees the block when `f` returns. Values leave only by copying (section 6).

- **Reason.** Work with a clear end, such as one request or one compile, frees thousands of values in one step. No reference counts are updated.
- **Reason.** Copying on the way out keeps the rule that no value can point into freed memory.
- **Cost.** The result is copied out. Large results should be kept small, such as a summary instead of the whole tree.
- **Superseded by D113.** Regions are dropped.

## D49. Copies on shared values are made visible

Decision: `narra check --report-copies`, `NARRA_TRACE_COPIES=1` and `@unique` let variables show where an update copies a shared value (section 6).

- **Reason.** Copy-on-update is correct but hidden. A copy of a large array in a hot loop is the main source of unexpected slowness in this memory model.
- **Reason.** `@unique` turns the fast path into a checked promise in debug builds, at no cost in release builds.
- **Rejected: making every copy explicit, as Rust's `.clone()`.** Every shared value would need copy calls, which goes against the value model.

Superseded by D94: copies are written as `copy(x)` and a debug build reports the copies on write that no `copy(...)` explains. `--report-copies`, `NARRA_TRACE_COPIES` and `@unique` were never built and are removed.

## D50. Constant parameters and reads go through pointers

Decision: large constant parameters are passed by pointer, and reads of fields and elements go through pointers without copying (section 11).

- **Reason.** Value semantics do not require physical copies. Parameters are constant and access is exclusive, so a pointer is indistinguishable from a copy.
- **Reason.** It removes the cost of passing large structs and of reading from containers, with no syntax.

Amendment (node const-params-pointer, 2026-11-10). Built for parameters; reads of fields and elements still copy:

- **Limit.** A constant parameter whose C value is over 16 bytes is passed as `const T*`: structs, inline enums (D99) and ranges. The C ABI already passes such a struct through memory, as a pointer to a copy the caller makes on arm64 and as a copy on the stack on x86-64, so the copy was all the by-value form added. The size is the C layout (field alignment included), computed once per struct and enum in `finish` (`isPassedByPointer`, `selfhost/src/check.nra`).
- **One convention per type.** The choice depends only on the parameter's type, so direct calls, generic instances, trait implementations, function types, thunks for named functions and arrow functions agree. The generated `retain_*` and `release_*` functions of a large type take a pointer too.
- **Arguments.** A place (a variable, a field path, a parameter) is passed by address. Any other value (a call result, a literal, a constant) is first stored in a temporary of the caller.
- **Where the value is copied.** The callee cannot change the value: the caller keeps it for the call, E0319 rejects passing a variable as `mutable` and using it in another argument, and E0614 rejects a closure argument that assigns a variable another argument uses. Three places keep the parameter past the call or change it, and copy it: a generator or coroutine frame copies it when created; a closure environment copies a captured parameter, and the closure reads it through a pointer to that copy; a function with self tail calls stores each new value in a variable of its own (`<name>_held`) after all new arguments are evaluated, and points the parameter at it.
- **Measured.** `narrac emit selfhost`: 3.16 G to 2.64 G instructions retired (-16.6%) on the batch-4 branch after option-inline and perceus-reuse.

## D51. Parameters reached through a function value are escaping

Decision: a function type has no `escaping` marker, so the parameters of a function value are treated as escaping. An argument passed through a function value must be an escaping value, and a function-type parameter of an arrow function may be stored. This makes D46 stricter.

- **Reason.** The caller of a function value cannot see which function it calls, so it cannot know whether that function keeps an argument. Treating every such parameter as escaping keeps a stack environment from outliving its call.
- **Cost.** A non-escaping parameter cannot be passed through a function value, and an arrow function passed that way gets a heap environment.
- **Rejected: `escaping` inside function types.** It would add a marker to every function type that takes a function, for a rare case.

## D52. A parameter whose type is a type parameter is escaping

Decision: only a parameter written with a function type, such as `f: (x: T) => U`, can be non-escaping. A parameter written as a type parameter, such as `v: T` in `id<T>(v: T): T`, is escaping, even when `T` is a function type at a call. This makes D46 stricter.

- **Reason.** A generic body may store or return a `T`. Whether the parameter escapes must not depend on the type argument, or the same body would be valid for some calls and not others.
- **Cost.** A non-escaping parameter cannot be passed to a generic `T` parameter.

## D53. Tuple literals and types use `#[...]`

Decision: `#[1, "a"]` builds a tuple, `const #[a, b] = t` destructures one, and `#[0, name]` matches one in a pattern. The type is written the same way: `#[int, string]`, nested as in `Array<#[int, string]>`. A one-element `#[T]` is an error, as type and as literal. `[a, b]` is always an array (sections 2 and 4).

- **Reason.** It is the syntax of the JavaScript Records & Tuples proposal, so it reads as a tuple to TypeScript users.
- **Reason.** `#[` starts nothing else, so a tuple never depends on the expected type. It works in generic calls such as `swap(#[1, "a"])`, where no expected type exists.
- **Reason.** Tuples are the one type written with a symbol rather than a name (D23). The type mirrors the literal and the pattern, so `#[int, string]`, `#[1, "a"]` and `#[n, s]` read as one form.
- **Rejected: `Tuple<A, B>` as the type.** It would be the only type whose values are not written with its name, and it keeps `Tuple` out of user code as a name.
- **Rejected: `(a, b)`.** The parser would need lookahead to tell it from the parameters of an arrow function.
- **Rejected: `Tuple(a, b)`.** It is verbose, and it makes `Tuple` a reserved value name.
- **Rejected: `[a, b]` with a tuple as the expected type.** The same text would build an array or a tuple depending on context.
- **Note.** D44 now destructures with `const #[a, b] = f()`, and D23 lists tuples as its one exception. `Tuple` is not a prelude name.
- **Note.** An element is read with `pair[0]`, as in the JavaScript proposal and in TypeScript, so the parser needs no new syntax. Rejected: `pair.0` (Rust, Swift), which would also make the lexer split `pair.0.1`.

## D54. C names are hashed, built in one file

Decision: every C name comes from `compiler/internal/narra/cnames.go`. A declaration is `<kind>_<module hash>_<name>`. An interned type (generic instance, tuple, array, function type, box, enum payload) is `<kind>_<head>_<hash>`, with the hash over `head|arity|arg ids`. The hash is xxHash32, seed 0, written by hand. A process-wide table panics with an internal error if two different things get one name. `Emit` writes a comment table that maps each hashed name to its type. `__` and leading or trailing `_` are allowed in user names.

- **Reason.** Hand-built names caused three collision bugs in wave 2 (`__` in names, prelude names, tuple arity). One builder and a checked table remove the class.
- **Reason.** xxHash32 was 1.7 to 2.7 times faster than FNV-1a on short names, and mixes better. The self-hosted compiler ports it with `*%` and rotates.
- **Rejected: FNV-1a.** In the Go standard library, but slower and weaker.
- **Rejected: `hash/maphash`.** The seed is random per process, so names would change between runs.
- **Cost.** Generated C reads less well. The comment table and the readable head in each name make up for it.

## D55. Fielded enum variants live on the heap, and `Box<T>` exists

Decision: an enum with at least one fielded variant is `{ tag, payload pointer }` (since D99, only when it reaches itself or its payload is over 32 bytes). The payload is counted and shared by copies, and never mutated. Freeing uses an iterative worklist, so deep structures do not overflow the C stack. `Box<T>` is a counted heap cell with a read-only `.value`, for recursive structs (`Box.new(x)`). A user type named `Box` hides the builtin.

- **Reason.** SPEC section 6 asks for this, and recursive enums (an AST) need it.
- **Cost.** Every `Some(x)`, `Ok(x)` and `Err(e)` allocates (since D99, only for heap enums). The user accepted this. It made the `interp` benchmark about 2x slower (0.39 s against 0.24 s) through a retain and release of each loop item; since node `perceus`, for-of items and `is`/`match` bindings borrow, and `interp` runs in 0.16 s.
- **Rejected: inline payload with a pointer only for recursive fields.** Layout would depend on the type's shape, and the self-hosted compiler would need two code paths. Superseded by D99: an enum that does not reach itself and has a payload of up to 32 bytes is stored inline; this decision still holds for the rest.
- **Limit.** User functions still recurse on the C stack; about 20000 deep overflows under ASan. Not solved here.

## D56. Polymorphic recursion is an error

Decision: a generic type whose declaration reaches itself with a larger argument (`G<Array<T>>` inside `G<T>`) is a compile error at the declaration. Recursion with the same arguments is allowed.

- **Reason.** Each instance would need a larger one without end, so monomorphization never stops.
- **Rejected: an instantiation depth limit.** The error would point at a use, not the cause.

## D57. Fallible I/O returns `Result<T, string>`

Decision: `std/fs`, `std/process` and `std/env` return `Result<T, string>` or `Option<string>`. The language has no unit value, so `writeText` returns `Result<int, string>` with the byte count.

- **Reason.** The language has no exceptions, so failure is a value the caller must check.
- **Cost.** `writeText` carries a number nobody needs, until a unit type exists.

## D58. Effects: exported functions declare, private ones are inferred

Decision: an exported function's body effects must be inside its declared `uses`, and callers trust the declared set. Private functions and arrow functions are inferred by a fixed point over all bodies, so recursion works. The entry function has every effect. `alloc` comes from array literals, template strings with parts, string `+` and enum constructors with fields, besides builtins that declare it. An effect variable (`<effect E>`) takes the effects of the arguments passed to the parameters whose function type names it.

- **Reason.** Signatures are the module boundary, so they must state effects. Inside a module, writing `uses` on every helper is noise.
- **Reason.** Making private higher-order functions strict rejected valid code (found in review of #14).
- **Cost.** A call through a function value charges the effects of its type, so a function value is only as precise as the type it is stored in (D86). A top-level constant that holds a function with effects must write them in its type.

## D59. Diagnostic codes come from the message format

Decision: each code names one message format in `diagnostic_codes.go`, and `codeFor` finds the code from the format string at the call site. Codes are grouped in ranges of 100 by area. A test fails when a format has no code. Codes are never renumbered or reused.

- **Reason.** The alternative, a code argument at about 230 error sites, would touch every hot file.
- **Cost.** Two sites with the same format share a code, and a non-literal format gets `E0000`.
- **Note.** Diagnostics have a position, not an extent; JSON `range.end` equals `range.start`. Fix edits have real ranges.

## D60. String positions are `int` byte offsets, and slices copy

Decision: `Str.slice`, `charAt`, `nextChar` and `indexOf` use `int` byte offsets, and panic on a position inside a character. A slice is a copy of the bytes. `StringBuilder` is counted and copied on write when shared. Both differ from the spec and are listed in `compiler/README.md`.

- **Reason.** A view needs a parent pointer in `lstr`, which touches `runtime.h` and every release path. `ByteIndex` as a distinct type can come later, now that distinct types exist.
- **Cost.** Slicing allocates.

## D61. Top-level constants: scalars inline, others built on first use

Decision: a scalar or fieldless-constructor constant is emitted at each use. Any other constant gets storage, a ready flag and a getter that builds it on first use and returns it borrowed; `narra_consts_release` frees it before the leak report. No code runs at startup. A constant may not call a function.

- **Reason.** SPEC section 10 asks for no initialization code. Static C data for structs, arrays and maps would need a constant evaluator and a static layout for counted values.
- **Cost.** The first-use build is not thread safe; threads must revisit it. Errors such as `1 / 0` panic at first use, not at compile time.

## D62. Distinct types convert by name

Decision: `distinct type A = B` makes a new type with `B`'s C type. `A.from(b)` wraps and an unwrap named after the base (`A.toInt`, `A.toString`) unwraps; both compile to the value itself. `==`, `!=` and map keys work when the base supports them. Arithmetic and mixing with the base are type errors. An `opaque` distinct type can only be wrapped in its own module.

- **Reason.** Naming the unwrap after the base reads like the existing `Int.toString` style and needs no generic `unwrap`.
- **Cost.** No `implements` or `derives` on distinct types yet (built, D108), and no generic distinct types.

## D63. The self-hosted compiler uses integer node ids and is ported soon

Decision: the self-hosted parser gives every expression, pattern and local an integer id, and the checker keeps its results in side tables indexed by id. Types are a recursive `enum Type`; structs and enums are an index into a declaration table. The port starts now: features of milestones m4-m7, except opaque-distinct, wait until after self-hosting.

- **Reason.** The Go checker writes into AST nodes and compares pointers. Narra has value semantics and immutable shared enum payloads, so a line-by-line port is impossible there. Ids work today with no new library.
- **Reason.** Each feature built in Go first must also be ported, so building them later costs less.
- **Rejected: `std/arena` first.** Same design with checked handles, but one more M node before the port.
- **Cost.** About 10-15% more code in check and emit, and every pass threads a context struct.

## D64. Maps keep insertion order

Decision: `Map<K, V>` iterates in insertion order. Removal leaves a dead entry; inserting the key again moves it to the end. A key type with a hand-written `implement Equatable` must also implement `Hashable`, and the reverse. Float keys, functions and maps are not keys. `m[k]` is `Option<V>`.

- **Reason.** Deterministic order keeps the compiler's output stable without sorting.
- **Cost.** Maps do not implement the standard traits yet, so a map cannot be compared or used as a key.

## D65. `std/test` catches panics in a child process

Decision: `Test.panics(f)` and `Test.panicsWith(f, message)` run `f` in a child process made with `fork`. The child sets a pipe as the panic hook (`narra_panic_fd` in `runtime.h`), so a panic writes its message there and calls `_exit(101)`; a closure that returns calls `_exit(0)`. The parent reads the pipe until it closes, then waits for the child and checks the exit status. The child has a timeout (`alarm`, 10 seconds or `NARRA_TEST_TIMEOUT`); a closure that runs past it fails the test. Only `narra test` builds contain the std/test runtime and the test blocks. The functions of `std/test` can be called only inside `test` blocks (error E0907); the import itself is allowed anywhere, since test blocks are not part of a non-test build.

- **Reason.** Measured on macOS (clang, `-fsanitize=address,undefined`, `NARRA_CHECK_LEAKS=1`): `testdata/std_test.nra` forks 11 times (once inside a child) and the failure cases in `std_test.go` fork 3 times, all clean in debug and release builds. The child's heap is a copy, so its allocations never reach the parent's leak count, and the child skips the leak report through `_exit`. No change to how values are freed was needed.
- **Rejected: `setjmp`/`longjmp`.** It would skip every release between the panic and the jump, so the leak check fails after each caught panic unless panics unwind, and a panic can leave a value half built. Not tried, because fork passed.
- **Rejected: an import error in non-test builds.** A file with tests and a `run` entry must still build as a program.
- **Leaks on failure.** A failed assertion frees what it built except the final message, which `narra_panic` prints; the process then exits 101 and the leak report, which runs only at the normal end of `main`, does not run.
- **Cost.** POSIX only (`fork`, `alarm`); Windows needs another design (a re-run of the test binary per closure). Each call costs one fork. Changes `f` makes to mutable state are lost, which is also what makes the capture safe. A crash in the child (signal, sanitizer report) fails the test instead of counting as a panic. When a nested `Test.panics` runs past the timeout, the inner and the outer timeouts race. An empty `message` matches any panic, and the match stops at a NUL byte.

## D66. The test runner forks per test and golden files live in `testdata/`

Decision: the main of a test build runs each `test` block in a child process (`fork`). The child sets `narra_panic_fd` and `narra_panic_pos`, so a panic writes `<position>\n<message>` to a pipe and exits 101; the parent prints `ok - <name>` or `FAIL - <name>: <message> (<position>)`, goes on, and ends with `N passed, M failed` and exit code 1 when a test failed. The child frees its constants and runs the leak check after its test, so a leak fails that test alone. `--filter <text>`, `--time` and `--golden-dir <dir>` are arguments of the test binary; `narra test` passes them on (the golden directory is computed by the Go driver, so the generated C holds no path and stays byte-identical across machines). Each test has an `alarm` limit (10 seconds or `NARRA_TEST_TIMEOUT`); the parent reports `timed out after N s`. A filter with no match prints `no tests match "<text>"` and exits 1; a file with no tests exits 0. `Test.golden(name, actual)` compares with `<dir>/<name>.golden` (`<package>/testdata`, or the file's directory for a single file; without the flag, `testdata/` relative to the working directory) and rewrites the file when `NARRA_UPDATE_GOLDEN=1`.

- **Reason.** D65 already showed fork works under the sanitizers and the leak check. Per-test processes give isolation and let the run continue, with no change to how panics unwind.
- **Filter by argv.** An environment variable would leak into the nested processes of the tests and is invisible in a command line; argv also lets the binary run alone.
- **Timing is opt-in.** The output is compared in tests, and times vary.
- **`io` in test blocks.** The effect pass already ignores the effects of a `test` body (`Test.panics` declares `io` and is called freely), so `Test.golden` declares `io` and needs no `uses`. Helper functions called from a test still declare their own effects.
- **Golden location.** `testdata/` keeps the files out of `src/`. A single file has no package, so the golden file sits next to it.
- **Cost.** POSIX only. A `Test.panics` closure inside a test gets `min(limit, left - 1 s)`, at least 1 s, where `left` is read from the pending alarm, so the closure's timeout message comes before the test's; a test limit of 1 s therefore races (use 2 s or more). Crashes print the signal name (`strsignal`). The runner has a test-only hook, `NARRA_TEST_FORCE_LEAK`, to test the leak report; it exists in every test binary, and setting it makes every test fail with a false leak. `--golden-dir` is a public option of the test binary, documented in SPEC section 13; `narra test` sets it. The failed-assertion message is no longer on stderr as `panic at ...`; it is on standard output in the `FAIL` line. The exit code of a failed run changed from 101 to 1. Generated C of every test build changed.

## D67. Prelude types do not bring their functions

Decision: the only global functions are `print`, `assert` and `panic`. The functions of `Array`, `Map`, `Range` and `Box` are the std modules `std/array`, `std/map`, `std/range` and `std/box`, registered with `registerModule` like `std/string`. The types and constructors stay global because syntax produces them (`[]`, map literals, `is`, `match`, `derives`). An import alias may equal a type name, so `import * as Array from "std/array"` makes `Array.push` the module function while `Array<int>` stays the type. A call such as `Array.push` without the import is error E0908 with a fix that adds the import line. A user type named `Box` or `Map` still hides the prelude type, and then `Box.new` is the user's, unless the module also writes `import * as Box from "std/box"`: then the module wins for `Box.new`.

- **Reason.** User decision 2026-10-30: do not expose global functions. One rule for every function: it comes from a module.
- **Rejected: a prelude that re-exports the functions as globals.** It keeps the old behavior for no gain.
- **Cost.** Every program that uses these functions gains one to four import lines. Positions in goldens shift.
- **Note.** D72 replaces the alias rule: an import alias may no longer equal a type name, and the std modules take plural aliases (`import * as Arrays from "std/array"`). The case where `import * as Box` wins over a user type `Box` is gone.

## D68. Type arguments on map and generic struct literals

Decision: a map literal or a generic struct literal may carry type arguments after the name: `Map<string, int> {}`, `Map<string, int> { "a": 1 }`, `Pair<int, string> { a: 1, b: "x" }`. The type arguments fix the type of the literal, so it no longer depends on the expected type. When both exist they must be the same type (E0237). Arity, the map key rules and each key, value and field are checked against the written types with the same code that checks a type annotation. `Map<K, V> { ...spread }` does not exist, and `Pair<A, B> { ...s, a: 1 }` requires `s` to have the written type. Arrays get no form: `let xs: Array<int> = []` stays.

The parser decides by lookahead. After a capitalized name, a `<` starts type arguments only when the tokens up to the matching `>` are names, `.`, `,`, `#[`, `]` and nested `<...>` (`>>` closes two levels) and the next token is `{`. Otherwise `<` is the less-than operator. Function types are not allowed inside literal type arguments, because `(` is not in the set; they can still be passed through an annotation.

- **Reason.** User decision 2026-10-30: an empty map needs no variable annotation and can be passed straight to a generic function. D23 keeps names over symbols, so there is no `{K: V}` type and no `#{...}` literal.
- **Rejected: a bare `Map {}` with inference from later uses.** The checker checks one expression at a time and has no place to hold an unresolved type.
- **Rejected: `Map::<K, V> {}` or `Map.of<K, V>()`.** The first adds a token the language does not have. The second is a function call, and the literal form already exists.
- **Cost.** Two parsers carry the lookahead. A comparison such as `A < B > { ... }` between capitalized names is read as a literal, which no valid program writes.

## D69. `std/option` and `std/result` helpers

Decision: two std modules, `std/option` (`map`, `andThen`, `withDefault`, `orElse`, `isSome`, `isNone`, `okOr`) and `std/result` (`map`, `mapErr`, `andThen`, `withDefault`, `ok`, `err`), registered like `std/array` (D67): the alias equals the type name and the call needs the import. Callbacks are non-escaping function parameters whose effects flow to the call, like `Array.map` with `<effect E>`. A capturing arrow function passed directly gets a stack environment, so a call allocates only the new `Some`, `Ok` or `Err` payload and nothing for the closure. There is no `unwrap` or `expect`.

- **Reason.** User decision 2026-10-30. `SPEC.md` already documented `Option.withDefault`. The helpers never return early from the caller, so section 5 stays true: an error path that stops is an `is` or `match`.
- **Implementation.** Builtins with a new field `Builtin.Callbacks` (argument indexes); the effect pass adds the effects of those arguments to the call. Five new diagnostics, E0909 to E0913.
- **Rejected: `unwrap` and `expect`.** They hide a panic where the spec wants a visible branch.
- **Cost.** `Option.map` and the other helpers that build a value allocate its payload (`alloc` effect). A callback passed as a stored local (`const f = ...`) is a heap closure, created once, not per call.
- **Note.** Under D72 the alias is plural: `import * as Options from "std/option"`, `import * as Results from "std/result"`.

## D70. The self-hosted checker keeps body results per checked body

Decision: the self-hosted body checker keeps the type of each expression, what each name or call resolves to, and the locals in tables of one checked body (`BodyInfo` in `selfhost/src/check.nra`), indexed by `id - first`, where the body's node ids lie in `[first, first + length)`. A function, test, constant value, field default and each instance of a generic function is one body. Tables that do not depend on the instance, such as `paramTypes`, stay package-wide and are indexed by id.

- **Reason.** Go checks a generic function once per instance on a cloned AST, so the same node gets a different type in each instance. Narra does not clone: an instance reuses the same syntax and ids, so the results must be keyed by body as well as by id.
- **Reason.** A table sized by the package's id count for every body would make checking quadratic in the number of bodies. The id range of one body is about its own size.
- **Rejected: one package-wide table with a `Map<int, Type>` per instance.** It needs the same body key, and every lookup hashes.
- **Cost.** Each body walks its nodes once to find its id range, and the passes after the checker (the emitter) must look up the body of the code they emit.

## D71. Enum constructors are always qualified

Decision: a user enum's constructors are written with the enum's name, in expressions and in patterns: `SchoolPerson.Teacher`, `SchoolPerson.Student("x")`, `SchoolPerson.Teacher =>`. Importing the enum is enough. A bare constructor is a compile error with a fix that qualifies it. `Some`, `None`, `Ok` and `Err` stay bare as prelude names. Constructors of different enums never clash, and two constructors with the same name in one enum are an error (section 3). Debate: `roadmaps/debates/qualified-enum-constructors/debate.md`.

- **Reason.** A bare constructor can be hidden by a local with the same name, which then compiles with a different meaning when the types match. D2 forbids that.
- **Reason.** TypeScript writes enum members as `Color.Red`, and Rust writes `Enum::Variant`. Both readers expect the qualified form.
- **Reason.** It removes the ambiguity rule the spec never finished. Two enums may share a constructor name, and a struct `Circle` can sit next to `Shape.Circle(c: Circle)`.
- **Rejected: bare names in patterns, resolved from the matched type.** User decision 2026-10-31: one rule for every position is worth the longer match arms.
- **Rejected: a Swift-style `.Teacher` shorthand where the type is known.** It has no TypeScript precedent. User decision 2026-10-31: never.
- **Rejected: keeping bare constructors with a written ambiguity rule.** It keeps the shadowing hazard.
- **Cost.** About 1,100 sites in `selfhost/` and `compiler/testdata/` change, through the compiler's own fix. Names that were prefixed to avoid clashes (`Type.TStruct`, `Token.TokIdent`) stutter until they are renamed.

## D72. Import aliases do not equal type names, and named imports can rename

Decision: an import alias may not equal a type name visible in the module (prelude, declared or imported), and two imports may not share an alias. The std modules of the capitalized prelude types take plural aliases by convention: `Arrays`, `Maps`, `Boxes`, `Ranges`, `Options`, `Results`; their paths do not change. Named imports accept `{ a as b }`. Importing a constructor by name is an error whose fix imports its enum (section 3). Debate: `roadmaps/debates/qualified-enum-constructors/debate.md`.

- **Reason.** Under D71, `Shape.Circle` is a constructor. An alias `Shape` would give the same text a second meaning. TypeScript also rejects an import that conflicts with a local declaration.
- **Reason.** Plural is one rule the fix can suggest for every module, as in Java's `Arrays` and Guava's `Maps`. It is only a convention: any alias that follows the rules works.
- **Reason.** `map` exists in `std/array`, `std/option` and `std/result`, so named imports need renaming to be usable. `as` means the same thing as in TypeScript.
- **Rejected: lowercase aliases (`array.push`).** They break the capitalized style of `Str` and `Int` and clash with locals named `array` or `map`.
- **Rejected: renaming the module paths to `std/arrays` and the rest.** The alias is enough.
- **Cost.** 107 imports and about 700 calls in `selfhost/` and `compiler/testdata/` change, through the compiler's own fix. Amends D25 and D67.

## D73. Sum types keep the `enum` keyword

Decision: sum types are declared with `enum`, not with ML-style `type T = | A | B(x: int)`. Structs keep `struct`, not `type T = { ... }`. `Red = 1` in an enum without `@repr` gets an error whose fix adds `@repr(i32)` (section 9). Debate: `roadmaps/debates/sum-type-syntax/debate.md`.

- **Reason.** In TypeScript, `type Shape = Circle | Square` is a union of existing types. The ML form would make the same text declare new constructors, which D2 forbids.
- **Reason.** Every TypeScript enum that Narra accepts keeps its meaning: fieldless members, read as `Color.Red` under D71. Payloads are new syntax with no TypeScript meaning. Rust and Swift use `enum` the same way.
- **Reason.** `type` already declares aliases. Making it declare a nominal type depending on the first token after `=` gives it two meanings.
- **Rejected: `type Point = { x: f64 }` for structs.** In TypeScript that is a structural alias, while Narra structs are nominal. No case in the checker or emitter would go away.
- **Cost.** None beyond the `Red = 1` diagnostic.

## D74. No local function declarations

Decision: a function cannot be declared inside another function. `function` in a function body is a compile error (E0930) that says to declare the function at module level as a private function and pass the enclosing values as arguments. The error offers no automatic fix. Arrow functions bound to `const` stay the way to write a helper that captures (section 2). Debate: `roadmaps/selfhost/debate/local-functions/debate.md`.

- **Reason.** In TypeScript a nested function captures the enclosing locals. A non-capturing version reads a module-level name where TypeScript reads the local that shadows it, so the same text would print 2 in Narra and 11 in TypeScript. D2 forbids that.
- **Reason.** Module-level private functions already recurse and call each other. The self-hosted compiler writes all 648 of its helpers that way.
- **Reason.** An error can later become local functions without changing any program that compiles. Shipping non-capturing local functions and adding capture later would change working programs.
- **Rejected: non-capturing local functions, hoisted within their block (PR #66).** Renaming at parse time left six defects, and fixing them needs scope analysis in both compilers. The design is recorded in `roadmaps/selfhost/nodes/local-functions/outcome.md`.
- **Rejected: capturing local functions.** Nothing uses them, and they would add capture analysis, an ordering rule for hoisting and environments to both compilers.
- **Rejected: a fix that moves the function to module level.** It changes the meaning when the body reads a shadowed name, and it breaks helpers that use the enclosing type parameters.
- **Cost.** TypeScript code with nested functions must be rewritten by hand.

## D75. Block expressions, and `if` and `match` as values

Decision: a block has two forms. A block in statement position is a block statement, as in TypeScript. A block in value position (after `=`, as an argument, as an operand, as an `if` branch or `match` arm used as a value) is a block expression. A block expression produces its value with `return v`. `return`, `break` and `continue` stop at the nearest block expression, as at a function body: a `return` anywhere inside it, also inside nested block statements, loops and `match` arms, ends the block expression, and a `break` or `continue` to a loop outside it is a compile error. `if (c) { ... } else { ... }` and `match` with block arms produce values when they are in value position. Decided by the maintainer on 2026-11-04.

- **Reason.** The two forms are told apart by position, so each `return` has one target: the nearest enclosing function body or block expression.
- **Reason.** Narra never returns implicitly. A block's value comes from `return`, not from its last expression as in Rust or ML.
- **Reason.** Narra has no object literals. Struct literals are named (`P { x: 1 }`), or context-typed when the first tokens after `{` are `}`, `...` or `name:` (`const p: P = { x: 1 }`; field shorthand `{ x }` is already an error). Maps write `Map<K, V> { ... }`. Every other `{` in value position starts a block expression.
- **Rejected: the last expression of a block as its value.** That is an implicit return, which Narra does not have.
- **Rejected: a keyword for block expressions (`do { ... }`).** Position already tells the forms apart.
- **Rejected: `break` and `continue` crossing a block expression.** The block would then have no value on that path. One boundary rule for all three jumps is simpler.
- **Cost.** A block expression cannot return from the enclosing function, as in JavaScript's `(() => { ... })()`. TypeScript's `const o = { a }` is an object literal there and a block expression with no `return` here, which is a compile error. Every path of a block expression must end in `return`, and every returned value must have the same type.
- **Ternary.** The conditional expression `c ? a : b` is part of this decision (maintainer, 2026-11-04). It is an `if` in value position with one expression per branch and the TypeScript precedence: looser than `||`, right-associative.

## D76. C-style `for` loops and compound assignment

Decision: Narra has C-style `for (init; cond; step) { ... }`, including `for (;;)`, next to `for ... of`. It also has compound assignment (`+=`, `-=`, `*=`, `/=`, `%=` and the bitwise and shift forms) and `++`/`--`. All are statements with the same meaning as in TypeScript. Amends D45, whose rejections of the C-style loop and of `++` and compound assignment no longer hold. Decided by the maintainer on 2026-11-04.

- **Reason.** Loops whose step is not a fixed range (two indexes moving together, a step computed in the body, scanning until a condition) read more directly as `for (init; cond; step)` than as `while` with the step at the end of the body.
- **Reason.** TypeScript code and models write these forms constantly. Accepting them with TypeScript's meaning is allowed by D2, and spares a rewrite.
- **Kept from D45.** `for (const i of Ranges.upTo(n))` stays the usual way to count over indexes.
- **Cost.** Two loop forms where D45 had one. The details (whether `init` must be `let`, whether `++` has a value, `continue` jumping to the step, labels, the semicolon rule inside the parentheses) are settled by nodes c-style-for and compound-assign.
- **Built: the C-style loop.** `init` is `let` or empty (`const` is E0960). `condition` is a `bool` or empty (E0959). `step` is an assignment, a call or empty (E0961). `continue` runs the step. The `;` is a token only inside parentheses, so `;` elsewhere is still E0003. The name from `init` ends with the loop.

Amendment (node compound-assign, 2026-11-09). Rules for compound assignment and `++`/`--`:

- **Meaning.** `x op= e` means `x = x op e` with the target place evaluated once, so `items[next()] += 1` and `items[next()]++` call `next` once. As for `=`, the value is evaluated before the target place. The operators are `+= -= *= /= %= &= |= ^= <<= >>=` and the wrapping forms `+%= -%= *%=`. Changed by D92: the wrapping forms `+%= -%= *%=` do not exist; `+= -= *=` wrap.
- **Statements only.** They have no value and cannot be nested in an expression (E0964). Only the postfix spelling `x++` and `x--` exists; `++x` and `--x` are an error with a hint (E0964), so `--x` no longer parses as a double negation.
- **Targets.** Every target `=` accepts: a `let`, a field or element of a changeable value (D81), the contents of a `mutable` parameter. A `const` binding and a whole `mutable` parameter are rejected as for `=`.
- **Types.** The value has the type of the target (E0962). `++` and `--` take an integer of any width (E0963). Overflow, division by zero and shift checks are those of the binary operator.
- **Strings.** `s += t` joins strings and releases the old value; `+=` is the only compound form on a `string`, and `a + b` stays an error.
- **Map index.** `counts[key] += 1` panics when the key is missing, since `counts[key]` is an `Option` and the old value is needed. Insert the key first with `Maps.set`.

## D77. Non-escaping closures capture `let` and `mutable` by reference

Decision: an arrow function passed straight to a non-escaping function-type parameter may read and assign the `let` variables and `mutable` parameters of the enclosing function, by reference. Every `let` and `mutable` it uses is captured by reference, also when it only reads it. `const` bindings and non-mutable parameters keep the by-value capture. Every arrow function between the use and the declaration must be of this kind; any other closure (stored, returned, passed to an `escaping` parameter or through a function value) still cannot capture them. A variable that such a closure assigns is borrowed for the call: it cannot be passed as `mutable`, used in another argument, or captured by another closure argument. Decided by the maintainer on 2026-11-05.

- **Reason.** Same semantics as TypeScript for the common callback shapes.
- **Reason.** One simple rule for which captures are by reference: `let` and `mutable`.
- **Reason.** Cheaper than copying: the environment is on the caller's stack (D46), and a by-reference capture needs no retain or release of heap values.
- **Reason for the borrow rule.** Constant parameters are passed by pointer (D50), so `each(items, (x) => { items = [] })` would free the array the callee is reading.
- **Why it is sound.** A non-escaping closure can only be called during the call it is passed to, so a pointer to the caller's variable cannot dangle. A `let` still cannot be stored, so no cycles form.
- **What non-escaping means.** The callback runs on the calling thread during the call. A future std function that runs a callback on another thread (for example `Parallel.map`) must take an `escaping` parameter.
- **Prior art.** Swift's non-escaping closures capture `inout` parameters.
- **Rejected: by-value capture of a `let` that a closure only reads.** It would look the same only because of the borrow rule, so it buys nothing.
- **Codes.** E0612 and E0613 replace E0603 and E0604, whose rows stay unused. E0614 is the borrow rule.

## D78. Generator types carry effects, charged where the body runs

Decision: a generator type carries the effects of its body, written as on a function type: `Generator<T> uses io`. `Generator<T>` alone is pure. Creating a generator charges only `alloc`, for its frame. The body's effects are charged where it runs: a `for ... of` over the generator, a `yield*` of it, and `Co.resume`. An exported `function*` writes them on its return type; a private one gets them inferred into its type. A value with more effects than the expected generator type is a compile error; one with fewer is allowed. A parameter of generator type binds an effect variable, as a function-type parameter does (D14): `export function sum<effect E>(numbers: Generator<int> uses E): int uses E`. When a result type names the callee's effect variables (`relay<effect E>(g: Generator<int> uses E): Generator<int> uses E, alloc`), each call's result has the effects its arguments bind, so the variable's name never leaves the callee. `Generator<T>` is a value type with no `==`, hashing or `Show`. `yield` and `yield*` are statements, valid only directly in a `function*` body (section 8). Decided by the maintainer on 2026-11-05.

- **Reason.** Calling a generator function runs none of its body, so the call does no I/O. The I/O happens at each resume, which may be in another function than the one that made the generator.
- **Reason.** The effect is visible in the type that reaches the code that runs it, so a function that iterates a generator states what the iteration does.
- **Reason.** A statement-only `yield` keeps the state machine simple: no expression is ever suspended halfway.
- **Rejected: charging the body's effects at creation.** A pure function could then run I/O through a generator value it was given, with no effect in its signature.
- **Cost.** A function that returns a generator it did not declare with `function*` cannot write `uses` for itself after the result type, since the list belongs to the type; it writes a second list (`(): Generator<T> uses io uses alloc`). A private function's parameter of type `Generator<T>` accepts only pure generators; it does not act as an implicit effect variable, as a private function-type parameter does.

## D79. Coroutines are a separate type from generators

Decision: `Coroutine<In, Out>` is its own type, declared with `function*` and a `Coroutine<In, Out>` return type, apart from `Generator<T>`. Inside a coroutine, `const input = yield output` binds the value passed to `Co.resume(mutable g, input)`; the input of the first resume is dropped. `Co.resume(mutable g)` resumes a `Generator<T>` and `Co.resume(mutable g, input)` a `Coroutine<In, Out>`; both return `Step<Out>` from `std/coroutine`, whose constructors are `Step.Yielded(value)`, `Step.Done` and `Step.Panicked(message)`. Requested by the maintainer on 2026-11-07; the name `Step` was decided on 2026-11-05.

- **Reason.** `for ... of` has no input to send. TypeScript's `Generator<T, TReturn, TNext>` lets a loop send `undefined`; Narra has no `undefined` (D21), so a loop over a type that needs an input would have nothing to pass.
- **Reason.** Only coroutines need `yield` in a `const` initializer. Keeping the value-carrying `yield` to coroutines leaves plain generators with the statement-only `yield` of D78, so their state machines and their C are unchanged.
- **Reason.** The common case, a lazy sequence, keeps one type parameter: `Generator<T>`.
- **Rejected: one generator type with an input parameter, as in TypeScript.** `Generator<T, TNext>` would put an input type on every generator and make `for ... of` and `yield*` check it. The cost of the choice is two types, and `Co.resume` takes both (one argument for a generator, two for a coroutine).
- **Statement form.** `const x = yield v` is a statement with a binding, not an expression, so no expression is ever suspended halfway (D78). The binding is a `const` or `let` with one name and no annotation; its type is `In`.
- **Panics.** `Panicked` is only reported in test builds, where `Co.resume` catches a panic of the coroutine with `setjmp`. D65 rejected `setjmp` for `Test.panics`, which had a fork; here the coroutine runs in the caller's process and its state must survive, so `setjmp` is the one option. The coroutine is finished afterwards and what it held is not freed; the live-allocation count is reset to its value before the resume, so the leak check of a test stays quiet. Outside test builds a panic aborts, as everywhere.
- **Cost.** Every program carries `setjmp.h`, the panic jump pointer, the 256-byte panic text buffer and `narra_co_next`, in non-test builds too, and every generator frame grows by one field (`in`). The design stays; a build flag could drop them later. Two types, and `Co.resume` is one name for two functions chosen by argument count (the compiler maps it to `resumeGenerator` or `resumeCoroutine` of the source module `std/coroutine`; `import { resume }` by name is an error with a hint to use `import * as Co`). A resume allocates the `Step` payload, so `Co.resume` charges `alloc` besides the effects of the generator type. Memory held by a panicked coroutine leaks until the test process ends. Diagnostics name `Co.resume` for a missing `mutable` and for effects; a generator passed with an input (or a coroutine without one) still reports the mapped function's parameter type, `expected Coroutine<int, int> uses E, found Generator<int>`, because the choice of function is by argument count and the argument is not inspected first.

## D80. Cycles through identity types leak and are caught by the leak check

Decision: Narra has no cycle collector and no type rule against cycles. A reference cycle through identity objects (`Shared<T>`, `Sender<T>`, `Receiver<T>`, `Task<T>` and the planned `Cell<T>`) is a leak: memory safety holds, but the objects in the cycle are never freed and the resources they hold never close. Plain values cannot form a cycle, so every cycle passes through an identity object, and the debug leak check (`NARRA_CHECK_LEAKS`, section 13) reports it at exit. SPEC section 6 "Cycles" names the two patterns that leak and how to break them. Decided by the orchestrator on 2026-11-09, under the gate the maintainer delegated for batch 1.

- **Why plain values cannot form a cycle.** To store a reference to a value inside that value, the program holds the reference, so the value's count is at least 2 during the write, and the write copies first (section 6, In-place updates). A `let` is never stored by reference, and only a non-escaping closure captures one (D77). A `const` cannot name itself in its own initializer. The spike checked this with the self-hosted compiler: an array field that receives its own struct, a `Box` stored in its own payload and a closure stored in the struct it captures all run clean under the leak check, and the self-referencing and escaping forms are compile errors.
- **Reason.** Zero cost for programs that use no identity types, and no pause or extra header for those that do. Frees and resource closes stay deterministic, as section 6 promises.
- **Reason.** Identity objects are created by hand and are visible in the source, so a leak always has a named cause, and a test that creates one fails.
- **Prior art.** Swift (ARC) and Rust (`Rc`, `Arc`) also leak reference cycles and treat them as safe; both add weak references to break them. Nim's ORC adds a trial-deletion collector on top of reference counting, run only on objects whose type can form a cycle. CPython runs a generational cycle collector over every container object.
- **Rejected: a type rule that bans identity types inside identity payloads.** It breaks request and reply channels (`Sender<#[Request, Sender<Reply>]>`) and stops a `Cell` from holding a closure, the main reason `Cell` exists.
- **Rejected for now: a trial-deletion collector for identity objects (Nim ORC, CPython).** Each identity decrement that leaves a count above zero would record a candidate, and objects shared across threads would need a concurrent collector. It can be added later without changing any program, because it would only free memory that this rule leaks.
- **Rejected: weak references (`Weak<T>`).** They add a second handle kind for back edges, which `std/arena` handles already cover.
- **Cost.** A cycle in a long-running program grows its memory, and release builds report nothing. The leak check reports a count, not the objects, so finding the cause is by hand.
- **Cost.** A cycle that holds the last `Sender` of a channel keeps the channel open, so a receiver that reads until the channel closes waits forever. In a test this shows as a timeout, not as a leak report.
- **Limit.** The check runs at exit. In test builds, memory allocated inside a coroutine that panics is taken off the count (D79), so a cycle built there is not reported.

## D81. `mutable` changes the contents of a value, never the binding

Decision: `mutable` reaches the contents of a value, its fields and elements, and never the variable that holds it. `const` fixes the name only, as in TypeScript, and `let` adds reassignment of the name. Amends D27 (the argument no longer has to be a `let`, and the callee can no longer replace the whole value) and the deep `const` of section 2.

**Decided by the maintainer on 2026-11-07:** rules 1 to 5, including the type list of rule 1 and read-only plain parameters in rule 5.

1. **Contents types.** A `mutable` parameter's type must be a type whose contents change in place: a struct (an `opaque struct` too), `Array<T>`, `FixedArray<T, N>`, `Map<K, V>`, `Box<T>`, `StringBuilder`, `Generator<T>` or `Coroutine<In, Out>`. Any other type is a compile error at the parameter: numbers, `bool`, `char`, `string`, `bytes`, distinct types, enums (`Option` and `Result` included), tuples, function types, the prelude `Range`, and the identity types (`Sender`, `Receiver`, `Shared`, `Atomic`).
2. **Inside the callee.** Through a `mutable` parameter the callee may assign fields and elements at any depth, call the std functions that change contents (`Arrays.push`, `Maps.set`, `Str.append`, `Co.resume`) and pass the value or a part of it on as `mutable`. Assigning the parameter itself (`player = other`, `count += 1`) is a compile error.
3. **Arguments.** The argument may be a local `const`, a local `let` or a `mutable` parameter that holds a contents type, or a field or element path of one. A literal, a call result, a plain parameter and a top-level constant are compile errors. Pattern, `for ... of` and destructured bindings are the open question below.
4. **`const`.** A local `const` fixes the name. Its fields and elements can be assigned directly (`hero.hp = 1`, `items[0] = 2`, `b.value = v`), and it can be passed as `mutable`, so `mutable` adds no power that direct code lacks. A local `let` adds reassignment of the name. `@unique` may be written on either.
5. **Copies stay copies.** `const copy = hero` is a copy (copy on write, as before); changing `hero` afterwards does not change `copy`. A plain parameter is still a read-only copy: its fields cannot be assigned and it cannot be passed as `mutable`. Amended by D94: `const copy = hero` followed by a write to `hero` while `copy` is still used is a compile error (E0978), because the write would copy silently. The copy is written `copy(hero)`.

**Proposed by the spike and decided by the maintainer on 2026-11-07:** rules 6 to 10.

6. **Top-level constants are fixed in depth.** A top-level `const` cannot be changed at any depth or passed as `mutable` (E0290, as before). There are no globals, and a changeable top-level value would be one.
7. **Enums and tuples.** A struct inside an enum payload or a tuple is not reachable as a place: enum fields are fixed (E0303) and tuples have no element assignment. A struct field that holds an enum or a tuple can be replaced whole (`state.current = Some(next)`). To change a struct held in an `Option`, read it with `is`, build the changed copy, and store it back.
8. **Generics.** A parameter written `mutable value: T` with a bare type parameter `T` is a compile error, whatever its constraint. A generic instance of a contents type is fine (`mutable items: Array<T>`, `mutable g: Generator<T>`). In a trait, `mutable value: Self` is allowed, and each `implement` of that trait must be for a contents type (checked at the `implement` block). In a generic function bounded by such a trait, a local `const` or `let` of type `T` may be passed as `mutable` to that trait's `mutable Self` functions, and only to them: the bound guarantees a contents type. A `Dynamic<Trait>` cannot be passed to a `mutable Self` function (compile error at the call), because changing the boxed value through a shared box has no rule yet.
9. **Closures (amends D77).** A non-escaping closure that assigns a field or element of a captured local `const`, or passes it as `mutable`, directly or through a nested closure, captures that `const` by reference. Every closure between the change and the declaration captures it by reference, as for a `let`, and the `const` is borrowed for the call (E0614). A `const` that no closure in the chain changes is still captured by value. A closure that is not passed straight to a non-escaping parameter cannot change a captured value at all. Reason for the chain rule: a stack environment stores a by-value capture as an unretained bitwise copy, so an inner closure that pushes to the outer closure's copy could reallocate the array and leave the caller's variable pointing at freed memory.
10. **Exclusive access.** E0319, E0929 and E0609 apply to every binding passed as `mutable`, `const` included. `x = f(mutable x)` stays E0929.

**Bindings that copy part of another value are read-only (decided by the maintainer on 2026-11-07).** `match` and `is` pattern bindings (`x is Some(v)`), `for (const p of players)` bindings and destructured bindings (`const { a, b } = s`, `const #[x, y] = t`) cannot have fields or elements assigned and cannot be passed as `mutable`. On main they are owned, retained copies (`emit_match.go`), so a write would change only the copy. `for (const p of players) { p.hp = 0 }` is valid TypeScript that changes the array, so it is a compile error whose hint writes through the source (`players[index].hp = 0`); `const copy = p` first still allows a changed copy.

- **Reason.** It keeps the promise of SPEC sections 2 and 14 that valid TypeScript with another meaning is a compile error, for exactly the bindings where a TypeScript reader expects the original to change.
- **Rejected: these bindings behave like `const`** (a write changes the copy). One rule for every keyword binding, but `for (const p of players) { p.hp = 0 }` would compile and silently leave `players` unchanged.
- **Cost.** "Any binding may be passed as `mutable`" narrows to `const` and `let` declarations with a plain name.
- **Later.** A `mutable` marker on these bindings (`for (mutable p of players)`, `x is Some(mutable y)`), meaning a reference to the part rather than a copy, can be added on top of this rule without breaking programs. Node mutable-markers explores where it fits.

**Left to the node that builds `Shared`.** SPEC section 8 shows `Shared.update(hits, (mutable count) => { count = count + 1 })`, an `int` `mutable` arrow parameter that rule 1, rule 2 and E0028 reject. `Shared` is not built; that node decides the form, for example a callback that returns the new value.

- **Reason.** One meaning per keyword: `const` and `let` are about the name, `mutable` is about the contents. TypeScript programmers already read `const` this way.
- **Reason.** Requiring a `let` only to pass a value as `mutable` gave `let` two jobs. In `selfhost/src`, at least 399 of the 1016 `let` locals are never reassigned by name; they are `let` only so their contents can change.
- **Reason.** A `mutable` parameter of type `int` was an output parameter that replaced the caller's variable. Returning the value says the same thing in the signature. The corpus has three (outcome of node mutable-reference).
- **Reason for rule 8.** No trait in Narra guarantees a contents type, and no code in the four trees has a bare generic `mutable` parameter. A compiler-known marker trait can be added when a program needs one.
- **Rejected: keep `const` deeply immutable and require `let`.** The rule of D27. It keeps `const` meaning "never changes" but makes `let` the only way to change contents, so `let` marks two different things.
- **Rejected: a third binding kind `mutable name = value`.** A local reference binding. It adds a third keyword where two suffice, and it raises the question of what such a binding aliases. It goes to the inbox with `x = f(mutable x)`, to weigh again once this model ships.
- **Prior art.** TypeScript `const` fixes the name and not the object. Swift `inout` and Hylo `inout` pass exclusive access to a value for one call. Hylo's `inout` reaches the whole value; Narra's `mutable` reaches only its contents.
- **Cost.** `const` no longer means deeply immutable: a reader must look for field writes and `mutable` arguments to know a `const` struct does not change.
- **Cost.** `const b = a` followed by `a.hp = 1` now compiles and leaves `b` unchanged, where TypeScript would change both. It has no diagnostic: finding it needs a check of every copy across the function. SPEC sections 2 and 14 now name it as the one exception to "valid TypeScript with another meaning is a compile error". The case was already open for `let`.
- **Cost.** Output parameters of scalar types are gone; a function returns the value, or wraps the counter in a struct. The checker splits "the name can be reassigned" from "the contents can change".

## D82. Sized integers follow Go and Rust: context-typed literals, no implicit conversion

Decision: `i8`, `i16`, `i32`, `u8`, `u16`, `u32` and `u64` are separate types; `i64` is another name for `int`. SPEC section 4 "Numbers" states the rules. Conversions are functions named after the target type, one module per type, built by node sized-conversions.

**Chosen by the orchestrator on 2026-11-09 (the maintainer delegated this batch's gate decisions):**

1. **Literals.** A literal takes the sized integer type its context expects, else `int`, and must fit (E0294). A negative literal under an unsigned type is E0294, not E0296; E0296 is for `-x` on an unsigned value that is not a literal. `-128` is a valid `i8`: a literal directly under unary minus is checked with its sign.
2. **Context.** An operator's wanted type types the left operand, so `const m: u8 = 1 << 3` works. A literal on the left of a binary operator takes the type of the right operand (`1 + d` with `d: u8`).
3. **No mixing.** Two integer types that differ, one of them sized, are E0295 for arithmetic, bitwise operators, shifts and comparison, including `==`. The message names `<Target>.from`, `.tryFrom` and `.wrap` of the left type. Bitwise operators and shifts need operands of one integer type. Shift counts have the type of the value.
4. **Overflow.** Checked at the type's own width with `__builtin_*_overflow` on that C type, panicking in debug builds and wrapping in release builds. `MIN / -1` follows `int`. Division and remainder by zero panic in every build. Shifts by the width or more, or by a negative count, panic. Changed by D92: arithmetic wraps in every build and nothing panics on overflow.
5. **Runtime.** One macro in `runtime.h` defines the add, sub, mul, neg, div, rem, shift, wrap, `eq`, `cmp`, `hash` and `show` functions of each type, suffixed with the type (`narra_add_u8`). `hash` goes through the `int` hash, so equal values hash alike.
6. **Printing.** Template string parts stay strings (E0201). A sized value prints through `Show.show(x)`; `U8.toString` comes with sized-conversions.

- **Reason.** Go and Rust: mixed-type arithmetic hides where values change size, and the lossy cases (`wrap`) are visible at the call.
- **Rejected: implicit widening as in C.** Hides size changes.
- **Rejected: `as` casts.** A keyword with one form for lossless and lossy conversions.
- **Rejected: `Int.toI32(x)` names in `std/int`.** More than 60 names for pairs of types.
- **Rejected: literal suffixes (`200u8`).** Context typing covers them; they can be added later without breaking programs.
- **Rejected: a negative literal under an unsigned type reports E0296.** The literal is the mistake, and it names the value that does not fit.
- **Cost.** A literal on the left takes its type from the right operand, so the right operand is checked first and an error in it appears before an error in the left one.

## D83. The dynamic tree is `Value` in `std/shape`; `std/json` has `parse` and `stringify`

Decision: `Value` (`Null`, `Bool`, `Int`, `Float`, `Text`, `List`, `Record`) is declared in `std/shape`. `std/json` has `parse(text): Result<Value, string>` and `stringify(value): string`, the names of TypeScript's `JSON`. `Record` is a `Map<string, Value>`, so it keeps insertion order (D64); a duplicate key takes the last value in the first place. A number without fraction or exponent that fits `int` is `Int`, any other number is `Float`. Errors read `<line>:<column>: <reason>`; nesting deeper than 512 is an error.

- **Reason.** The `Shape` trait (node shape-trait) converts types to and from `Value` without knowing the format. A later TOML or binary format reuses it, and `std/shape` never imports `std/json`, so there is no import cycle.
- **Reason.** Narra has no single number type, and a 64-bit integer id must survive a round trip, which an `f64` cannot hold, so `Int` and `Float` are separate.
- **Alternative rejected.** `Json.Value` in `std/json`: it ties `Shape` to JSON.
- **Alternative rejected.** Reading JSON straight into typed values without a tree: faster, but needs `derives Shape` first, and JSON-RPC needs the tree for messages whose type depends on a field.
- **Cost.** One primitive, `FloatText.parse` in `std/internal/float`, for `strtod`. `stringify` recurses on the depth of the `Value` it is given; only `parse` bounds depth.

## D84. `Shape` converts to and from `Value`; the target type is an explicit type argument

Decision: `trait Shape { function toValue(value: Self): Value uses alloc; function fromValue(value: Value): Result<Self, string> uses alloc }` is declared in `std/shape`. `std/json` has `encode<T: Shape>(value: T): string` and `decode<T: Shape>(text: string): Result<T, string>`, called as `Json.decode<User>(text)`. The compiler provides `Shape` for `bool`, `int`, `f64`, `char`, `string`, `Array<T>`, `Map<string, V>`, `Option<T>` and tuples of two to four items; `Value` and user types use `implement` blocks. A decode error is `<path>: <reason>` with the path from the root (`.users[2].age: expected int, found Text`). Decoding is strict on types (`int` takes only `Int`; `f64` takes `Int` and `Float`) and ignores extra data. Chosen by the orchestrator on 2026-11-09.

- **Reason.** An explicit type argument is TypeScript's form for a generic call, so no type-witness value is needed.
- **Reason.** Going through `Value` keeps `Shape` independent of JSON, and every implementation is ordinary Narra code with no runtime type layout.
- **Mechanism.** The prelude implementations are private generic functions in `std/shape.nra`. The checker points a `Shape` trait call on a prelude type at the matching function and its instance, so no C is written for them and `derives Shape` (node shape-derive) can emit Narra-level conversions the same way.
- **Alternative rejected.** `Json.decode(text, User)`, a type name passed as a value: it needs a new type-witness type.
- **Alternative rejected.** A constant description walked by a generic runtime: it needs layout tables (parked node layout-tables) and C code that builds reference-counted values from raw memory.
- **Alternative rejected.** `implement Shape for Array<T>` blocks written in `std/shape`: implement blocks for generic and prelude types are not supported (E0513, E0514), and lifting that is a larger change.
- **Alternative rejected.** Generating C for each type in the emitter: more code than the Narra functions it replaces.
- **Derived encoding (for shape-derive).** A `None` field is left out, and an enum value is `{"type": "Circle", ...fields}`, TypeScript's discriminated union. Rust serde's `{"Circle": {...}}` is rejected because TypeScript code cannot narrow it with a `switch`.
- **Cost.** One intermediate `Value` tree per encode or decode. Tuples above four items and sized integers have no `Shape`. A nested `Option<Option<T>>` decodes `Null` as the outer `None`. The path of an error is text; a user `fromValue` that returns a message starting with `.` or `[` is read as a path by the containers around it.

## D85. A `mutable` marker only on `for ... of` over an array

Decision: `for (mutable item of items)` binds `item` to each element of the array `items` in place, so `item.hp = 0` changes `items`. `for (const #[index, mutable item] of Arrays.entries(items))` does the same and also gives the index. `Arrays.values(items)` may be written for `items`. This is the only position the marker gets for now. Pattern bindings, destructuring and a local reference binding stay as D81 left them. Amends D81, whose bindings that copy part of a value stay read-only everywhere else. Chosen by the orchestrator on 2026-11-09 (the maintainer delegated this batch's gate decisions).

Rules of the loop form:

1. **The source is a local place.** `items` must be a local `const` or `let`, a `mutable` parameter, or a field or element path of one (`game.players`, `teams[t].players`), of type `Array<T>`. A call result (`for (mutable p of makePlayers())`), a plain parameter, a top-level constant, a `Map`, a `Range` and a generator are compile errors. These are the arguments D81 rule 3 allows for `mutable`.
2. **The element has contents.** `T` must be a contents type (D81 rule 1): a struct, `Array`, `FixedArray`, `Map`, `Box`, `StringBuilder`, `Generator` or `Coroutine`. `for (mutable n of numbers)` with `numbers: Array<int>` is a compile error whose hint is `numbers[index] = ...` in an `Arrays.entries` loop. Enum and tuple elements are errors too (D81 rule 7).
3. **The binding acts as a `mutable` parameter.** Its fields and elements can be assigned at any depth, it can be passed as `mutable`, and a non-escaping closure can capture it by reference (D77). Assigning it whole (`item = other`) is a compile error, as D81 rule 2. It cannot escape: `const copy = item` copies, as for a `mutable` parameter.
4. **The source is borrowed for the whole body.** Inside the body the source and every path that overlaps it cannot be read, assigned, passed or captured: for `for (mutable p of game.players)`, `game`, `game.players` and `game.players[0]` are errors, `game.round` is fine. This keeps `Arrays.push(mutable players, ...)` and `players = []` from moving or freeing the storage `p` points at, and keeps a read from seeing a half-changed array through a second name. `break`, `continue`, labels and `return` work as usual. A nested `for (mutable q of p.items)` borrows `p.items` and is fine.
5. **Uniqueness first.** Before the first iteration the source array is made unique, copying it when its count is above 1, as for a `mutable` argument or `items[i] = v` (D50, section 6). The loop then takes no reference to the array and the element binding takes no reference to the element.
6. **Not in `function*` or `async` bodies in the first build.** The pointer would be a frame field kept across `yield`. That is sound (the body cannot reach the source while suspended either) but needs its own emitter path; the build node reports a compile error there until a program needs it.

Positions weighed, with what happens to each:

- **Chosen: `for (mutable item of items)` and `#[index, mutable item]` in `Arrays.entries`.** `for (const p of players) { p.hp = 0 }` is the most common TypeScript loop that changes data, and D81 turned it into a compile error whose fix is an index loop. The marker makes the fix one word, with the TypeScript meaning. The element is reached through an index into storage the body cannot touch, so the reference cannot dangle.
- **Deferred: pattern bindings, `if (x is Some(mutable y))` and `Shape.Circle(mutable c) =>` in `match`, nested patterns and `while (cur is Some(mutable node))`.** D81 rule 7 wins over the marker for now. A payload is a counted heap value that copies share and that is never written (D55); a write through `y` would need a new copy-on-write step for every fielded enum, a place as subject (`x`, not `f()`), and a borrow of `x` over the arm or `if` body. selfhost/src has 0 places that read a struct out of an `Option` or enum, change it and store it back (8 text matches, all list walks that reassign the subject or a `Map` entry, `count.py -v`). The current rewrite stays: read with `is`, build the changed copy, store it back. A program that needs it reopens this item; the rules above (place subject, borrow, uniqueness) carry over, plus the payload step.
- **Rejected: destructured bindings, `const { mutable position } = player` and `const #[mutable a, b] = pair`.** Each is a local reference binding with another spelling, so it falls with the next item. Tuple elements are not places (D81 rule 7), so `#[mutable a, b]` has nothing to point at outside the `Arrays.entries` loop, where the tuple is built by the loop and the marker reaches the array element.
- **Deferred: a local reference binding `mutable frame = emitter.frames[index]`, the inbox item from the first draft of mutable-reference.** D81 rejected a third binding kind, and the counts do not overturn it. selfhost/src has 11 functions that write through one element path 3 times or more (49 writes), and most of them call `f(mutable checker, ...)` between the writes, which a reference into `checker` would block until its scope ends; the user would wrap the writes in a block. The form that already exists does the same job: a function with a `mutable` parameter, called once with the path, `markHinted(mutable checker.bodies[body].closures[closure], ...)`. Weigh again when a hot loop needs it.
- **Rejected: `x = f(mutable x)`.** It stays E0929 (D81 rule 10). With D81 a `mutable` parameter changes contents and the result is a separate value; assigning the result to the same name in one statement would replace the value the call just changed, or the call would change a value about to be dropped. Either reading surprises. Write `f(mutable x)` and return nothing, or `x = g(x)` with a plain parameter.
- **Out of scope: `mutable` arrow parameters** (`(mutable p) => ...`, E0028) and `Maps.entries` values. Arrow parameters are parameters, section 6. A map value in place needs a pointer into a hash table that the body could rehash; it waits for a program that needs it, with the same borrow rule.

- **Reason.** The marker reaches the same contents a `mutable` parameter does, so the loop form adds no new kind of reference: the element pointer is what `mutable items[index]` passes today, taken once per iteration.
- **Reason for borrowing the whole source.** Rust allows no use of the vector during `iter_mut` either. A rule per overlapping path (reads allowed, writes not) would need the checker to prove a read does not see the element being changed; one rule is simpler to explain and to check, and the 2 selfhost loops it would replace touch the array only through the index.
- **Prior art.** Rust: `for p in players.iter_mut()` and `ref mut` in patterns (`if let Some(ref mut y) = x`), with the borrow checker forbidding other uses of the source. C#: `foreach (ref var p in span)` over a `Span<T>` and `ref` locals (`ref var frame = ref frames[i]`). Swift: `inout` parameters only, no reference bindings, loops write `players[i].hp = 0` over `indices`. Hylo: `inout` bindings (`inout x = &y.z`) and `for inout p in &players`, with exclusivity checked statically. Narra takes the loop form (Rust, C#, Hylo) and leaves out pattern and local references (Swift's line).
- **Cost.** About 400 lines in selfhost/src: parser (the marker in a `for` head and in an `Arrays.entries` tuple pattern), AST and its dump and `fmt` (one flag on `ForStmt`), checker (place source, element type, whole-body borrow, assignment and escape rules on the binding), emitter (a pointer local in `emitArrayFor`, uniqueness before the loop, no retain of the array or the element). New diagnostics: the source is not a place, the element type has no contents, the source is used in the body, the binding is assigned whole (or reuse of that D81 code), and the generator or async body case.
- **Cost.** A loop that also needs to read another element of the source (`players[0]`) must be an index loop.
- **Counts.** `roadmaps/selfhost/nodes/mutable-markers/count.py`. In selfhost/src, 2 of 119 index loops over an array write an element of that same array (`check.nra:621`, `check/types/resolve.nra:532`); 0 `for ... of` loops write their source by index; 23 `mutable path[...]` arguments; 0 enum payload write-backs. std/src has none of these. The value of the form is the TypeScript reading, not the corpus.

## D86. Function types carry their effects

Decision: a function type is `(params) => result uses effects`, and the effects belong to the type, as D78 did for generator types. Type equality and the type key compare them; the C name of a function type ignores them, so the emitted C does not change. A function value fits a slot (a field, element, argument, return, struct literal, annotated `let`) when it does only the effects the slot lists. A function with fewer effects may go where more are allowed; one with more is a type error: `expected (int) => int, found (int) => int uses io`. A call through any function value charges the effects of its type. An effect variable in a function type names the effect variables of the function whose signature it is in (the binder, as for generators); the effect pass replaces each by the effects bound at the call.

- **Reason.** The effect pass used to follow the written type of a callee (PR #98). Stores, type parameters, and bindings without a written type (`is Some(f)`, match arms, `for ... of`, destructuring, arrow parameters) lost the effects, so a later call counted as pure.
- **How it checks.** A function value written as an arrow or a name has effects only the effect pass knows, so its type lists none. `expectType` records each function value stored where a function type with the same signature is expected; the effect pass checks what the value does (an arrow's set, a named function's, a local's tracked set, or the effects of its type) against the slot, after the fixed point. A nested position (`Array<F>` against `Array<F uses io>`) needs equal types.
- **Private functions.** A function-type parameter without `uses` on a private function stays an implicit effect variable: the call has the effects of the argument, and the store is not checked. Assigning to a local adds the effects to the local (it is tracked) instead of being checked against its type.
- **Inference.** A type argument inferred from a function value takes the value's type, which lists no effects, so `Holder { value: loud }` with an effectful `loud` is rejected. Write the type: `Holder<(value: int) => int uses io>`.
- **Constants.** A top-level constant is used from other functions and modules through its type alone, so its value counts as a store. Without a written type the constant takes the type of its value: `const step = loud` and `const steps = [quiet, loud]` are rejected when `loud` does `io`. Write the type: `const step: (value: int) => int uses io = loud`, `const steps: Array<(value: int) => int uses io> = [quiet, loud]`. An array literal's element type is the written type or the first element's, never a union of the elements' effects: a union needs the effects of private functions while types are checked, and the effect pass finds them only afterwards. The stores inside a constant's value (elements, fields, spreads) are checked like those in a function.
- **Prior art.** Koka and Effekt put effects on function types and infer them; D78 for generators in this repo.
- **Rejected: follow the written type in the effect pass.** It cannot see stores or type parameters.
- **Rejected: a unique type per arrow or named function with its effects resolved later.** Two closures in one array would have different types, and a generic function would be instantiated once per closure.
- **Cost.** Slots typed without `uses` that hold effectful closures now need `uses` (4 fields in selfhost, 2 test programs). Instances of one generic with function types that differ only in effects share a C name.

## D87. Named arguments, in any order, with every argument passed

Decision: a call can name its arguments, `move(x: 1, y: 2)`, spelled like struct literal fields. Positional arguments come first, then named ones in any order. A positional argument after a named one is an error, and each parameter is passed exactly once, by position or by name. `mutable` follows the colon: `buf: mutable xs`. Names work only when the callee is a declaration with parameter names; a call through a function value or a std builtin registered without names takes positions only, with an error that says so. Arguments are evaluated in the order they are written. Amends D12, which ruled out labeled arguments; the rest of D12 stays, and parameter defaults are a separate decision. Debate: `roadmaps/selfhost/debate/named-arguments/debate.md`.

- **Reason.** Calls with many parameters or bare `true`/`false` arguments do not show what each argument means: 363 of 1477 functions in selfhost/src and std take 4 or more parameters, and about 30 callees take a trailing bool literal.
- **Reason.** The checker puts named arguments back in declaration order, so each function still compiles to one C function with a fixed parameter list (D12).
- **Reason.** `name: value` is the struct literal form. In TypeScript `f(a: 1)` is a syntax error, so the text has no second meaning (D2). `f(a = 1)` would read as an assignment to TypeScript readers.
- **Reason.** Kotlin, the model for this feature, evaluates arguments in written order. A reordered argument with side effects is evaluated into a temporary first.
- **Rejected: `name = value`** (Kotlin's spelling). It is an assignment in TypeScript.
- **Rejected: labels only, in declaration order.** It documents a call but does not allow reordering.
- **Rejected: editor hints, required labels on bool literals, or enum parameters instead.** None gives named arguments in any order. Replacing flag parameters with enums is still fine on its own.
- **Prior art.** Kotlin `foo(a = 1)`, C# `foo(a: 1)`, Swift argument labels, Python keyword arguments. TypeScript, Rust and Go have none.
- **Cost.** Parameter names become part of a function's interface for callers that use them: renaming a parameter breaks those calls.
- **Cost.** About 650k tokens over three nodes, after the fix for argument evaluation order.

## D88. No async blocks or generator blocks for now

Decision: Narra does not add `async { ... }` blocks or inline generator expressions (`function* (): Generator<T> { ... }`) until a program needs one. An inline async body is an async arrow, and an inline generator is a top-level `function*` that takes the values it needs as arguments (D74). Debate: `roadmaps/selfhost/debate/suspending-blocks/debate.md`, which records both designs for a rerun.

- **Reason.** No code in selfhost/src or std declares a generator or an async arrow.
- **Reason.** `async { ... }` would mean exactly `async () => { ... }`, a second spelling, and it cannot ship before async functions are built.
- **Reason.** A generator expression needs capture and lifting work in both compilers, estimated at 450k tokens or more.
- **Prior art.** Rust has async blocks and unstable `gen` blocks; Kotlin builds generators with `sequence { }`; TypeScript has neither block and uses anonymous `function*` expressions and async IIFEs.

## D89. The Go compiler is retired; a checked-in C seed bootstraps Narra

Decision: the repository has no Go compiler. `seed/narrac.c`, the C that the self-hosted compiler emits for itself, builds the compiler with `cc` alone (`selfhost/bootstrap.sh`), and `scripts/seed-update.sh` regenerates it. The tests run on that compiler through a test runner written in Narra (`selfhost/tests`, `scripts/test.sh`). Go stays only as a benchmark language in `bench/`. The compiler source may only use features that the current seed compiles, so a new feature lands first without itself, then the seed is regenerated.

- **Reason.** Each language feature would otherwise be built twice, in Go and in Narra.
- **Reason.** Stage 1 and stage 2 already emit the same C, so Go is not needed to start the chain.
- **Alternative rejected.** Keep Go as the bootstrap: needs a Go toolchain on every machine and a second implementation in step with the first.
- **Alternative rejected.** Download a release binary to bootstrap: needs a network and a trusted host for every build. GitHub Releases come later, for distribution only.
- **Cost.** The seed is a 6 MB generated file; a merge that changes `selfhost/` on two branches regenerates it instead of merging it.
- **Cost.** C is the only backend, so the seed is the same on every platform (macOS arm64 and Linux x86_64 are checked).
- **Amended by D128.** The seed is no longer committed: it is a release asset pinned by hash.

## D90. `Cell<T>`: a source module over a box, shared by every copy of the handle

Decision: `std/cell` is a Narra source module (`std/src/cell.nra`) that exports `opaque struct Cell<T>` and four functions: `Cells.create(value)`, `Cells.get(cell)`, `Cells.set(cell, value)` and `Cells.update(cell, change)`, where `change` is `(value: T) => T uses E`. A `Cell` holds one `Box<T>`; copying a `Cell` (a `const` captured by an escaping closure, a struct field, an argument) copies the handle, so every copy reads and writes the same slot. `Cells.set` and `Cells.update` write the box in place through one primitive, `std/internal/cell` `store`, which skips the copy that a write to a shared `Box` makes, and drops the old value at the call (`Cells.set(cell, None)` frees a closure stored in the cell at once, as D80 needs). Escaping closures share changing state by capturing a `const` `Cell`; E0612 (an escaping closure that captures a `let`) now ends with the hint to keep the state in a `Cell` from `std/cell`. Chosen by the orchestrator's worker on 2026-11-09, under the gate the maintainer delegated for batch 2.

- **Import.** `import * as Cells from "std/cell"` for the functions and `import { Cell } from "std/cell"` for the type, the pattern of `std/json` and `Value` (D83). `Cell` is not a prelude type, so there is no `Cell.get` spelling; the plural alias follows D72. SPEC text that wrote `Cell.set` now writes `Cells.set`.
- **Names.** `create`, `get`, `set` and `update` match `Shared.create` and `Shared.update`; `Shared.read(shared, f)` is `Cells.get(cell)` without the lock and without a callback. `update` takes a function that returns the new value, not a `mutable` parameter, because D81 and E0028 do not allow a scalar as `mutable`. `set`, `get` and `update` have no `alloc` or `io` effect; a `Cell` write is not tracked by the effect system, as D46 only makes the allocation visible, at `create`.
- **Equality: `==` and `!=` on a `Cell` are a compile error (E0965), and a `Cell` is not `Hashable`, so it cannot be a `Map` key.** Comparing the contents would be the wrong meaning for an identity type. Identity equality can come later if a program needs it; it would need `implement Equatable` and `implement Hashable` together plus a pointer-identity primitive. Built as a check in `nominalImplements` (`traits.nra`): the struct `Cell` of `std/cell` never gets the automatic Equatable or Hashable. The hint names `Cells.get`. Decided by the coordinator after the worker's first version.
- **Threads.** A `Cell` uses plain reference counts, so it must not reach another thread. Threads are parked, so no thread function or channel exists to reject it today, and the checker says nothing. The node that builds threads must reject a `Cell` (or a type that holds one) captured by a thread function or sent through a channel, and point at `Shared`. SPEC section 8 records the rule.
- **Cycles.** None handled, as D80 decided. A closure stored in a `Cell` that captures the same `Cell` leaks, and the leak check reports it (`testdata/leaks/cell_cycle.nra`, new `leaks` suite of the test runner, which expects exit code 102 and a `leak check:` report); `Cells.set(cell, None)` before the last outside handle drops frees it (`testdata/cell_cycle_broken.nra`).
- **Checker change.** A bare `None` argument of a generic call takes its type from the earlier arguments (`Cells.set(slot, None)` with `slot: Cell<Option<string>>`). Before, it reported "cannot tell the type of None". It applies to every generic function, not only the cell ones.
- **Rejected: a builtin type `TCell` like `Shared`.** It needs a case in about 30 places of the checker, emitter and dump code, and it is one more type kind to carry for a box with a different write rule. The source module needs one primitive and no new type.
- **Rejected: `Cell` as `Box<T>` itself or a type alias.** `Box` has value semantics: a write to a shared box copies it first (section 6), and `==` compares contents. A `Cell` must share.
- **Rejected: the `Cell.set` spelling with a prelude `Cell` type.** It would put `Cell` in every module's scope (D67 keeps the prelude small) and make `Cell` a namespace type like `Box`, which needs entries in the namespace table and the missing-import fixes.
- **Rejected: `get` that borrows.** `Cells.get` returns a copy that holds one more reference, so an array in a `Cell` is copied by the next in-place change to the array made through `update`. That is O(n) per update for a large array; a program that updates a large array often should keep it in a struct passed as `mutable`.
- **Cost.** One heap allocation per `Cell`, plus one reference count per copy of the handle. `Cells.update` on a counted value (string, array, struct) holds the old value while `change` runs.
- **Cost.** E0966, reserved for this node, is not used: the other misuses (a wrong value type, reaching the field of the opaque struct) are reported by existing codes.

## D91. A call through a value binds the effect variables of the function the value names

Decision: when a function with effect variables is used as a value (`const apply = twice`, or a local constant), a call through the value binds each variable to the effects of the arguments passed to the parameters whose type names it, as a direct call does (D14, D78). `apply(loud, 1)` has the effects of `loud`, and `apply(quiet, 1)` is pure. A variable of the function being checked stays a name, because the caller of that function binds it.

- **Reason.** The effect pass dropped the variable: a local constant tracked the function's effects without its variables, and a top-level constant took the type effects, so `apply(loud, 1)` counted as pure.
- **Reason.** The type of the value (D86) already holds the parameter types and the function that binds the variables, so the call can bind them with the rule direct calls use. No new syntax and no new error.
- **Rejected: an error for a function with effect variables used as a value** (hint: wrap it in a closure). It is simpler, but it rejects `const apply = twice` and `values.map(twice)` style code that is correct, and a closure cannot write the effect variable it needs.
- **Cost.** A variable that no parameter of the value's type names is not bound at the call. Passing such a value on as an argument is unchanged.
- **Generator results.** A function type cannot list the `alloc` that creating a generator charges apart from the generator's own `uses`, so storing a generator function in a slot whose result is a generator type does not charge it. A call through any function value whose result type is a generator charges `alloc` at the call instead, so a pure function cannot create a generator frame through a value. A value that returns a generator it did not create pays an `alloc` it may not use; the type cannot tell the two apart.

## D92. No panics from arithmetic, missing returns or std functions

Decision (maintainer, 2026-11-09): a Narra program panics only through `panic`, a failed `assert`, an array index out of range, running out of memory and stack overflow. Everything else that panics today becomes a defined result or a compile error.

- **Integer overflow wraps in every build.** `+`, `-`, `*` and unary `-` wrap like `+%`, `-%` and `*%`, so those three operators and their compound forms do not exist. `MIN / -1` gives `MIN` and `MIN % -1` gives `0`. Built (`Int.addChecked`, `subChecked`, `mulChecked` and the same in `std/i8` to `std/u64`).
- **Division and remainder need a divisor proven non-zero.** Integer `/` and `%` compile only when the divisor is a non-zero constant or a name narrowed by a check (`if (count != 0) { total / count }`). Any other divisor is a compile error with a hint to add the check. Float division is unchanged (IEEE: infinity and NaN).
- **Shift counts must be proven in range.** A constant count must be at least 0 and below the bit width. A variable count must be narrowed first (`if (n >= 0 && n < 64) { x << n }`; an unsigned count needs only the upper bound). Any other count is a compile error.
- **A function with a result must return on every path.** A path ends at `return`, a call to `panic`, an `if`/`else` whose branches all end, an exhaustive `match` whose arms all end, or `while (true)` / `for (;;)` with no `break` out of it. The end of any other path is a compile error. The runtime check stays only as an internal compiler error.
- **Std functions return `Result` or `Option` instead of panicking** on bad input: `Str.slice`, `Str.split`, `Str.repeat`, `Bytes.at`, `Bytes.slice`, `Float.truncate`, `Arrays.filled`, `Ranges.stepped`, `Math.clamp`, `Math.powInt` and `Random.nextInt`. Compound assignment on a Map index target (`counts[key] += 1`) is removed; `Maps.update` names the missing-key case.
- **Array indexing still panics.** `items[i]` is bounds checked; `Arrays.get(items, i)` returns an `Option`. Proving indexes in range was weighed and rejected for now.
- **Reason.** The maintainer wants a language without hidden panics. Each rule keeps the operator syntax and adds no runtime cost: wrapping is what the hardware does, and the proofs reuse narrowing.
- **Rejected: integer `/` returning a float, or division as a function.** Too verbose (maintainer).
- **Rejected: `x / 0 = 0` (Gleam, Pony) and masking shift counts (JavaScript, Rust release).** Both give a quiet wrong answer to what is almost always a bug.
- **Rejected: a NaN for integers.** It needs a reserved value, a check in every operation, and breaks `==` on `int`.
- **Cost.** Wrapping hides overflow bugs that debug builds reported; checked functions (`Int.addChecked` and the like) return `Option` where it matters. Variable divisors and shift counts need an explicit check.

Built: wrapping arithmetic and checked functions; the missing-return rule (E0969 for functions, E0970 for arrow functions), with the emitted runtime check now an internal compiler error. Division and shift proofs are built (E0979 for a divisor, E0980 for a shift count); the std functions return `Option` (table in SPEC.md section 5) and `Maps.update(mutable map, key, initial, change)` replaces compound assignment on a Map index, which is a compile error. Std panics that remain: `Str.sliceFrom`, `Str.charAt` and `Str.nextChar` on a bad position, and array indexing.

Amendment (proven-operands, 2026-11-11):
- **What counts as a check.** The narrowing of `let` and `is` (let-narrowing) carries over: a comparison of a local integer name with a constant (`!= 0`, `> 0`, `< 0`, `>= 0`, `< 64` and the other orders, either side), joined by `&&`, `||` and `!`. A check narrows the `then` branch, the `else` branch with the opposite, the body of a `while`, the right operand of `&&` and `||`, and the rest of the block after an `if` whose `then` branch ends. Constants are literals, negated literals and top-level `const` values built from them with `+`, `-`, `*` and `<<`, and a `const` local set from one.
- **How a narrowing ends.** Like the variant narrowing: an assignment to the name, a call that passes it as `mutable`, and the start of a loop that does either. A name an arrow function captures by reference is not narrowed there.
- **Field paths are not narrowed.** `size.count` cannot be proven, because any call could change the field. The message says to copy the field into a local and check the local.
- **Cost.** Three sites in the compiler (`hash`, `alignUp`, the test runner's shard split) and one in std (`Random.nextInt`) needed an added check; the runtime has no division or shift panic.

## D93. `Async<T>` is an eager handle on one implicit event loop per thread

Decision (maintainer, 2026-11-09), amending D17 and reopening D88 for async blocks:

- **`Async<T>` is a handle to a result on its way,** like a TypeScript `Promise`. Creating one starts the work. It is an identity type (D80): copies share the same computation, and the finished value is kept until the last handle is dropped. `Task<T>` is folded into it.
- **An async function returns `Async<T>`.** `async function fetchUser(id: int): User` has the type `(id: int) => Async<User>`, and `fetchUser(1)` starts it and returns the handle. `await handle` gives the `User`; awaiting the same handle again gives the same value.
- **`async { ... }` is an expression of type `Async<T>`.** It starts at once, like a call. Generator blocks stay parked (D88).
- **An unused `Async<T>` is a compile error,** like an unchecked `Result`. `Async.detach(handle)` lets it run with nobody waiting.
- **`Async.then(handle, callback)`** runs `callback` with the value when it is ready and returns nothing. The callback is an ordinary escaping function (no `await` inside); the runtime drops it after it runs or when the handle is cancelled, so it forms no lasting cycle. Its effects are charged at the call.
- **`Async.peek(handle): Option<T>`** gives the value once finished, `None` before that or after a cancel. It never blocks.
- **`Async.cancel(handle)`** is cooperative: the I/O the task waits on next returns `Err(Cancelled)`, and the body returns a `T` as for any error. `await` always gives a `T`; a cancelled handle's `then` callbacks do not run.
- **`Async.all(handles)`** waits for all and gives the values in order; **`Async.race(handles)`** gives the first to finish. `Arrays.map(items, async (x) => ...)` gives `Array<Async<T>>`, so `Async.map` and `Async.forEach` are not needed, and async callbacks are no longer an error.
- **One implicit event loop per thread.** The entry function runs as the loop's first task and may be `async`; the program exits when it has returned and no work is left. `Async.run` and the explicit `Loop` are removed.
- **No blocking wait** (`block_on`). Inside a running loop it would hang or run other tasks in the middle of a function, and refusing at runtime would be a panic (D92).
- **No `Thenable` trait.** `await` works only on `Async<T>`, so it never runs user code (D12, no hidden implementations). A type that can be awaited offers a named function that returns an `Async<T>`.
- **Effects.** Creating an `Async<T>` charges the effects of its body, since the body starts there.
- **Reason.** An async expression in a non-async function has to produce a value at once, so the result needs a type of its own. An eager handle matches TypeScript; D17's worry about lost errors does not apply because failures are `Result` values and an unused handle is a compile error.
- **Rejected: lazy `Async<T>` (Rust futures).** It needs a separate `Task<T>` for running work and an executor to find at runtime.
- **Rejected: an explicit loop or a thread-local runtime (tokio).** Starting work where no loop runs could only fail at runtime.
- **Open.** The exit code when tasks are still running after a failed entry function, and how loops on several threads share work (threads are parked).

Not built yet. SPEC.md section 8 still describes D17 and is rewritten by the async nodes.

## D94. Shared writes are compile errors, and copies are written as `copy(x)`

Decision (maintainer, 2026-11-09, from the debate `roadmaps/selfhost/debate/value-semantics/debate.md`): Narra keeps value semantics and TypeScript-style in-place writes, and makes every copy visible in the source.

- **Shared write.** A write to an array, map, struct (including all-scalar ones), `FixedArray`, `Box`, `StringBuilder`, generator or coroutine is a compile error while another live name shares the place's root or a containing path. Sharing is tracked in both directions and through chains. Passing `mutable R` writes `R` and everything below it. A non-escaping closure that writes a captured `const` writes it where the closure is passed. Parameters, pattern and `for (const ...)` bindings, captures and values read from identity types always share their source. Assigning a whole place ends its sharing. Liveness is checked inside one function body; each error names the later use.
- **`copy(x)`** is the one way to duplicate a value, at any depth. It is a retain at the call; copy-on-write copies only the written paths. `Arrays.copy`, `Maps.copy` and spread are not copy tools.
- **`from`.** A function whose result shares a parameter writes `from <parameter>` after its result type, and the marker is part of its function type: `(grid: Grid) => Array<int> from grid`. A body that returns a shared parameter without it is an error. A function with fresh results fits a type with `from`, not the other way round. Nothing is inferred across functions (D46).
- **Debug copy check.** Debug builds report, at exit, every copy-on-write that no `copy(...)` explains. It replaces `--report-copies`, `NARRA_TRACE_COPIES` and `@unique`, which were never built; `@unique` is removed. Release builds are unchanged.
- **Unchanged:** `mutable` parameters, `for (mutable ...)`, `Cell` as the shared reference. `Cells.modify` is not added.
- **Amends** D1 ("immutable values" now reads "mutable value semantics: a value changes through one name, and no other name sees the change"), D27 (a shared `mutable` argument is an error, not a copy) and D81 rule 5. **Restores** D2 for `const b = a; a[0] = 9`.
- **Reason.** Copy-on-write hid where copies happen and let TypeScript-valid code mean something else. The rule keeps the syntax and adds no runtime cost.
- **Rejected:** immutable arrays and structs with `ref` and a mutable array type (rebinding a shared value still copies silently, so it needs the same analysis on a larger rewrite); inference of shared results across functions; shallow copy tools; `Cells.modify`.
- **Cost.** About 120 to 220 edits in the compiler and 30 to 50 `from` marks; errors depend on liveness, so a later use can turn an accepted write into an error. About 1.45M tokens over six nodes.

`copy(x)` and the debug copy check: built. `copy` is a prelude function (E0975 for a wrong argument count, `copy(mutable x)` and an argument of a type that is never changed in place, with a fix that removes the call). A local may be named `copy` and hides it, as for `panic`. The check runs in debug builds with `NARRA_CHECK_COPIES` set and exits with code 103; release builds (`-DNARRA_RELEASE`) compile none of it. `@unique`, `--report-copies` and `NARRA_TRACE_COPIES` are gone from SPEC.md. The shared-write rule is built (amendments below), so every part of this decision is built. SPEC.md section 6 describes the final rule (Copies on shared values, Shared writes, Shared results).

Amendment (node from-marker, 2026-11-10). The `from` marker is built (SPEC.md section 6, Shared results), with two answers the debate left open, settled by the maintainer:

- **Closures.** `from` names only a parameter, never a capture. An arrow function whose result shares a captured value is an error (E0976) whose fix wraps the value in `copy(...)`. An arrow function whose result shares one of its own parameters writes `from <parameter>` after its result type, like any function.
- **Generic results.** `from items` covers the whole parameter and everything reached through it, at any depth, whatever the type arguments are. A result of type `T` taken out of `items: Array<T>` shares `items`. When `T` is a scalar type the marker is still allowed and changes nothing.
- **How it is checked.** One walk per function body follows each returned value through fields, elements, patterns, loops, locals, `mutable` arguments and calls whose callee has `from`. A value whose type holds no tracked value shares nothing. E0976 reports a returned value that shares a parameter the marker does not name, and a `from` that names no parameter; E0977 reports a function with `from` stored in a slot without the same `from`, unless its result holds no tracked value. A std builtin's result counts as fresh, except that a `for ... of` over a std iterator shares what it walks.
- **Order.** `from` comes after the result type and before `uses`: `(grid: Grid) => Array<int> from grid uses alloc`.
- **Rollout.** The compiler's 185 sharing returns cannot carry `from` until the seed reads it, so `shared-results = "unchecked"` in `[package]` of `narra.toml` turned the check off for `selfhost/` while the compiler was marked. The switch was removed on 2026-11-11, once every compiler module carried its marks (node shared-write-sweep-rest); every package is checked.

Amendment (node shared-write-check, 2026-11-11). The shared-write rule is built as warning E0978, which `narrac check` and `apply-fix` report when a package has no errors; build, run and test do not run it. The fix wraps the value that started the sharing in `copy(...)`. Settled for the node:

- **Std builtins** need no `shared` column. Arrays and maps have no reading builtins (`items[i]` and `table[key]` are places), and `for ... of` over a std iterator shares the elements it walks. A std function's `mutable` argument (`Arrays.push`, `Str.append`) changes only the container, so names that share its elements are not hit; the pushed value becomes an element of the container.
- **Liveness.** One forward walk per body keeps the pairs of places that share a value. Assigning a local or a place whole ends its pairs, so a reassigned local starts fresh. A write that hits a pair warns at the next use of the other side; branches are merged, and a loop body is walked again until its state stops growing. Parameters, captured values inside an arrow function, constants and cells are always live.
- **Its own walk.** The analysis does not reuse the flow-insensitive walk of `check/sharing/results.nra`; it calls `findSharedArgument` for `from` results and `isCopyCall` for `copy(...)`.
- **Loops.** A `for ... of` loop's iterator holds the place it walks while the body runs, so a write that copies that place warns too. Assigning one element keeps the sharing of the other elements, because indexes are not compared. Known limit: reassigning the same index still warns (`let row = grid[0]; grid[0] = [9]; row[0] = 5` while `grid[0]` is used later); shared-write-error decides whether it stays.
- **Counts at the start of shared-write-sweep:** 198 in `selfhost/src` (34 of them writes inside a loop over the written place), 0 in `std/src`, 3 in `selfhost/tests/src`, 36 in `testdata` (the copy samples that keep a hidden copy on purpose).

Amendment (node shared-write-sweep, 2026-11-11, decided by the orchestrator). `copy(x)` also takes an enum whose payload can hold a tracked value, at any depth: `Option<Array<int>>`, `Result<Team, string>`, a recursive enum with a struct payload. An enum value is never changed in place, but a part taken out of its payload can be, so a function whose result is such an enum may need to copy a second shared parameter, and only `copy` can do that. The copy retains the payload; a write to a part taken out of the copy copies only that part. The debug copy check gives a credit to each counted value inside a heap enum payload that the copy reaches, so those copies on write are explained. An enum whose payloads hold only scalars and strings is still E0975. The E0976 and E0978 fixes offer `copy(...)` for exactly the types `copy` takes.

- **Rejected:** treating enum results as unshared in E0976 and E0978. It is unsound: `match (lookup(table)) { Some(row) => row[0] = 1 }` would copy a shared array without showing it.

Amendment (node shared-write-error, 2026-11-11). E0978 is an error. Every command that checks a package runs it (`build`, `run`, `test`, `emit`, `check`, `apply-fix` and the language server), also when the package has other errors; a write that another error already points at is not reported twice. Warnings are gone from the compiler: nothing else used them. Settled for the node:

- **Indexes.** Two different integer literal indexes are different places: `const first = rows[0]; rows[1][0] = 4` is clean (the reviewer's probe; no copy happens either). Every other index is conflated with every element: an identifier or any other expression (`rows[i]` and `rows[j]`, `rows[i]` and `rows[0]`) and a map key. The same literal index stays one place, and assigning it does not end its sharing, so `let row = grid[0]; grid[0] = [9]; row[0] = 5` still reports while `grid[0]` is used later. Ending it would need a whole-place rule for one element; for identifiers, proof the index did not change. No site in the compiler, std or the samples needs it, and the fix is one edit.
- **Function values share their captures.** A function value made from an arrow function now pairs with the values it captured, so calling it counts as a use of them: `const read = () => items[0]; let other = items; other[0] = 5; read()` is an error. Before, the pair was dropped because a function type holds no tracked value, and the debug copy check found the hidden copy.
- **The debug copy check runs on every program sample** (`NARRA_CHECK_COPIES` is set for every program the test runner starts). A `for ... of` or `yield*` over a generator it does not own resumes its own copy, as section 8 says; that copy is explained like a `copy(...)`. The credits that a copy of a heap enum gives the arrays, maps and boxes in its payload end with the copy: the copy marks the payload box it retained, once per copy, and each release takes back the credits of the copies that can no longer hold the box.
- **Known gap:** a write after the other name's last use is accepted, but the other name still holds the value until its scope ends, so the write copies at run time. `const team = teams[0]; resetTeam(mutable team)` with `teams` unused afterwards copies `team`; the debug copy check reports it. The sample `mutable_for` now takes `copy(teams[0])`.

## D95. Designs for the parked syntax: async exit, contracts, fixed arrays, build conditions, inline, C interop, dynamic traits

Decision (maintainer, 2026-11-09). Each part replaces the matching SPEC.md text when its node is built.

- **Async exit (amends D93).** The program exits when the entry function finishes; for an async entry, when its `Async<int>` resolves. Tasks still running are cancelled. `await Async.idle()` waits until no other task on the loop is running or ready, including tasks started while it waits. `Async.detach` work lives as long as the program. Async generators (`async function*`, `AsyncGenerator<T>`, `for await`) are a separate node, needed for HTTP and streaming.
- **Contracts: proven at compile time.** `requires <condition>` names parameters (`requires count >= 0`); the caller proves it from constants and narrowing. `ensures <pattern>` is a pattern the output must match, with no named subject: `ensures >= 0`, `ensures Some(>= 0) | None`, `ensures Ok(> 0) | Err(_)`, `ensures #[>= 0, _]`, `ensures Rect { width: > 0 }`, `ensures "GET" | "POST"`. Comparison patterns (`>= 0`) need an ordered type; literal and constructor patterns work for any type with `==` and literals. On a generator `ensures` holds for each yielded value; on an async function, for the awaited value. Anything unproven is a compile error. The prover is the one proven-operands builds (D92); contracts extend it. Or-patterns become a prerequisite.
- **Fixed arrays.** `FixedArray<T, N>` with constant type parameters `const N: int`, inferred from argument or expected types or written as `f<3>(x)`; `N` is also a constant value in the body; no arithmetic on `N` in types. Indexing never panics: a constant index is checked at compile time, and a variable index must be proven (`if (i < 4)`, `for (let i = 0; i < N; i++)` with `i` unassigned in the body, `Ranges.upTo(N)`). `FixedArrays.get(values, i): Option<T>` covers the rest. No literal types: Narra has no union types (D73), and contracts and refinements cover restricting a type to listed literals.
- **Build conditions.** As SPEC.md section 12: `Build.os`, `Build.arch`, `Build.debug` are constants; an `if` testing only them keeps one branch. Every branch is type-checked and only the matching one is emitted (dead-code elimination is guaranteed). `@target` declarations are type-checked on every target and emitted only where kept code reaches them (see the build notes below). One target table is shared with cross-targets.
- **Inline.** `@inline` is a guarantee, not a hint: a recursive `@inline` function is an error; it works across packages; inlining never changes behavior.
- **C interop.** C functions are imported in a block that names their library, like an import: `extern { function crc32(crc: u64, data: Ptr<u8>, length: u32): u64 } from "z"`; `from "c"` needs no extra link. Every function in the block is `uses unsafe`. `@extern("deflateInit_")` gives a member its C name; on a Narra function with a body, `@extern("compare_ints")` makes it callable from C under that name. `@layout(C)` fixes a struct's C layout and `@layout(u8)` gives enum values (renamed from `@repr`). `unsafe { ... }` is the only place pointer operations and unsafe calls are allowed; pointers are functions (`Ptr.read`, `Ptr.write`, `Ptr.offset`, `Ptr.alloc`, `Ptr.free`), not operators. `@trusted` stops the `unsafe` effect at a hand-checked wrapper; `narra audit` lists them. `CString.from(text): Option<CString>` (None when the text holds a zero byte). Code inside `unsafe` may crash: the stated exception to D92. `[link] libraries` in narra.toml is replaced by `from`. Shipped in two steps: imports, `unsafe`, `@trusted`, `Ptr`, `CString` and audit first; `@layout` and C-callable functions with c-abi-export.
- **Dynamic traits.** `Dynamic<Trait>` and `Dynamic.of(value)`; calls name the trait (`Drawable.draw(item, mutable canvas)`). Only traits whose functions take `Self` first and never return `Self`. No `==` on a `Dynamic`, one trait only, no downcast in the first version (`Dynamic.as<T>(d): Option<T>` would be sound, since it compares the stored type, but encourages type switches).
- **Reason.** Each design keeps the syntax TypeScript-like, adds no hidden calls (D12) and no panics outside `unsafe` and array indexing (D92).

Built: `requires` (node contracts, 2026-11-11). Amendments from the build:

- **Conditions are integer comparisons.** A condition compares one integer parameter with an integer constant (the constants the D92 division proofs accept), joined by `&&`, because the prover keeps facts only for integer names. A float parameter, a field path, a call, `||` or two parameters compared is E0984. Floats and fields are a later extension.
- **Calls prove each condition from the argument**: a constant, or a name with a narrowed fact, including the caller's own `requires`. An unproven argument is E0985. In the body the conditions are facts about the parameters, so `requires d != 0` lets the body divide by `d`.
- **No function values.** A function with `requires` cannot be used as a value (E0986) and `typeof` of it is E0982 (maintainer, 2026-11-11): a function type carries no condition, so a call through the value could pass an unproven argument, while the body relies on it with no runtime check left. Carrying conditions in function types is a later design. `ensures` has no such problem: dropping a known fact about a result is safe.
- **No `requires` on functions of an `implement` block** (E0984): they are called through the trait.
- **The ends of the int range are not facts.** A name with no check proves no bound, even `value >= -9223372036854775807`. A u64 constant from 2^63 up (a literal such as `18446744073709551615`, also as a divisor) counts as above every bound.

`ensures` (node contracts-ensures, 2026-11-11). Amendments from the build:

- **Comparison patterns are integer-only and live in `ensures` only.** `< c`, `<= c`, `> c`, `>= c`, `!= c` with a constant bound that fits the place's type; a non-integer place, a bound that is not a constant or does not fit, a pattern that binds a name, or `ensures` on a function that returns nothing is E0987. `!=` was added by the maintainer (2026-11-11): a return is proven by a constant other than the bound or a fact that excludes it (for `!= 0` the non-zero flag or a range without 0), never from the unbounded ends; a caller learns non-zero from `!= 0` and nothing from another `!= c`. A comparison in `match` or `is` is a parse error.
- **A struct pattern is written `{ width: > 0 }`**, as in `match`; patterns carry no type name.
- **Returns are proven where they are written**, from the shape of the value: constructors, tuples and struct literals in place, literals written the same, and integer facts. A call is not proven from the callee's `ensures` (no pattern implication); a `yield*` in a generator with `ensures` is unproven. Unproven is E0988.
- **Callers learn facts about integer names only**, as the prover stores facts per local: `const n = f()`, `let n = f()` until assigned, pattern bindings of `f()` in `if`, `match` and destructuring, the same for a `const r = f()` whose type cannot change in place (not a struct, array, map, box or generator, which a `mutable` argument could change), and `for (const n of g())` for a generator. An or-pattern in the caller's pattern learns nothing.
- **Generic functions and `implement` members** may have `ensures`; the declaration's body is proven, and an `implement` member gives callers no facts (a call through the trait carries none). An async function has no `ensures` yet, since Narra has no async functions.

Build conditions are built (batch-7, node build-conditions), except `@target` and `--all-targets` (node build-targets). The host is the target: `Build.os` and `Build.arch` come from `/usr/bin/uname -s -m`, read once per compiler process and only for a package that imports `std/build`, through one target table (`selfhost/src/buildtarget.nra`); `NARRA_HOST_TARGET=<os>-<arch>` overrides it (fix of the fresh review: a `uname` searched on `PATH` could hang or vary), and `Build.debug` is false under `-release`. The effects of every branch count toward the function's effects, the dropped branches included, so a function has the same signature on every target (orchestrator, 2026-11-11). Besides `==`, `!=`, `!`, `&&` and `||`, an `is` test of a variant without fields folds too, since it tests only the constants. A host with no row in the table is E0989 at the import of `std/build`. Batch-9 (nodes host-target-builtin and seed-switch) replaced the `uname` call: the host now comes from `Build.hostTarget()`, which reads the C compiler's predefined macros, so checking does no I/O.

`@target` and `--all-targets` are built too (batch-7, node build-targets), for Narra functions; batch-8 (node c-audit-target) added the `extern` block form. A use of a `@target` function is checked per target: it is E0991 when the target compiles the use but has no such function. A target does not compile a branch its build conditions drop, nor the body of a `@target` function it does not have, so over all targets this is "a use outside a branch that guarantees that target". `narra check --all-targets` runs the check for each row of the target table as a debug and as a release build (a `Build.debug` condition can keep a use in one only), so a use that fails only off the host is found without that machine; each use is reported once, with the targets it fails on. Malformed attributes are E0990. A `@target` function is type-checked on every target; tree shaking leaves it out of the C of a target where no kept code reaches it.

Status of D95 after batch-7: built are `requires`, `ensures`, build conditions, and `@target` with `--all-targets`. Not built yet: async exit and `Async.idle`, fixed arrays, `@inline`, C interop (including `@target` on `extern` functions) and dynamic traits.

`@inline` (batch-11, node inline, 2026-11-12). Amendments from the build:

- **E1030 and E1031.** A call chain through `@inline` functions back to the first is E1030, reported once at the first call of the chain with the chain in the message; a call to a function without `@inline` ends it. A generator or an extern block member with `@inline` is E1031. An `async` function waits for async functions (batch-12).
- **Only called parameters are copied.** An arrow argument is copied into the body when every read of its parameter is a call outside any arrow function of the body. Any other use (passed on, captured, stored) builds the closure at the call, on the caller's stack as before.
- **A value use keeps a C function.** An `@inline` function may be used as a value; that use gets one ordinary C function and every call is still copied (maintainer recommendation in the brief: an error would break every program that passes a std helper as a value once std uses `@inline`).
- **No `static inline`.** The SPEC sentence that `@inline` functions are emitted as `static inline` C functions is replaced: C's `inline` is a hint and keeps the closure call.

Constant type parameters (batch-8, node const-generics, 2026-11-11), the first part of fixed arrays. Amendments from the build:

- **The kind is `int` only.** `const N: u8` and the other sized kinds are E0992 for now; they can come later without a syntax change.
- **Functions and structs only.** Enums and type aliases take no constant parameter (E0992).
- **An argument is an integer literal (`-3` included) or a constant parameter in scope.** A local, a top-level constant or a type in a constant slot, and a literal or constant parameter in a type slot, are E0993. Arithmetic in a type argument (`Vector<N + 1>`) is E0992 in the parser. In a call, `f<3>(x)` reads as type arguments because an integer between the brackets counts like a type name.
- **The generic declaration defers proofs on `N`.** It is checked once with `N` open, so a divisor or shift count that is `N` is proven in each instance, where `N` is a constant; `f<0>` dividing by `N` is E0979 at the division.

Unsafe code (batch-8, node unsafe-ptr, 2026-11-11), C interop step 1 part 1. Amendments from the build:

- **`unsafe { }` is a statement.** `unsafe` is a keyword only before `{`, so it stays an effect name. The block is not an expression.
- **What needs a block is a call with the `unsafe` effect**: the std/ptr functions that read, write, move or free (`alloc`, `free`, `read`, `write`, `offset`) and any function with the effect, so the effect pass checks both with one rule (E0996). `Ptr.null` and `Ptr.isNull` touch no memory and are safe.
- **What a `Ptr<T>` may point at**: numbers, `bool`, `char`, `Ptr`, `FixedArray`s of such values and structs whose fields are all such values (FixedArray fields included; maintainer, 2026-11-11, after unsafe-ptr and fixed-arrays landed together). A `FixedArray` of anything else is E0998, and the message names the element. Anything that holds a reference count, an enum, an opaque struct and a type parameter are E0998, because the pointer would bypass reference counting. Generic code over pointers waits for a bound that says "no counted fields".
- **A `Ptr` is plain data**: it can be stored in structs and arrays and passed across any function, `@trusted` or not. It is not `Equatable`, `Hashable` or printable; `Ptr.isNull` tests for null.
- **`@trusted` without an `unsafe` block is an error, not a warning** (E0997), and so is `@trusted` with `uses unsafe`: Narra has no warnings outside lint, and a trusted function that trusts nothing hides a mistake.
- **`Ptr.alloc` and `Ptr.null` take `T` from the expected type**, like `Arrays.withCapacity`.
- **Generators and traits cannot hide `unsafe`** (fresh review). A `for` loop or `yield*` over a generator whose body has `unsafe` is E0996 outside a block. An implementation may use `unsafe` only when its trait function declares it (E0800), since a call through a bound sees only the trait's effects; `@trusted` is allowed on implement block members to wrap unsafe code. The same subset rule for `alloc` and `io` is not enforced: implementations of pure trait functions allocate in existing samples and the guide.

Fixed arrays (batch-8, node fixed-arrays, 2026-11-11). Amendments from the build:

- **An index is proven at both ends.** `if (i < 4)` alone proves nothing, because `i` may be negative; the check is `i >= 0 && i < 4`. A C-style for loop proves its counter: `for (let i = 0; i < N; i++)` gives `i >= 0` when nothing in the loop assigns `i` and the condition bounds `i` with `<` (or with a constant bound the step cannot pass), so the step never wraps to a negative value. `Ranges.upTo(n)` and `Ranges.between(a, b)` give their bounds from what is known about `n`, `a` and `b`. Only a plain `int` name carries a proof; `values[i + 1]` is E0994.
- **The length is never negative** (E0995), and an empty `FixedArray<T, 0>` has no valid index. One value takes at most 1 MiB (E0995): a larger local can overflow a default thread stack, and C rejects arrays past a size of its own (fresh review, 2026-11-11).
- **Literals give every element**, and only an expected `FixedArray` type makes one; a literal argument does not tell a generic call its length (write `sum<2>(...)`), and a generic body with an open `N` cannot build one.
- **`FixedArrays.get` and `FixedArrays.length`** live in `std/fixedarray`, written in Narra; `get` proves its own index per instance.

C interop blocks (batch-8, node c-interop, 2026-11-11), C interop step 1 part 2. Amendments from the build:

- **Members are signatures only.** No type parameters, no `uses` (the effect is always `unsafe`), no body, one per line; `@extern("name")` is the only attribute a member takes. A member may be `export`. An empty block is an error.
- **Types are numbers, `bool` and `Ptr<T>`** (E1002), and a member may return nothing. `mutable` parameters are rejected.
- **C prototypes use assembler labels.** The C code calls a member by its generated name and declares it `extern T name(...) __asm__("symbol")`, so a header declaring the same function with other C types (`size_t strlen(const char*)` against `strlen(text: Ptr<u8>): u64`) never conflicts. `__asm__` labels are a GNU extension that clang and gcc both accept under `-std=c11`.
- **Reserved C names** (E1001): `main`, `narra_` and `lstr_` names, string literal names, names with a module hash, and the program's generated function and type names with their helper suffixes.
- **Only reached blocks link.** A library is passed to `cc` only when reached code calls a member of its block, so a block used only in a branch a build condition drops needs no library on that target. `"c"` passes nothing and `-lm` is always passed.
- **`CString` lives in `std/cstring`**, imported as `CStrings` beside the type, since a module alias cannot share a type's name: `CStrings.from`, `CStrings.pointer`, `CStrings.toString` and `CStrings.read` (copies a C string back, `Err` on invalid UTF-8).
- **`[link]` keeps only `search`**, passed as `-L` relative to the package; any other key is E1000.

Audit and `@target` on extern blocks (batch-8, node c-audit-target, 2026-11-11). Amendments from the build:

- **`narra audit [path]` reads source only** and prints one line per `unsafe` block and `@trusted` function, sorted by file, line and column: `src/x.nra:12:3: unsafe block in function name`, `src/x.nra:4:1: @trusted function name`. A block in a test reads `in test name`, and a trait or implement member is named with its trait or implementation (`@trusted function measure in implement Measure for Cells`). It exits 0, or 1 when the package does not load. Nested `Shared.update` calls are not listed.
- **`@target` before an `extern { } from` block applies to each member**, as if each were a `@target` function: a member the target lacks is not reached, and its library is not linked there. `@target` on a member inside the block is E1000, and so is any other attribute before the block.

Dynamic traits (batch-11, node dynamic-traits, 2026-11-12). Amendments from the build:

- **The trait rule.** Every function of the trait takes `Self` as its first parameter, once and not nested, and mentions `Self` nowhere else, the result included (E1023 at the written `Dynamic<Trait>`, naming the function). `Hashable` qualifies: `Hashable.hash(item)` calls the stored type's hash, and a `Dynamic` is still never a map key, since it implements no trait (orchestrator, 2026-11-12). A trait may still have `mutable value: Self` functions; a call of one through a `Dynamic` is E1025 (D81 rule 8).
- **A `Dynamic` implements no trait.** It does not meet a bound such as `<T: Drawable>` (E0525 as before), because a bounded body may pass a local of type `T` as `mutable Self`. `Dynamic<Show>` does not implement `Show` either, so `Show.show(items)` on an `Array<Dynamic<Show>>` is rejected; loop and call `Show.show(item)`. No `==` and no map keys follow from the same rule.
- **`Dynamic` is a prelude name with one function.** `Dynamic.of(value)` takes the trait from the expected type (E1024 without one, with more than one argument, or for another function name); a user type named `Dynamic` hides it. `Dynamic.as<T>` stays out.
- **One allocation, the table in the cell.** A `Dynamic` is a pointer to a counted cell `{ rc, table, value }`; a copy is one retain and the value is never copied, so `copy(item)` copies nothing (E0975). The table of a (trait, type) pair is a static const struct: a drop function first, then one thunk per trait function that calls the user block, the instance of a generic block (generic-implement), or the compiler's `Show` function of the type.
- **Calls keep `Ref.Unresolved`**, as a call through a bound does, with the `Dynamic` in `traitSelf`; so the effect and shared-result passes treat it as a bound call, and its effects are the trait function's declared ones. `Dynamic.of` is `alloc`.

## D96. `typeof` in type positions

Decision (maintainer, 2026-11-09): `typeof name` in a type annotation stands for the declared or inferred type of a value in scope: a `const`, `let`, parameter, top-level constant or function. For a function it is the full function type, with effects (D86) and `from` (D94).

```ts
const table = Maps.create<string, Array<Entry>>()
function fill(target: typeof table): void { ... }

export function handle(request: Request): Response uses io { ... }
export type Handler = typeof handle      // (request: Request) => Response uses io
```

- Names only in the first version, not field paths or expressions. A `typeof` that refers to its own declaration is an error.
- **Rejected: runtime `typeof x === "string"`.** Every type is known at compile time; enums and `match` cover values of several shapes.

Built (type-of). Amendments from the build:

- A parameter can be named by the parameters after it in the same signature.
- A generic function, a function with effect variables and a function with a `mutable` parameter have no function type to write, so `typeof` of one is E0982, like a type or a module.
- A constant without a written type has its type from its value, which is known only once the constant is checked. `typeof` of it works in bodies and across modules, but not in a declaration of the same module (a signature, field or alias), where it is E1003 and asks for the written type. Lifting this needs the declaration passes to check constants on demand.
- E0981 and E0982 are the codes; a field path or an expression after `typeof` is the parser's ordinary unexpected-token error.

## D97. A package lists the module paths it exposes

Decision (maintainer, 2026-11-09): `narra.toml` may have an `[exports]` table that maps import paths to module files. Only listed paths can be imported from other packages; every other module is internal to its package.

```toml
[exports]
"json" = "src/index.nra"                  # import * as Json from "json"
"json/parse" = "src/parse.nra"
"json/stream" = "src/streaming/reader.nra"
```

- Without `[exports]`, every module is exposed by its path, as today.
- Inside the package, modules import each other by their real paths.
- A key must be the package name or start with it; the bare package name maps to one module.
- Importing an unlisted path is a compile error that lists the exposed paths. `narra move` updates the table.
- `std` uses the same table, so `std/internal/*` becomes an ordinary unexported path and E0426 folds into the general rule.
- **Reason.** A package chooses its public surface, and its file layout can change without breaking importers.

Built (package-exports): the `[exports]` table, the import check (E0470 to E0473) and the std rule (E0474, which replaced E0426). `narra move` does not exist, so updating the table on a move is not built.

## D98. Or-patterns in `match` arms

Decision (maintainer, 2026-11-09): a `match` arm may list alternatives with `|`, after ReasonML: `Token.Plus | Token.Minus => ...`. Alternatives nest inside a pattern: `Some(1 | 2)`.

- Every alternative binds the same names with the same types: `Shape.Circle(r) | Shape.Sphere(r) => ...`.
- A guard covers the whole or-pattern. When the guard fails for one matching alternative, the next alternative that matches is tried with its own bindings; the arm is taken if any alternative matches with the guard true (Rust semantics).
- A binding of the whole value keeps its full type; there is no narrowing to the listed constructors, so no union types appear (D73).
- Exhaustiveness and unreachable-arm checks count each alternative. Unreachable alternatives are reported for constructors and bools, not for integer or string literals.
- **Only in `match`.** An `is` test and a `const`, `let` or `for ... of` destructuring stay one pattern (E0974): allowing alternatives there only without bindings would make `is` and `match` patterns differ (maintainer).
- `narrac fmt` keeps short lists on one line and puts one alternative per line, each starting with `|`, when the arm does not fit.
- Contract patterns (D95) use the same alternatives.

Built. Contract patterns (D95 `ensures`) use the same alternatives (node contracts-ensures). E0967 and E0968 are alternatives that bind different names or types, E0974 reports an unreachable alternative and alternatives in `is`.

## D99. Enums that do not reach themselves store their payload inline

Decision (maintainer accepted, 2026-11-10): an enum with a fielded variant is a tagged union held by value, `struct E { int32_t tag; union { ... } u; }`, unless it reaches itself or its payload is over 32 bytes. Those two keep the counted heap payload of D55. This replaces D55's "Rejected: inline payload" line for enums that do not reach themselves.

- **Reaching itself.** A variant field reaches the enum through structs, enums and distinct types held by value. `Array`, `Map`, `Box`, generators and function values are pointers and stop the walk. Two enums that reach each other both stay on the heap. An enum that holds a heap enum (an AST) without reaching itself is inline.
- **Size limit.** The payload is the largest variant, each field rounded up to 8 bytes. Over 32 bytes (four words) the payload stays on the heap.
- **Copies.** An inline value is copied like a struct: retain and release switch on the tag and count the fields of that variant. An inline enum with no counted fields has no reference count functions. A variant without fields (`None`) never takes a retain.
- **Monomorphized.** `Option<T>` and `Result<T, E>` get the layout of each instance. A future layout table (layout-tables) must carry the size of each instance.
- **Language.** Unchanged. Payloads stay immutable, and constructors with fields still count as `alloc` for effects (D58), so a program's effects do not depend on a layout choice.
- **Reason.** Instructions retired, base and branch compilers built from `feat/batch-4` 8de99b4, macOS arm64. `narrac emit selfhost`: 3.28 G to 3.08 G (6.0% fewer), user time 0.26 s to 0.24 s, peak memory 130 MB to 125 MB. A loop of 20 M `Option<int>` and `Result<int, string>` returns and matches: 1.77 G to 0.44 G, 0.09 s to 0.02 s. Part of the compiler gain comes from caching which structs and enums hold counted values (`Checker.countedStructs`, `countedEnums`); on e64faa2 the same compiler with every enum on the heap took 3.53 G against 3.67 G for the base and 3.45 G inline.
- **Cost.** `bench/interp` takes 1.4% more instructions and about 20% more user time (0.15 s to 0.18 s). With the payload in the value, clang turns the `Add` and `Sub` arms of its hot `match` into conditional selects, which lengthens the dependency chain on the accumulator. The other bench programs compile to the same C.
- **Rejected: no size limit.** The compiler took 3.87 G instructions on e64faa2, 5.6% more than the base: `Option<Emitter>` is 808 bytes and a `Result` of a checker struct 704, and both are copied by value. With the cache, limits of 8, 16, 48 and 64 bytes gave 3.48, 3.46, 3.51 and 3.56 G against 3.45 G at 32.
- **Rejected: a pointer only for the recursive fields.** It needs a second rule for which fields are pointers, and a recursive enum then allocates for each recursive constructor anyway.

## D100. Regions are parked, and the allocator comes first

Decision (spike regions-design, for the maintainer at the gate): do not build `Region.run` now. Node regions stays a user feature with priority could, and is parked. Most of the measured cost is in `malloc` and `free`, not in reference counts, so a size-class allocator in `narra_alloc` comes first. The design below is what regions would need when someone builds them. Measurements: `roadmaps/selfhost/nodes/regions-design/prototype/measure.sh` on an Apple M2 (8 GB, macOS 27), instructions retired from `/usr/bin/time -l`, load average 2 to 5.

Measured on `narrac emit selfhost` (the compiler emitting its own C, 183786 lines). Each variant rewrites the compiler's emitted C and emits byte-identical C:

| variant | instructions | user s | peak memory |
| --- | --- | --- | --- |
| base (`malloc`/`free`) | 9.27 G | 0.57 | 135 MB |
| size-class free lists, frees reuse blocks | 5.45 G | 0.42 | 153 MB |
| bump allocation, counts kept, `free` does nothing | 5.04 G | 0.42 | 807 to 911 MB |
| bump, counts kept, no drop walk | 4.63 G | 0.36 | 898 MB |
| bump, no retain and no release at all | 3.75 G | 0.29 | 909 MB |
| base plus a sign check on every retain and release | 9.64 G | 0.58 | 135 MB |

One run makes 19.6 M allocations (580 MB), 510 K reallocs, 60.2 M retains, 70.3 M releases and 15232 copies on write.

- **Skipping counts (question 1).** A region value would carry a negative count, as string literals and stack closure environments do. The sign check costs 3.9% more instructions on the compiler, with no change in user time. On `bench/` it costs 4.9% on `interp`, 0.3% on `strings`, and under 0.4% either way on `sieve`, and nothing on `fib`, `matmul` and `particles`. But a negative count is never 1, so every `_unique` copies, and `Arrays.push` on a region array becomes quadratic. Region values can be written in place only when the checker proves no other name shares them, which is D94 (node shared-write-check). `copy(x)` of a region value must then copy at once instead of relying on copy-on-write.
- **Routing (question 1).** A per-thread "in region" flag read by `narra_alloc` routes arrays, maps, strings, boxes, enum payloads, closure environments and `StringBuilder`. It is not enough alone. A heap value stored into a region container is never released, because the container's release is skipped. Each store site must add the value to a list that the region releases at its end. A generator or coroutine created outside and resumed inside must clear the flag for the resume, and `Co.resume` must copy a region input. `Cell`, `Shared`, `Sender`, `Receiver` and `Task` objects stay on the heap with counts.
- **Escape (question 2).** Drop the parameter: `Region.run(() => ...)`. Allocation follows the flag, so the region value has no use, and no `Scope` rules are needed. Two compile errors need codes. First, the arrow assigns or passes as `mutable` a captured `let` or `mutable` parameter (D77 captures by reference, and reading stays allowed). Second, the result type contains an identity type, `Generator`, `Coroutine` or `Async`. A callee can still write a region value into a `Cell`, `Shared` or channel created outside, and the checker cannot see that. Those writes copy at run time when the identity object is not in the current region. SPEC already says so for channels and `Shared`. `Thread.start` inside a region copies the closure environment to the heap.
- **Copying out (question 3).** The emitter generates one copy function per type that holds boxed values: `string`, `bytes`, `Array<T>`, `Map<K, V>`, `Box<T>`, enum payloads, tuples and structs with boxed fields, `StringBuilder`, and function values (one per closure environment). Only region objects are copied. Heap objects inside the result are retained. A copied object leaves a forwarding pointer in its dead header, so shared subtrees are copied once. The cost is linear in the result's region part. For `narrac fmt` it is one string of the file's size. The compiler has no per-file summary today: the checker reads whole trees.
- **Growth and runtime buffers (question 4).** `narra_realloc` cannot call `realloc` on a region block. Growth takes a new region block and copies. The old block stays until the region ends, so doubling wastes at most the final size. The choice follows the owner's mark (`a->rc < 0`), not the thread flag, since a heap array with count 1 can grow inside a region. The raw `malloc` buffers in `selfhost/runtime/std_io.c`, `std_fs.c` and `std_test.c` are freed in the same call, `std_env.c` keeps one process-wide buffer, and the drop worklist uses plain `realloc`. None of them hold Narra values, so they stay outside the region.
- **Value to the compiler (question 5).** Per-module parsing does not fit: `Modules.load` keeps every tree for the whole compile. Per-function emission does not fit: `Consts.emitFunction` writes the shared `mutable emitter` (literals, closures, counters), which the first escape error forbids. Two phases have a clear end and a string result. `formatSource` (`selfhost/src/fmt.nra:257`) per file: `narrac fmt --check selfhost/src` is 14.21 G instructions base, 9.22 G with free lists, and 8.77 G at most with a region that skips all counts, 5% below free lists. `compileToC` (`selfhost/src/driver.nra:361`) as one region: at most 3.75 G against 5.45 G with free lists (31% fewer, 0.29 s against 0.42 s user), at 6 times the peak memory (909 MB against 153 MB). The 3.75 G bound skips the 15232 copies on write, which is safe only once D94 rejects shared writes.
- **Reason.** The size-class allocator gives 41% fewer instructions and 26% less user time on the compiler, with no language change and 13% more peak memory. A region adds at most 31% more on one phase, needs D94, deep copies, a store list, two errors and run-time copies at identity objects, and keeps all memory until the region ends.
- **Cost.** SPEC section 6 "Regions" and D48 stay as written until the node is built. The SPEC example's `(region) =>` parameter is wrong under this design.
- **Rejected: keeping counts in a region and skipping only `free` (bump row).** 7.5% fewer instructions than free lists, at 5 times the peak memory.
- **Rejected: skipping counts on outer values inside a region.** An outer value can be dropped during the region through a `Cell` write, so a borrowed pointer would dangle. The sign check is per object.
- **Rejected: a region per module parse or per emitted function.** The trees live for the whole compile, and emission writes shared state.
- **Rejected: never freeing in the compiler (one process-wide region).** 6 times the peak memory on the compiler's own source, and it grows with program size on an 8 GB machine.

Size-class allocator: built (node fast-alloc). `narra_alloc` takes blocks of up to 512 bytes, header included, from 32 free lists in steps of 16 bytes, carved from 1 MiB chunks that are never returned to the system. Larger blocks use `malloc`. An 8-byte header holds the class (0 for a `malloc` block), so blocks are 8-byte aligned. `narra_realloc` keeps a small block that still fits, moves it to another class or to `malloc` otherwise, and calls `realloc` on a `malloc` block. AddressSanitizer builds (`-sanitize`) and builds that define `NARRA_PLAIN_MALLOC` keep plain `malloc` and `free`. `narra_live` counts as before. The lists are one global set; making `NARRA_HEAP_LOCAL` `_Thread_local` gives one set per thread. Measured on `narrac emit selfhost` (same machine, median of 9 alternating runs, load average 25 to 46): 9.35 G instructions before, 5.33 G after (43% fewer), user time 1.48 s to 1.12 s, peak memory 133 MB to 150 MB (13% more).

Regions: not built yet.

## D101. Workspaces: a `[workspace]` table, `workspace = true` dependencies, one lock at the root

Decision (spike workspace-design, maintainer answers 2026-11-15, revised after a study of pnpm): build workspaces after package-dependencies and package-exports land. A workspace is a directory whose `narra.toml` has a `[workspace]` table. Its members are packages in subdirectories. A member depends on another member by name with `{ workspace = true }`. The members share one `narra.lock` and one version of each git package, and build, check and test together. This repository becomes a workspace of `selfhost` and `selfhost/tests` (maintainer, 2026-11-14).

```toml
# narra.toml at the repository root
[workspace]
members = ["selfhost", "selfhost/tests", "packages/*", "!packages/old"]

[overrides]
http = { git = "https://example.com/fork/narra-http", version = "2.0.3" }

# packages/app/narra.toml
[package]
name = "app"
version = "0.1.0"

[dependencies]
json = { workspace = true }
http = { git = "https://example.com/narra-http", version = "2.0.1" }
```

Sources: pnpm docs (pnpm.io `workspaces`, `pnpm-workspace_yaml`, `filtering`, `catalogs`, `settings/dependency-resolution`, `cli/link`) and pnpm source (`pnpm11/releasing/exportable-manifest/src/index.ts`, `pnpm11/resolving/local-resolver/src/parseBareSpecifier.ts`), read 2026-11-15.

- **Members.** `[workspace]` has one key, `members`: directories relative to the root. A `*` stands for one whole path segment and matches every directory there with a `narra.toml`. An entry starting with `!` removes the directories it matches, as in `pnpm-workspace.yaml`. Each member has a `[package]` table and a unique name. Two members with one name, a member with no `narra.toml`, and a member with its own `[workspace]` are errors.
- **Root package.** The root `narra.toml` may also have `[package]` (maintainer: yes). The root package is then a member, as pnpm always includes the root.
- **Finding the workspace.** From a package directory, walk up to the first `narra.toml` with `[workspace]`. When its `members` list the package, that is its workspace. When they do not, the package is standalone (maintainer: yes). The 145 fixture packages under `testdata/` need no change.
- **Manifests without `[package]`.** `findPackageDirectory` (`tools/lsp/server.nra`) and `findConfig` (`tools/fmt/config.nra`) take the nearest `narra.toml`. Once the repository root has one, every file under `testdata/` reaches it. Both skip a manifest with no `[package]` when looking for a package.
- **Member dependencies.** `json = { workspace = true }` names the member whose `[package] name` is the key, wherever its directory is. pnpm's `workspace:*` works the same way: it resolves only to a workspace package and never falls back to the registry. The dependency takes no `git`, `version` or other key. It is not fetched and has no lock entry. The member's own `[dependencies]` join the graph.
- **Local directories outside the workspace (question 3).** Not allowed. There is no `path` key. pnpm's `link:` and `file:` accept any relative or absolute directory (`parseBareSpecifier.ts` has no workspace check), and `pnpm publish` leaves them unchanged, so a published package with `link:` breaks for its users. In Narra a fetched checkout is the published form, so a directory outside the repository would not exist for any other user, and the lock could not record it. To work on two repositories together, make both members of one workspace.
- **Version selection.** deps-resolve starts from every member's manifest at once. Each git package gets one version across the workspace, and building one member selects the same versions as building all of them. A git dependency whose name equals a member name is an error (maintainer: yes).
- **Git dependency on a member of another repository (maintainer: yes).** `json = { git = URL, version = "1.2.0" }` finds the package named `json` in the checkout: the root package, or else the `[workspace]` member with that name. In a repository whose root has `[workspace]`, each member is tagged `<name>/v<version>`, as Go tags `<directory>/v<version>`. A repository without `[workspace]` keeps `v<version>`.
- **`workspace = true` inside a fetched checkout.** It becomes a git requirement on the same URL, for the sibling member's name, at the version in the sibling's `[package] version` at that commit. pnpm does the same rewrite at publish (`replaceWorkspaceProtocol`: `workspace:*` becomes the exact local version). Narra has no publish step, so the rewrite happens when deps-resolve reads a fetched manifest. A sibling without a `version`, or with no tag for that version, is an error. Under minimal version selection the version is a minimum, so pnpm's `workspace:^` and `workspace:~` add nothing.
- **Overrides.** The manifest at the root of the build (the workspace root, or a standalone package) may have an `[overrides]` table: `name = { git = URL, version = "X.Y.Z" }`. Every requirement on that name in the graph uses that URL, and the selected version is exactly that version, below or above the minimums. pnpm's `overrides` and Yarn's `resolutions` serve the same uses: a fork, a fix, or a pin. As in pnpm, only the root may declare overrides. An `[overrides]` in any other manifest is an error, and so is an override for a name no package requires. The lock records the selected URL and version like any other entry.
- **One lock file.** `narra.lock` lives at the workspace root, as pnpm's default `sharedWorkspaceLockfile: true` keeps one `pnpm-lock.yaml`. A command on any member reads and writes the root lock. A `narra.lock` in a member directory is an error that names the root lock. The lock lists git packages only.
- **Commands.** Every driver command already takes a path, so the path selects the work.

| path given | `build` | `run` | `test` | `check` | `fmt` | `query` |
| --- | --- | --- | --- | --- | --- | --- |
| a member directory | that member | that member | that member's tests | that member | files under it | that member |
| the workspace root | every binary of every member | the binary named by `-bin`, searched across members | each member's tests, one program per member, in `members` order | every member, diagnostics merged and sorted | files under every member | every member's modules (maintainer: yes) |
| a file | as today | as today | as today | as today | as today | as today |

- **Selecting related members.** With a member path, `-dependents` adds every member that depends on it, directly or not, and `-dependencies` adds every member it depends on. These are pnpm's `--filter ...json` and `--filter json...`. `build`, `test` and `check` take both flags. The names avoid `-filter`, which `narrac test` already uses for test names.
- **Build output.** Unchanged: executables go to the current directory under their binary name, or to `-o`. Binary names are unique across the workspace, because a root build writes every member's binaries into one directory.
- **Tests of dependencies.** A member's tests do not run when a member that depends on it is tested, unless `-dependencies` selects it.
- **Module hashes.** The package being built hashes its modules without its name, as today. Every other package in the build, member or git, hashes with its name (package-dependencies). So `narrac emit selfhost` keeps the seed's C names.
- **Language service.** From an opened file, take the nearest manifest with `[package]`, then find its workspace. Check that member and every member that depends on it, each as its own program. This is `-dependents` applied after each change. Publish diagnostics only for each program's own modules. `Modules.ParseCache` is keyed by source path, so a member shared by several programs is parsed once. The per-module check state in `tools/lsp/cache.nra` and `Server.reported` are keyed by package directory. The language service never writes the lock and never fetches.
- **`[fmt]`.** A member without a `[fmt]` table uses the `[fmt]` of the workspace root, then the defaults. A member's own `[fmt]` wins.
- **Exports.** A member is a dependency package to the members that import it, so D97 applies without a new rule. package-exports lands first in batch-16, and the workspace children test `[exports]` between members.
- **This repository.** Root `narra.toml` with `[workspace] members = ["selfhost", "selfhost/tests"]`, with no `[package]` and no `[fmt]`. A root `[fmt]` would format every `testdata/` file through `findConfig`. `std/` stays embedded through `std/source/text.nra` and is not a member. `bench/` programs stay single files. The testrunner imports no `narrac/` module, so the move adds no member dependency. `sh selfhost/bootstrap.sh` and `sh scripts/test.sh` keep their paths.
- **Codes.** E0480-E0490 for workspace errors. Override errors take codes from deps-resolve's E0450-E0459.
- **Reason.** Every driver command takes a directory, so a workspace needs one new table, one dependency form and a walk up to the root. Member dependencies reuse the loader, the hash rule and the exports check of package-dependencies and package-exports. One lock and one selection over all members give one version per package across the repository (SPEC section 15). Naming members by name, as pnpm's `workspace:*` does, lets a member move without editing its dependents, and lets a fetched checkout turn the dependency into a versioned git requirement.
- **Cost.** Six nodes, five M and one S (`roadmaps/selfhost/nodes/workspace-design/outcome.md`), plus proposed brief changes to deps-fetch and deps-resolve. `contracts/dependencies.md` goes to version 2: `Dependency` gains `workspace: bool`, and `checkoutPath` is keyed by the tag, since `json/v1.2.0` and `core/v1.2.0` of one repository are different commits. A root check of N members is N full checks, and a member shared by several dependents is checked once per dependent. A fetched member pins its siblings at the versions in its own commit, so an author who changes a sibling must bump and tag it before the dependent's tag.
- **Rejected: `{ path = "../json" }` between members.** A name finds the member wherever it sits, and a path breaks when a member moves. pnpm keeps `workspace:../path` as a second form. One form is enough here.
- **Rejected: `link:` and `file:` directories outside the workspace.** See question 3 above.
- **Rejected: pnpm `linkWorkspacePackages`, linking a member in place of a git dependency whose version range it satisfies.** It hides which source a build uses (maintainer: a member with a git dependency's name is an error).
- **Rejected: catalogs (`catalog:`, `[workspace.dependencies]` in Cargo).** pnpm uses them so every project asks for the same range. One selection over all members already gives every member the same version. A catalog would only save repeating a URL and a minimum, and adds a second place to read a dependency from. It can be added later without changing the lock.
- **Rejected: per-edge overrides (`qar@1>zoo`, Yarn `a/b` resolutions) and version-range selectors.** Each gives one package two versions in one build, which SPEC section 15 forbids.
- **Rejected: removing a dependency with an override (`"-"`).** A Narra import of a removed package fails to load. pnpm can drop a package that no code reaches at run time. Narra cannot know that before checking.
- **Rejected: injected dependencies and peer dependencies.** pnpm injects (hard-links) a workspace package so its peer dependencies resolve from the consumer's `node_modules`. Narra compiles every package from source into one program with one version per package, so every dependency already behaves like a peer, and there is no `node_modules` layout.
- **Rejected: `--filter` by name pattern, by `**` glob or by git ref (`[origin/main]`).** A path already names a member. A git ref selector puts `git` into every driver command. `-dependents` and `-dependencies` cover the graph selections. pnpm's `^` forms (dependents without the member itself) are left out until a use appears.
- **Rejected: `**` in `members`.** It reaches nested packages such as test fixtures, and `!` entries would then be needed to take them out.
- **Rejected: a lock per member (pnpm `sharedWorkspaceLockfile: false`).** Members could then select different versions of one package, and a member that depends on another would build against versions its dependency never tested.
- **Rejected: an error for an unlisted package with an `exclude` key (Cargo).** Maintainer: unlisted packages stay standalone.
- **Rejected: a `--package NAME` flag on the driver.** Every driver command already takes a path. `query` keeps its `--package DIR`.
- **Rejected: a shared target directory.** The driver writes no build products besides the executables.
- **Rejected: a `go.work` file next to `narra.toml`.** A second manifest format for the same facts.

Built in batches 18 and 19: the `[workspace]` table, `workspace = true`, `[overrides]` and the root lock, the commands at the workspace root with `-dependents` and `-dependencies`, the language service over members, git dependencies on a member of another repository, and this repository as a workspace. Not built: go to definition into a git dependency, and the double body check in the language service.

## D102. Contracts get `||` and relations between parameters; no `!`, no `&&` inside a pattern

Decision (spike contract-logic-design; maintainer, 2026-11-12). Facts about one name stay one interval (D92, D95). A second kind of fact, a relation between two names, is added. Counts: `roadmaps/selfhost/nodes/contract-logic-design/count.py` on `feat/batch-11` (text heuristics; `-v` lists each site). `selfhost/src` and `std/src` hold no `requires` or `ensures` line today, so the counts are of checks that a contract could replace: 70 `if` and `while` conditions read an integer parameter, and 42 of them are entry guards (among the first three statements, the block returns or panics). Measured base: `narrac emit selfhost` retires 2.41G to 2.43G instructions (two runs, batch-11 start).

**1. `||` in `requires` (built).** `requires x < 0 || x > 10`, `requires (index >= 0 || index == -1) && count != 0`, `requires a != 0 || b != 0`.

- **Syntax.** A `requires` line is clauses joined by `&&`. A clause is one comparison, or comparisons joined by `||`. Each comparison is an integer parameter against an integer constant as today, or two parameters (part 2). Parentheses group a clause. `&&` inside `||` (`a > 0 && b > 0 || c > 0`) is E0984, with a hint to split it. The condition stays a conjunction of disjunctions, so each clause is proven alone.
- **Caller.** A clause is proven when one of its comparisons is proven from what the caller knows: a constant, a name a check narrowed, or a relation (part 2). A caller that checked `if (x < 0 || x > 10)` knows only the hull of the two sides: every int except zero, which proves neither side. So it passes `x` after a check that proves one side, or a constant. An unproven clause is E0985 at the argument of its first parameter, and the message names the whole clause (`requires x < 0 || x > 10`).
- **Body.** A clause whose comparisons all name one parameter gives that parameter the hull of its sides (`joinFacts`). `requires x == 1 || x == 3` gives `1 <= x <= 3`. `requires d < 0 || d > 0` gives non-zero, so the body may divide by `d`. A clause over two parameters gives nothing.
- **Each side is built as `refineFact` builds it.** On a `u64` name a bound from 2^63 up is negative as an int, and `refineFact` (`check/contracts/operands.nra:350`) drops such a comparison. A side with such a bound is the unknown fact, so the hull is unknown too. Otherwise `x == 9223372036854775813 || x == 1` on a `u64` would join to `x <= 1`, and `y << x` would pass with a count of 2^63 + 5.
- **The same hull in checks.** D92 narrowing gives nothing for a true `||` (or a false `&&`) today. It gets the same rule, so a body and an `if` know the same: in `if (d < 0 || d > 0)` the `then` branch knows `d` is non-zero. Only a `||` whose comparisons all name one local against constants. Anything else still gives nothing. Amends D92.
- **Rejected: a set of intervals per name.** `x < 0 || x > 10` would live as two intervals, and a caller's `if` could prove it. Every fact read (divisors, shift counts, fixed array indexes, contract arguments, `ensures` returns) and every narrowing (about 6000 checks in `selfhost/src` and `std/src`) would work on lists instead of one `low`, `high` and `nonzero`. No check needs it: the one guard that excludes a range, `std/src/json.nra:409` (`unit < 55296 || unit > 56319`), negates to an interval that `&&` already writes.
- **Count.** 0 entry guards need `||` in a `requires`. A guard joined by `&&` negates to a `||` condition. The script finds 12, and read by hand none rejects its input. 9 pick a branch for valid input (`byte >= 48 && byte <= 57` in hex digit readers, `lexer.nra:1004`, `tools/lsp/server.nra:56`, `json.nra:278`). 3 are the checked accessors that turn an index into an `Option` (`std/src/fixedarray.nra:5`, `tools/lsp/navigation.nra:266`) or a saturating multiply (`check.nra:1330`). Built because it is small, TypeScript writes it, and SPEC section 13 lists `||` among the forms E0984 rejects (maintainer).

**2. Relations between two parameters (built).** `requires low <= high`, `requires first < end`, `requires left != right`.

- **Syntax.** A comparison of two integer parameters of the same type with `<`, `<=`, `>`, `>=`, `==` or `!=`, with no offset. A relation may stand alone or be a side of a `||` clause. An offset (`low + 1 <= high`) is E0984, since the `+` wraps; so is the same parameter on both sides.
- **The fact.** A relation between two integer locals is the set of orders still possible between them: less, equal, greater (three bits). `<` is {less}, `<=` is {less, equal}, `!=` is {less, greater}. Narrowing intersects the sets. A set proves a comparison when it is a subset of the comparison's set. It lives in `checker.localNames` beside the intervals, keyed by the pair with the smaller local first, so it is scoped and undone like them. Each local keeps a short list of the locals it has a relation with, also in `localNames`, so ending one name's narrowing (an assignment, a `mutable` call, a loop that assigns it) ends its relations without a scan.
- **Where it comes from.** A `requires` relation, at the start of the body. A D92 check between two integer locals of the same type: `if (low <= high)` in the `then` branch, its opposite in the `else` branch, the body of a `while`, the right operand of `&&` and `||`, and the rest of the block after an `if` whose `then` branch ends. A local captured by an arrow function gets none, as for intervals.
- **Bounds flow one step.** When a relation is recorded, and when a name with relations is narrowed against a constant, each related name takes the bound the relation passes on. With `low <= high`, `low` takes the high end of `high`, and `high` takes the low end of `low`. `==` passes both ends. The step does not repeat through a third name, and relations do not chain: `a < b` and `b < c` give nothing about `a` and `c`.
- **What the body can use it for.** `high - low` can still wrap (`low = -6e18, high = 6e18` gives a negative result), so the relation proves nothing about a difference. It proves three things. (a) A call to another function with `requires low <= high` or a weaker relation (`<` proves `<=` and `!=`). (b) Bounds through the step: `requires low >= 0 && low <= high && high < 64` makes `low` a valid shift count and a valid index of a `FixedArray<T, 64>`, and gives `high >= 0`. (c) `ensures` returns from those bounds (`return Some(low)` against `ensures Some(< 64) | None`).
- **Caller.** A relation requirement is proven by any of these. Two constants that meet it, ordered as the parameters' type orders them (a `u64` constant from 2^63 up is above every other). Intervals that do not overlap in the needed way (`x <= y` when the high end of `x` is at most the low end of `y`, both bounded). The same local passed twice (`f(n, n)` proves `<=`, `>=` and `==`). A relation the caller holds between the two argument names, from its own checks or its own `requires`. The call records the relation set between its argument names when it is checked, since `checkContractCalls` runs after the narrowing has ended.
- **`u64`.** A relation is about the true values, which the emitted C compares unsigned, so the set is sound on `u64` whatever the bounds. The bound step and the interval proof use only bounded ends. On a `u64` an end from 2^63 up is no bound (as `narrowFact` treats it today), so neither passes a value from 2^63 up on as a small bound.
- **Count.** 7 checks compare two integer parameters, and 2 reject their input: `syntax/ast/ids.nra:54` (`end < first`, returns `Err`) and `std/src/random.nra:32` (`low >= high`, returns `None`, as D92 requires of std functions). The other 5 are shortcuts for equal arguments (`check/sharing/writes.nra:571`, `603`, `789`) and `Int.compare` (`std/src/ext__int.nra:4`, `7`). About 100 checks compare two names with `<`, `<=`, `>` or `>=`, and about 117 with `==` or `!=`. Each records a relation when both are integer locals.
- **Rejected: relations with an offset (`a - b <= c`, octagons).** The offset needs an overflow argument at every use under wrapping, and the storage grows with the square of the number of names.

**3. `!` in `requires` (not built).** `requires !(x < 0)` stays E0984. The message gives the rewritten condition (`write x >= 0`), computed by negating the comparison (`!(a || b)` becomes `!a && !b`, each negated).

- **Reason.** `!` over a comparison is always rewritable, and the condition text is what a caller reads in E0985 (`requires x >= 0 of pick`). One spelling keeps the declaration and the error the same. 0 of the 70 parameter checks negate a comparison. 6 lines in all put `!(` before a comparison, 3 of them in checks (`count.py -v`, the `negation` rows). None negates a single comparison of an integer name with a constant.
- **Rejected: `!` over a comparison only, as D92 checks allow.** It costs as little as the hint, but adds a second spelling for each comparison and nothing a caller can prove.

**4. `&&` inside an `ensures` pattern (not built); several lines stay.** `ensures Some(>= 0 && < 64) | None` stays a parse error. Write one line per bound: `ensures Some(>= 0) | None` and `ensures Some(< 64) | None`.

- **The facts are the same.** A caller narrows by each line in turn (`seedPatternFacts` intersects them), and each alternative joins to its hull. So the two lines give `0 <= n <= 63` exactly as `&&` would. Checked with the batch-11 compiler: a result of `digit(byte)` with the two lines is a valid shift count (`1 << count`). Each `return` is proven against every line, so each value meets both bounds.
- **The one difference.** With two alternatives that bound the same place, lines are weaker on the return side. `ensures Some(>= 0) | Some(>= 100)` with `ensures Some(< 10) | Some(< 110)` accepts `return Some(50)`, which `Some(>= 0 && < 10) | Some(>= 100 && < 110)` would reject. A plain integer result has the same gap (`ensures >= 0 | >= 100`). Callers learn `0 <= n < 110` either way.
- **Count.** 24 functions return an `Option` or `Result` of an integer. 2 have a result bounded on both ends by constants, `readHex4` (`0` to `65535`) and `readCodePoint` (`0` to `1114111`) in `std/src/json.nra`, and two lines describe both.
- **Rejected: `&&` in patterns.** A new `Pattern` variant legal only in `ensures`, with a case in every pattern switch (checker, matrix, emitter, `fmt`, `ast/dump`, `ast/ids`, `trivia`, `query/sites`, `typesdump`), for no fact a caller does not already get.
- **Rejected: a range pattern (`0..64`).** Narra has no range syntax. Ranges are `Ranges.between(0, 64)`, a call.

- **Out of scope (maintainer, 2026-11-11).** Field paths and floats in conditions and facts: bind the field to a local first.
- **Prior art.** Ada and SPARK preconditions, Dafny `requires` and Eiffel `require` take any boolean, and prove it with an SMT solver or check it at run time. Narra proves with intervals and no solver, so only forms the facts can hold are allowed. Abstract interpretation over intervals joins a disjunction to its hull, which is the body rule here. A relation as a set of orders is the sign of `b - a` kept without computing `b - a`, so it needs no overflow argument.
- **Cost.** Node contract-logic, size L: `||` clauses and relations in `requires`, the hull and relations in D92 narrowing with the bound step, the `!` message, SPEC sections 13 and 4 (the D92 checks paragraph), samples and error tests. No new error code: E0984 and E0985 change their messages. No `Pattern` change. Every check between two integer locals in `selfhost/src` now writes a fact, so `emit selfhost` may rise; the node measures it.

Built (node contract-logic, 2026-11-12): parts 1 to 3 as decided. A call reports one E0985 for the failed one-comparison clauses of an argument, joined by `&&` as before, and one per failed `||` clause; a clause whose parameters all got constants names their values: `5 does not satisfy`, or each parameter in parameter order, `x = 5 and y = 1 do not satisfy` (a new E0985 format). An offset is any comparison of two parameters with `+` or `-` on a side, `x - y >= 0` included. In D92 checks the hull covers a `||` whose sides are joined by the same operator; a side that is not a comparison of the one local with a constant gives nothing. The bound step also runs when an `ensures` fact or a fixed array loop narrows a local, since both go through `narrowFact`. `emit selfhost`: 2.470G instructions before, 2.482G after, on the same source (+0.5%).

## D103. Array patterns; no destructured parameters and no destructuring assignment

Decision (spike destructuring-design; maintainer, 2026-11-12): build array patterns, with a named rest that copies. Do not build destructured parameters or destructuring assignment. Array patterns keep TypeScript's syntax and meaning where Narra's rules allow. Bound names follow the rule for bindings that copy part of a value (D81): they are read-only copies. Counts: `roadmaps/selfhost/nodes/destructuring-design/count.py` on `feat/batch-10` (text heuristics; `-v` lists each site).

**1. Array patterns (built first, the only form built).** `[]`, `[only]`, `[a, b]`, `[first, ..._]` and `[first, ...rest]` in `match` arms and `is` tests, over `Array<T>` and `FixedArray<T, N>`.

- **Meaning.** A pattern without `...` matches an array of exactly that length. A pattern with `...` after `k` elements matches arrays of `k` elements or more. Element patterns nest and can be any pattern, including literals: `[_, "hash", text, output]`. `...` appears at most once, last.
- **Named rest.** On an `Array<T>`, `...rest` binds a new `Array<T>` that holds the remaining elements, retained. Like a slice (D60), it costs linear time in the tail and one allocation per match that binds it. `[first, ...rest] => sum(rest)` is therefore quadratic over the whole array. `..._` binds nothing and copies nothing. On a `FixedArray<T, N>` a named rest is a compile error: its type would be `FixedArray<T, N - k>`, and D95 allows no arithmetic on `N` in types. Write `..._` and index the array.
- **Bindings.** Each bound element is a retained copy, read-only (D81). The emitter tests the length once and reads the elements without a bounds check.
- **Exhaustiveness.** Lengths are constructors in the usefulness matrix of `check/match/patterns.nra`. `L` is the largest element count in any arm, with or without `...`. The cases are the exact lengths 0 to `L` and "more than `L`". A pattern with `...` after `k` elements covers every length from `k`. So `[]` and `[_, _, _, ..._]` leave lengths 1 and 2 uncovered. A missing case is reported as a pattern (`[_]`, `[_, _]`, `[_, _, _, _, ..._]`). Guarded arms do not count toward exhaustiveness. Unreachable arms are E0983 as today.
- **Irrefutable patterns.** `[..._]` and `[...rest]` match an `Array` of any length, so they are irrefutable when they appear alone, and `const [...rest] = items` is allowed (a copy, as `copy(items)` would be). Every other pattern on an `Array` is refutable: `const [a, b] = items` is E0715 (the existing "this pattern does not match every value; use match or `is`" error). No new panic: D92 keeps array indexing as the only array panic, and a hidden length panic would be a second one. On a `FixedArray<T, N>` with a known `N`, a pattern of exactly `N` elements, or `..._` after at most `N`, whose elements are irrefutable, is irrefutable and works everywhere a struct pattern does: `const`, `let`, `for ... of`, and nested in tuple and struct patterns. Any other length is a compile error at the pattern. In a generic body where `N` is a type parameter, only `[..._]` is irrefutable; any other FixedArray pattern in `const`, `let` or `for ... of` is the same length error, because one instance cannot prove it for every `N`. In `match` and `is` such patterns are length tests, checked per instance.
- **Other types.** An array pattern on a value that is not an `Array` or `FixedArray` (`string`, `bytes`, `Map`, `Range`, a generator) is a compile error.
- **TypeScript reading.** `const [a, b] = items` is valid TypeScript that gives `undefined` for a short array. In Narra it is a compile error with a fix, which keeps SPEC section 2's promise.
- **Count.** 352 tests of `Arrays.length(x)` against a constant; 53 of them read `x[0]` to `x[9]` within 6 lines, and 15 of those are the argv dispatch in `selfhost/src/main.nra` (`Arrays.length(arguments) == 4 && arguments[1] == "hash"` becomes `[_, "hash", text, output] =>`). 15 loops start at index 1 of an array (`Ranges.between(1, Arrays.length(x))`, for example `emit/expressions.nra:270`, `fmt.nra:1454`, `check/calls/constructors.nra:437`, `effects.nra:243`). They walk the tail after a first element handled apart, the shape of `[first, ...rest]`; some also use the index, and those stay index loops.

**2. Destructured parameters (rejected).** `function area({ width, height }: Rect)` and `(#[x, y]: #[int, int]) => x + y` are not built. The node param-destructuring is dropped.

- **Reason (maintainer).** A destructured parameter has no name, so a call with named arguments (D87) cannot pass it by name. Positional arguments must come before named ones, so a caller also cannot name any parameter before it. The form would weaken named arguments, and the maintainer keeps named arguments whole.
- **Reason.** 3 functions would shorten (`std/src/shape.nra` tuple2ToValue, tuple3ToValue, tuple4ToValue). 85 plain struct parameters are read only through 3 or more fields, but reading `rect.width` is as clear. 0 arrow functions destructure their parameter. `const { a, b } = parameter` on the first line does the same job.

**3. Destructuring assignment (rejected for now).** `#[x, y] = #[y, x]` and `{ x, y } = point` into existing names are not built. The node destructuring-assign is dropped.

- **Reason.** 4 sites would shorten, and every one needs field or element targets: 1 element swap (`std/src/random.nra:57`) and 3 runs of field copies from one value (`selfhost/src/stmts.nra:669`, `989`, `1115`, as `checker.loops = finished.loops`). 0 sites assign the parts of a tuple result to existing names. A form limited to `let` names would shorten none of them.
- **Reason.** Neither spelling is TypeScript text. TypeScript writes `[x, y] = [y, x]` with array literals, which in Narra would be an array pattern assignment, refutable on `Array`. The tuple spelling `#[x, y] = ...` is new syntax. `{ x, y } = point` at the start of a statement is a block in Narra, and TypeScript itself needs `({ x, y } = point)`.
- **Reason.** Field and element targets need rules of their own: all reads before any write, a target whose index reads a name that an earlier target assigns, and E0978 for each target against the temporaries. The three-line swap already states the order.
- **Rules if it is reopened.** The right side is evaluated whole into temporaries, then each target's place is evaluated and written left to right. Targets are a local `let`, a field or element of a changeable value, or the contents of a `mutable` parameter (the targets of `=`). A target whose path reads a name that an earlier target in the same pattern assigns is a compile error. Each write is checked by E0978 as the separate assignment would be. Only the tuple form; the struct form waits for a parenthesized statement form.

- **Rejected: a named rest that is a view.** Narra has no slice type, and a view into an `Array` would need a parent pointer, the cost D60 avoided for strings.
- **Rejected: `const [a, b] = items` on an `Array` with a length panic.** A new panic site against D92.
- **Rejected: only `..._` in the first build.** It avoids the hidden copy, but the 15 tail loops are the shape of `[first, ...rest]`, and the copy has the same cost as a slice, which D60 already accepts (maintainer).
- **Prior art.** TypeScript array destructuring and rest elements. Rust slice patterns (`[first, .., last]`, `[first, rest @ ..]` binding a slice view) and their exhaustiveness over lengths. Swift and Go have no array patterns. Kotlin destructures data classes but has no array patterns.
- **Cost.** A new `Pattern` variant in the AST, its dump, `fmt`, `ast/ids` and `trivia`; length constructors in the matrix; a length test and a tail copy in the emitter; FixedArray length checks, which need the scrutinee type where irrefutability is decided. About 600 lines. Codes in the patterns range: E0722 (`...` twice or not last), E0723 (FixedArray length), E0724 (named rest on a FixedArray), E0726 (an array pattern on another type).

Built: part 1 (node array-patterns, 2026-11-12). Amendments from the build:

- E0722 is a parser error: anything after the rest, a second `...` included, fails at that token. A trailing comma after the rest is the same error, and `narrac fmt` writes none.
- An array pattern in `ensures` is E0987 (a new message row), since the prover keeps no array facts.
- A generic instance repeats its declaration's checks with `N` known. There, a FixedArray length that cannot match is not an error, and no `match` is judged again for unreachable arms or exhaustiveness: the declaration's own body already judged every match, against the open length where `N` is a parameter, where only `[..._]` or `_` covers every length. The emitter writes `false` for the test of an arm whose length cannot match in the instance.
- A FixedArray length error in a destructuring stands in for E0715, so `const [a, b] = values` over a generic `N` reports E0723 alone.

## D104. A local holds its value until its block ends

Decision (node checker-emitter-copies, 2026-11-12). Closes the first E0978 gap that D94's shared-write-error amendment left open, and keeps the second one documented. A debug-built compiler now compiles itself with `NARRA_CHECK_COPIES=1` and exits 0 (before: `array 956, map 971` hidden copies on `emit selfhost`, `array 3, map 1` on `check testdata/arrays.nra`).

1. **A write after another name's last use is an error when it copies.** A `const` or `let` local holds its value until its block ends, as the emitter releases it there. A write is E0978 while such a local shares the written place, also after the local's last use, when the write copies a heap object the local holds: an array, map, `Box`, `StringBuilder` or generator on the path from the shared place to the written place, or anything inside the place that a `mutable` argument passes. The shared value must be able to hold one: a struct of numbers never copies. An enum counts when a payload can hold one, since `Some(bag.items)` keeps the array of `bag.items` (fresh review); a `mutable` call on a struct whose shared part is an enum still copies nothing, because the payload is not a place. The error names the end of the block (`which load.items still holds until its block ends at line 21`) when no later use comes first, and offers the same `copy(...)` fix. A destructuring `const` or `let` counts too, and so does one initialized with `copy(...)`: a part taken out of a copy of an enum shares the original's part, and the copy's credits end when the copy or the original's part is released, so a later write would be a hidden copy (fresh review: `const snapshot = copy(bag.items); bag.items = []; let list = snapshot; Arrays.push(mutable list, 3)`). To change such a part, take `copy(...)` of the part. The bindings of an `is` or `match` on a value that is not a place (a call result, a constructor) hold it until the `if` block or the arm ends, and a `for (const ...)` binding over such a value until the body ends (fresh review: `if (makeList() is Some(found)) { let list = found; Arrays.push(mutable list, 3) }` copied unseen). Bindings of a place keep the earlier rule (a later use), since the place holds the value. A write that another error already points inside (between the start and the end of the written place) is not reported again.
   - **Rejected: releasing a local at its last use in the emitter** (no new errors). The emitter would need the liveness walk for every branch, loop, closure capture and generator state, and the point where a value is freed would move, which is also when a resource closes (section 6). It stays possible later: it only turns some errors back into accepted code.
   - **Cost.** 119 errors in `selfhost/src` and 2 in `selfhost/tests/src`. Most are a deep `mutable checker` or `mutable emitter` call beside a local read out of it, which the rule cannot tell apart from a write to that part. About 75 sites take the `copy(...)` fix (a retain at the call), the rest push a literal directly or move the value into its owner inside a helper, whose locals end at its return. A value taken out of a narrowed `Result` and then changed (`let names = listed.value; sortNames(mutable names)`) always copied; it now has to say so.
2. **Shared elements stay a documented gap.** `Arrays.filled(row, n)` and `[row, row]` make elements that share one value. The sharing belongs to the array value, not to a name: it travels through results, fields and parameters, and nothing is inferred across functions (D46, D94), so the rule would need a new marker in function types. The debug copy check reports it. The compiler had one such site (`filledArray([], n)` in `query.nra`), now one list per node.
3. **Found: a `mutable` parameter that takes another parameter's value.** `into.pairs = other.pairs` in a function with `mutable into` and a plain `other` leaves the caller's two arguments sharing after the call. Neither E0976 (results) nor E0978 (one body) sees it. It caused 1785 of the 1927 hidden copies (`mergeInto` in `check/sharing/writes.nra`, now `copy(other.pairs)`). Left as a known gap in SPEC section 6; a rule would treat a store into a `mutable` parameter like a result without `from`.
4. **Found: a part of a temporary copy of a heap enum.** `let row = takeLeftRow(copy(tree)); row.cells[0] = 9` compiles, and the copy check reports it: `copy(x)` shares nothing, and the temporary copy takes its credits back when the statement ends. An inline enum (`takeItems(copy(found))`) keeps the credit on the array itself and is explained. Left as a known gap in SPEC section 6.
5. **The copy check runs on `emit`.** `exitWithoutRelease` ends the process with `Process.exit` unless `NARRA_CHECK_LEAKS` is set, which skipped the copy report, so `NARRA_CHECK_COPIES=1 narrac emit` always exited 0. It now also returns normally when `NARRA_CHECK_COPIES` is set.
6. **CI.** The `copies` suite builds a debug compiler from `selfhost/` and runs it on `selfhost/` with the copy check; exit 103 fails it.

## D105. `@const` functions run in an evaluator inside the compiler

Decision (spike const-eval-design; approved by the maintainer on 2026-11-12, with every recommended answer): a top-level `const` may call a function marked `@const`. The compiler runs the call with a tree-walking evaluator over the checked AST and writes the result into the C. This amends D61's "a constant may not call a function": a constant may call an `@const` function, and nothing else. The call is written at the constant, so D12 still holds: no call is hidden. Measurements: a throwaway prototype in the spike's scratch folder (`roadmaps/selfhost/nodes/const-eval-design/log.md` has the table), Apple M2, macOS 27, `-release` builds.

1. **Evaluator, not compiled C.** The evaluator lives in `selfhost/src/consteval.nra` and walks the checked AST with the checker's side tables. Values are Narra values in the compiler (`int`, `string`, `Array`, `Map` and so on), so value semantics, wrapping arithmetic (D92) and map insertion order come free. Each std row the evaluator supports calls the same std function inside the compiler, which links the same runtime as the program. A test runs every `@const` sample twice, once at compile time and once as an ordinary call at run time, and compares the printed results.
2. **Marked, not inferred.** Only a function written with `@const` may be called from a top-level constant. Its body is checked where it is declared, against the rules of item 3, even when no constant calls it. Outside a constant it is an ordinary function. An exported function can change its body without changing its signature, so inference would let a private edit break a constant in another module; with the mark, the edit fails in the module that made it.
3. **What an `@const` body may do.** Its effects are at most `alloc` (D58: an exported one declares at most `uses alloc`). It may call other `@const` functions, constructors and the std functions of `std/string`, `std/array`, `std/map`, `std/option`, `std/result`, `std/char`, `std/range`, `std/int`, `std/float`, `std/math`, `std/bytes`, `std/fixedarray` and the sized number modules, as long as the call's effects stay inside `alloc`. `Math.sin`, `cos`, `tan`, `atan2`, `exp`, `log` and `pow` are left out (see item 9). So are the functions that take a function, since an `@const` body cannot make or call a function value: `Options.map`, `andThen` and `orElse`, `Results.map`, `andThen` and `mapErr`, and `Arrays.map`. A call to any of them is E1052. The std source functions of the allowed modules run as Narra bodies. The first build (node const-functions) supports `std/string`, `std/array`, `std/map`, `std/int`, `std/float` and `std/range`: 45 registry rows. The other modules on the list follow in a later node. It may read top-level constants and use loops, `match`, `is`, patterns, `mutable` parameters and locals. It may not: call a function that is neither `@const` nor an allowed std function, use an arrow function or call through a function value, be a generator or call one, use `unsafe`, `extern` functions, `Ptr`, `Cell`, `Shared`, channels, threads or async, or have a type parameter with a trait constraint. Trait implementations: only the built-in and derived ones run (`==` and map keys on numbers, strings and derived types, templates of built-in types, the `Ordered` instances that `Math.min`, `max` and `clamp` use on numbers and strings). A user `implement` block reached from an `@const` body is E1052. Its parameter and result types hold only numbers, `bool`, `char`, `string`, `bytes`, `Array`, `Map`, `FixedArray`, `Option`, `Result`, tuples, and structs, enums and distinct types made of these.
4. **`alloc` is allowed.** Nothing outside the compiler observes an allocation at compile time, and tables, the main use, are arrays and maps.
5. **Limits.** Per top-level constant: 10 million evaluation steps (one per expression node, statement and loop turn), 64 MiB of values (counted at the evaluator's allocation points: 8 bytes per number, element, field and entry, string and bytes lengths rounded up to 8, 16 per array, map and box), and 1000 nested calls. A self-call in tail position runs as a loop, as section 11 compiles it, so it does not count toward the depth. Each limit is a compile error at the constant that names the limit and shows the call chain. The evaluator charges the memory budget before each std call that allocates, from its arguments (`Arrays.filled(value, count)`, `Arrays.withCapacity`, `Str.repeat`, `Str.join`, `Str.replace`, string concatenation and templates), so the call never runs when it would pass the budget. `Arrays.filled(0, 100000000)` would take 800 MB in the compiler; it is E1055 instead. Measured: a 256-entry CRC-32 table takes 26,370 steps (0.26% of the budget) and about 2 KiB of values; the prototype walker gives the same table as the compiled function and runs at 44 instructions per step, about 80 times slower than native code. With a margin of 10 for a full evaluator, 10 million steps take under 1 second. A 65,536-entry table with 16 bit turns per entry takes 13 million steps and 512 KiB, so it fails the step budget: that size is what `lazy` values or a generated source file are for.
6. **Panics become compile errors.** `panic`, a failed `assert`, an index out of range and the remaining std panics (`Str.sliceFrom`, `Str.charAt`, `Str.nextChar` on a bad position) stop the evaluation. The std functions that panic call `narra_panic` in the compiler, which would end the compiler, so the evaluator checks their preconditions (a position inside the string and on a character boundary) before it calls them, and reports the panic itself. The error is at the constant, with the message and the call chain from the constant down to the failing call. Division and shifts cannot fail: the checker already proves them (D92).
7. **Writing results into C.** A small writer turns the value into C, without building AST (a constant's body has no node ids for new nodes). A scalar result (number, `bool`, `char`, a constructor without fields) is a static constant: it is written at each use, as D61 does for scalars. Any other result gets the D61 getter, which builds the value from literals on first use. A float that is not finite is written as `NAN`, `INFINITY` or `-INFINITY` from `<math.h>`, since the printed form (`nan`, `inf`) is not C. Allowed code can make one (`Float.sqrt(-1.0)`, `1.0 / 0.0`). An array of scalars is written as a `static const` C array, and the getter copies it into a new counted array with one `memcpy`. The counted array itself is still built at first use, so D61's "no static C data for counted values" holds. Reason: the getter's one store per element is fast at run time (a 65,536-element getter adds 7.8 M instructions to a debug-built program's start), but clang takes 25 s at `-O2` on a 4096-element getter, 126 s on 16,384, and 153 s on 65,536 in a debug build (the `-O2` build was stopped after 4 minutes), against 0.17 s for a 65,536-element `static const` array with `memcpy`. Fully static counted values (a negative count, like string literals) are worth a node only when a profile shows first-use builds of non-scalar tables.
8. **Where calls are allowed.** Only as the value of a top-level `const`, or inside the constant parts of one (`const pair = #[square(2), square(3)]`), with constant arguments. Not in types (D95 allows no arithmetic on `N` in types), not in struct field defaults (SPEC section 4 asks for a compile-time constant there; the first build keeps defaults as they are), not in build conditions, and not needed in `lazy` values, which run at first force anyway. An `@const` body may read top-level constants. A constant that reaches itself through such a read is a compile error, like E0191.
9. **Determinism.** A result depends only on the source and the target. Maps keep insertion order, and `int` and sized numbers wrap the same way in the compiler and the program. Floats are IEEE doubles on both supported targets, and the compiler prints them with the same runtime function (`lstr_from_f64`). One gap was found: clang contracts `a * b + c` into a fused multiply-add on arm64 by default, even at `-O0`, so a program can compute a different last bit than the evaluator. The emitted C starts with `#pragma STDC FP_CONTRACT OFF` (checked: clang then emits `fmul` and `fadd`; gcc in `-std=c11` mode does not contract). The C library's `sin`, `cos`, `tan`, `atan2`, `exp`, `log` and `pow` are not correctly rounded, and the compiler's host library can differ from the target's when building for another platform, so `@const` bodies may not call them. Arithmetic, `Math.sqrt`, `floor`, `ceil`, `round`, `trunc` and the conversions are exact in IEEE and stay allowed. The same constant gives byte-identical C on every run, as section 12 asks.
10. **Tooling.** `narrac check`, `build`, `emit` and the language service evaluate every constant that calls an `@const` function, since a failed evaluation is a compile error. Results are kept per constant for one run. Caching across runs waits for interface files (section 12); an exported `@const` function's body will then go into the interface file.

- **Reason.** SPEC sections 10 and 12 already promise `@const` functions. Tables computed from a rule (CRC, lookup tables, keyword maps) are short to write as code and long to write as literals, and computing them in the compiler costs nothing at program start.
- **Cost.** A second semantics for the language subset in item 3, kept equal to the emitted C by the run-twice test. About 1500 to 2000 lines in `check/const/eval.nra` and the writer, plus one case per supported std row. Compile time grows with the work a constant asks for, up to the budget. Every float program loses FMA contraction, which can make float-heavy code slightly slower and changes the last bit of some results.
- **Rejected: compiling and running C.** `narrac check` and the language service would need `cc` and a link per evaluation (0.04 s for an empty C file, 0.42 s for a program with a 256-entry table), it runs host code when building for another target, and it makes the compiler depend on running what it builds.
- **Rejected: inferring purity from D58 effects.** See item 2.
- **Rejected: arrow functions and function values in the first build.** The evaluator would need closure values and captured places; no table sample needs them. They can come later without changing the rules above.
- **Rejected: forbidding floats in `@const` instead of the pragma.** Float tables built from arithmetic and `Math.sqrt` (gamma curves, fixed-point scales) are a common use, and the pragma also makes run-time float results the same at every optimization level.

Built in batch-11 (node const-functions) for the std modules string, array, map, int, float and range; the rest of the item 3 list is node const-functions-std. Limits as built, per constant: 10 million steps (E1054), where a std string, array or map call also costs one step per 8 bytes or elements it scans; 64 MiB of values (E1055), where `copy(...)` and storing a value read from a place charge the outer level again (`16 + 8 * length` for an array) for the copy its first write can make; 1000 nested calls (E1056), with a self-call in tail position run as a loop; a nesting depth of 5000 calls, blocks, loops and expressions under way (E1056), which keeps the evaluator near half of an 8 MiB stack on Linux, where gcc frames are larger (10000 overflowed there at about 9100 levels, found by the end-of-batch Linux check); and a result value depth of 1000 (E1056). An f32 literal is refused (E1052) when its f64 read is inexact and lands halfway between two f32 values. `check`, `build` and `emit` compute constants after the shared-write check; the language service still computes them before it. Arrays of strings are written one store per element.

## D106. Constraints and implement blocks on generic types

Decision (node generic-implement, 2026-11-12). SPEC section "Traits" lets any type implement a trait, and "Generics" lets a type parameter require traits; the compiler built both for functions and non-generic types only (E0021 and E0514, now removed).

1. **Constraints on struct and enum type parameters.** `struct Labeled<T: Show>` and `enum Tree<T: Ordered>` keep their bounds in the AST (`StructDecl.bounds`, `EnumDecl.bounds`) and in `Checker.bounds` for the type's parameters, as a function's do. Field types, implement blocks and derives see them. Each written use of the type with arguments (a type, a struct literal, an enum constructor, which also covers inferred instances) is checked once every module is declared: a failure is E1020. A type alias takes no constraints; `type P<T: Show> = ...` is the parser's ordinary `expected ">"` error.
2. **Bounds are not implied.** A type argument that is a type parameter needs the constraint declared on its own parameter: `function first<T>(pair: Pair<T>)` with `struct Pair<T: Show>` is E1020 with the hint `declare it as <T: Show>`. This matches the explicit style of the rest of the language and keeps `typeImplements` on a type parameter a plain lookup.
3. **Head syntax.** `implement Show for Pair<T>` writes the declaration's own parameter names, in order. A concrete type (`Pair<int>`), a missing list, the wrong count or another name is E1021. It keeps one name per parameter across the declaration and its blocks and rules out specialization.
   - Rejected: Rust's `impl<T>` binder (new syntax). Fresh names mapped by position (two names for one parameter).
4. **Where bounds come from.** Only the type declaration. An implement block adds no bounds of its own, so there are no conditional implementations (`Show` for `Pair<T>` only when `T: Show`). A type that wants `Show` for every instance declares `struct Pair<T: Show>`. Conditional implementations can come later on top of this.
5. **How it is built.** The block is recorded on the generic type, so every instance implements the trait. Each member is also a generic function with the type's parameters and bounds, under a hidden name, so its body is checked once with the parameters open and once per instance, and emitted per instance. A trait call on an instance, direct or through a bound, calls the member's instance. Every concrete instance of the type gets the members' instances, so `==`, map keys, derived `Ordered` and `Show` of an enclosing type call the user's functions. `findImplementation(checker, type, traitIndex, name)` in `selfhost/src/implementations.nra` returns the implementing `ProgramFunc` (a block function or a member instance); the Dynamic tables (D95) build on it.

Built (generic-implement).

## D108. Traits on distinct types

Decision (node distinct-traits, 2026-11-12). A distinct type lists traits like a struct or an enum. A listed trait needs an `implement` block in the declaring module or a `derives` entry; a derived trait uses the base type's implementation, because the C type is the same.

1. **Where the lists go.** After the base: `distinct type UserId = int implements Label derives Show`. It reads left to right like a struct head, the base stays next to `=` as in a type alias, and `implements` is a keyword, so a generic base such as `Array<int>` ends without ambiguity.
   - Rejected: `distinct type UserId implements Label = int`, which splits the name from its base.
2. **`==` and map keys stay.** SPEC gives every type without a function inside an automatic `Equatable`, and D62 kept `==` and map keys for distinct types. SPEC now says that arithmetic, bit operators and `<` do not carry over, which is all the old line meant.
   - Rejected: removing `==` and map keys from distinct types, which makes ids such as `UserId` hard to use.
3. **What a derived `Show` prints.** The base's text: `Show.show(UserId.from(7))` is `7`, and a distinct `string` is quoted. A distinct type has no fields, so there is no `UserId(7)` form to show.
   - Rejected: `UserId(7)`, which reads like an enum constructor that does not exist.
4. **`derives Shape` on an opaque distinct type** is allowed, as on an opaque struct: the declaring module chose it. `Shape.fromValue` then builds values outside the module.
5. **A derive needs the base to implement the trait.** Otherwise E1012 at the entry. The derivable traits stay Equatable, Hashable, Ordered, Show and Shape (E0503 for others).
6. **An own `implement` block wins.** A direct call and a generic instance `<T: Show>` with `T = UserId` run the user's function, not the base's: the emitter strips a distinct type to its base only when the type has no block of its own for the operation. An `implement Equatable` or `implement Hashable` block for a distinct type is E1014: `==` and map keys compare and hash the base value (D62), so the block would never run. (On a struct, `==` and map keys do call the user block.)
7. **How `derives Shape` is built.** The loader writes the two functions (`check/traits/derive-shape.nra`) through the base's `Shape`; the unwrap call inside them uses the hidden name `__unwrap`, since the usual name (`toInt`, `toString`) depends on the resolved base. The checker accepts `__unwrap` only inside the generated `__shapeToValue_*` functions; anywhere else it is E0322 like any unknown function.

Built (distinct-traits).

## D109. How async is built: task frames, one loop per thread, codes E1100-E1199

Status: Approved by the maintainer, 2026-11-13. Spike async-design, 2026-11-13. It settles how the compiler and runtime build D93 and the async exit of D95, and it replaces the D17 text of SPEC section 8. Nothing here changes what D93 lets a program do, except where an item says "amends".

Amended 2026-11-13 (maintainer): idle rule.

Amended 2026-11-13 (maintainer): cancel passes down the await chain.

Amended 2026-11-14 (maintainer approved): exit stops a task that ignores its cancel. Node stream-exit.

1. **Body transform: the generator state machine, with a task header.** An async function, an `async` arrow and an `async { ... }` block compile to a frame struct and a resume function, as a `function*` does (section 11). Every local, temporary and loop counter is a frame field, and each `await` that has to wait is a state.
   - **Shared with generators** (`emit/generators.nra` and `emit/state.nra`): the frame-field path of `declareVariable`, `recordLive` (what is live at a state), `emitStateSwitch(emitter, false)` (the drop function), `unwindAll` before the end state, and the `inGenerator` flag that keeps body values out of C locals. They become exported, and the flag is renamed `inFrame` so both bodies set it.
   - **New** (`emit/async/tasks.nra`): a frame `A...` whose first field is the task header `narra_task` and whose second is `value`, the result slot of type `T`; a resume function `a...(narra_task* t)` that returns when the task waits or finishes; `await` (below); `return value`, which stores the value, unwinds, sets the finished state and calls `narra_task_finish`; and the creation function, which allocates the frame, stores and retains the parameters (or the captures of an arrow or block), then runs the body until it first waits, as a TypeScript async function does. There is no clone function: copies of a handle share the frame, so a task frame is never copied.
   - **`await handle`.** When the handle has finished, the value is read at once with no suspension. Otherwise the task registers on the handle (`narra_task_wait`), records its state and returns to the loop; it resumes when the handle finishes and then reads the value. The task takes its own reference to the value, so awaiting the same handle twice gives the same value twice.
   - **`await` may stand in any expression position of an async body** (maintainer, 2026-11-13): `g(await f())`, `if (await ready())`, `await a + await b`, a template, a struct literal, a block expression. The emitter keeps TypeScript's left-to-right order by spilling: in an expression that holds an `await`, each operand evaluated before it (the receiver and earlier arguments of a call, the left operand of a binary operator, earlier elements and fields of a literal) is stored in a frame temporary instead of a C scratch local, so it survives the suspension and the drop function releases it if the task is dropped there. `recordLive` lists those temporaries at the state. `&&`, `||`, conditional expressions (`c ? a : b`) and `if` values with an `await` in a branch that may not run become branches over a frame temporary, so the `await` runs only when its branch does. A `mutable` argument's place is taken as a pointer after the last `await` among the call's arguments, from index values spilled in order, since the pointer cannot be held across a suspension. Expressions without `await` emit as before, so generator and non-async code is unchanged.
   - **Rejected: a separate stack per task (stackful coroutines).** It needs a stack allocator and assembly or `ucontext`, which is deprecated on macOS, and it gives each task a fixed stack size.
   - **Rejected: the generator header and resume signature** (`bool (narra_gen*, void*)`). A task needs the loop link, the result slot and the waiter list, which a generator lacks; one more header type costs less than optional fields on every generator.

2. **Handle layout: the task frame is the handle.** `Async<T>` compiles to `narra_task*` for every `T`. The header holds a reference count, the state (running, waiting, done), a cancelled flag, the resume and drop functions, the tasks waiting on it, the `then` callbacks and a link for the ready queue. The value slot follows the header in the frame.
   - **Who holds a reference.** Each copy of the handle, each task in its waiter list, and the loop until the task finishes. A task nobody holds (after `Async.detach`) still runs to its end, and a waiting task cannot be freed while it is in a list.
   - **Finishing.** The body releases its locals when it returns, as a generator does, so a finished frame holds only the header and the value. `narra_task_finish` moves the waiters to the ready queue, runs the `then` callbacks unless the task was cancelled, drops the callbacks and drops the loop's reference. Releasing the last handle of a finished task frees the value and the frame.
   - **Dropping an unfinished frame** (only at exit, item 6) releases what is live at its state through the drop function and frees the frame.
   - Handles use plain reference counts and no copy-check hooks: nothing writes through a handle.
   - **Rejected: a handle object apart from the frame.** A second allocation per call would let a finished task free its frame early, but the body has already released every local by then; only the frame's own bytes stay.

3. **Where it lives.** `Async<T>` is a builtin type, `Type.TAsync(value: Type)`, beside `Type.TGenerator`. `Async` is a builtin type name like `Generator` and `Dynamic` (`check/types/resolve.nra`): it needs no import, and a type the module declares named `Async` hides it. Builtin names are not scope types, so `import * as Async from "std/async"` is not E0421. `std/async` is a source module (`std/src/async.nra`) over the primitives of a builtin module `std/internal/async`, whose rows are in `std/modules/async.nra`, registered from `std/registry/library.nra`.
   - **Runtime sources,** one per part, each generated into its own module by the existing `std_NAME.c` rule of the generated suite: `selfhost/runtime/std_async.c` (tasks and handles, `runtime/std/async.nra`, created by async-core), `std_async_loop.c` (the loop, `runtime/std/async-loop.nra`, created by async-core as a ready queue, then owned by event-loop) and `std_async_io.c` (sockets and files, `runtime/std/async-io.nra`, std-async-io). In `runtime/text.nra`, `runtimeFor("std/internal/async")` returns the task text and the loop text together, and `runtimeFor("std/internal/asyncio")` returns the I/O text. `runtime/core.nra` and `runtime.h` get nothing.
   - **Inclusion.** The checker adds `std/internal/async` to the used modules when it checks an async body, an `await` or a type that holds `Async<T>`. The emitter notes the helper when it emits a task frame, an `await` or an async entry. A program without async emits the same C as before.
   - **Reason for a builtin type.** The type comes from syntax, not from a std call: the checker gives an async function the result `Async<T>`, checks `await` operands and the unused-handle rule, and the emitter needs the C type of the result slot at each `await`. A source struct like `Cell` (D90) would need all of these special cases and also a typed primitive for the slot. Cost: a case in the switches that name `Type.TGenerator`, about 20 files.
   - **Amends the batch-12 brief:** the names `async.c`, `async_loop.c`, `async_io.c` and `runtimeasync.nra` become the `std_` names above, since the generated suite makes no case for the others.

4. **Where `await` is allowed.** In the body of an async function, an `async` arrow or an `async { ... }` block, in any expression position, including the block statements and block expressions nested in that body (item 1). Anywhere else it is E1100, and the message names the place: outside an async body, in a `function*` body, and in an arrow function that is not `async` (also inside an async body, since the arrow is a body of its own). `await` on a value that is not an `Async<T>` is E1102.
   - `async` and `await` become keywords. No source in `selfhost/`, `std/` or `testdata/` uses either as a name. `async` must be followed by `function`, an arrow function or `{` (E1108). `async function*` is E1107: async generators are their own node (D95). A nested `async function` stays E0930.
   - An async function's declared result is `T` (D93): `async function load(id: int): User` has the type `(id: int) => Async<User>`, and its `return` gives a `User`. A missing return is E0969 as for any function. `yield` in an async body is E0291.
   - `Async` with a number of type arguments other than one is E1109.
   - An `async { ... }` block follows the rules of a block expression (section 2): its value comes from `return`, which ends the block and not the enclosing function.

5. **Unused handle.** An `Async<T>` counts as used when it is awaited, assigned to a named `const` or `let` (the unused-local rule of section 2 then covers the name), passed as an argument (`Async.detach`, `Async.then` and `Async.cancel` included), returned, or stored in a field, an element, a tuple or a constructor. The rest is E1103: an expression statement whose value is an `Async<T>` (a call without `await`, an `async { ... }` alone), and `const _ =` or `let _ =` of one. The hint names `await` and `Async.detach`. Unlike an unchecked `Result` (E0229), `const _ =` does not discard a handle: the task keeps running, and D93 makes letting it run an explicit call.
   - **Rejected: a warning.** D93 makes it an error.

6. **Entry function.** The entry may be `export async function run(args: Array<string>): int`; this amends section 15, which says the entry is not `async`. `main` sets up the loop, calls the entry (which runs until it first waits) and runs the loop until the entry's handle is done; the exit code is its value. A plain entry runs the same way, and the `int` it returns is the code.
   - **Exit (D95).** Once the entry has finished, every task that has not is cancelled (item 8). The loop wakes each waiting task with `Err(AsyncError.Cancelled)` and runs ready tasks until none is ready. A cancelled task's next suspending call returns `Err(AsyncError.Cancelled)` at once, so a body that checks its results ends. Then the loop drops its reference to each task still unfinished (one that waits on a handle that cannot finish), which frees the frame through the drop function. The entry's code stands whatever the other tasks do (the open point of D93).
   - **Amended 2026-11-14 (maintainer approved): a task that ignores its cancel.** At exit each running task is cancelled as before: the wait it is suspended in returns `Err(AsyncError.Cancelled)`. The task's code then runs up to its next suspending call (`sleep`, a descriptor wait, `Async.idle`, a wait in `std/async/net`), and that call drops the task: its frame releases its locals and is not resumed. Cleanup code without a suspending call still runs, so a body that checks its results ends as before; cleanup that awaits is dropped at that await. A stream body or a manual `Async.next` loop that ignores `Err(Cancelled)` no longer keeps the process alive. `Async.idle` counts as a suspending call. A task cancelled before its first run is dropped at its first suspending call without seeing `Err(Cancelled)`. A loop that never suspends (including one that reads an async generator that never awaits) is a plain infinite loop, as in synchronous code. This replaces "every later suspending call returns Err at once" for the exit. Reason: D109 item 6 only promised an end to a body that checks its results, and an ignoring loop hung the process after the entry returned.
   - **No work left before the entry finishes.** When nothing is ready, no timer is set and no I/O is registered, but the entry's handle is not done, every task waits on another task. The program then stops with the message `async: every task waits on another task` and exit code 101, as a panic does. This needs a cycle of awaits, such as a task that awaits its own handle through a `Cell`. It is one more runtime stop beside the list of D92; the other choice is a hang.
   - The entry still has every effect.

7. **Loop and I/O.** One loop per thread: a `_Thread_local` struct in `std_async_loop.c`, so that threads (parked) each get one later. Each turn runs the ready queue in order until it is empty, then waits in the poller until the nearest timer deadline: `kqueue` under `__APPLE__`, `epoll` under `__linux__`, and a C `#error` on any other target. Timers are a binary min-heap ordered by deadline, then by creation order, so equal deadlines fire in the order they were set. There is no wasm32-wasi or Windows target today; when cross-targets adds one, async there is a compile error until it has a poller.
   - **`Async.idle()`** finishes when the loop has nothing ready and no timer or I/O wait pending, counting tasks started while it waits. Several idle callers finish one at a time, oldest first, so work started after an older one finishes holds the later ones. A task stuck in a cycle of awaits does not hold it, since it can never finish. A cancel wakes a task waiting in its own idle, and idle in a cancelled task finishes at once; it is not otherwise a cancel point.
   - **Sleep lives in `std/async/time`:** `sleep(duration: Duration): Result<Duration, AsyncError>`, with `Duration` from `std/time`, the name and argument of `Time.sleep`. Ok holds the time actually slept. This replaces the D17 `Async.sleep(milliseconds)`, so `std/async` keeps only the handle functions and `idle`.
   - **Blocking std calls in async code** (`std/fs`, `Time.sleep`, `Process.run`) are allowed and block the whole loop. They are not errors: a body may need them, and the effect system does not tell blocking `io` from suspending `io`.
   - **Files in the first build** (`std/async/file`): the call does the blocking read or write, then gives the other ready tasks one turn before it returns. kqueue and epoll do not wait on regular files. A worker thread can come later without changing the functions.
   - **Amended 2026-11-20 (D125):** `std/async/time`, `std/async/file` and `std/async/net` are gone. `Time.sleep` in `std/time` is the async sleep above, files are `std/fs` only, and sockets are `std/net`.

8. **Cancel.** `Async.cancel(handle)` sets the cancelled flag and drops the `then` callbacks; on a finished handle it does nothing. If the task waits on a timer or on I/O, the loop removes the wait and resumes it with `Err(AsyncError.Cancelled)`. If it is ready or running, its next suspending std call returns `Err(AsyncError.Cancelled)` without doing the work. A cancel passes down the await chain (amended 2026-11-13): when the cancelled task waits on another task's handle and is the only task waiting on it, that task is cancelled too, and so on down the chain, so the innermost wait (timer, I/O or `Async.idle`) returns `Err(AsyncError.Cancelled)`. A handle that other tasks also await, that has `then` callbacks, or that an unfinished `Async.all` or `Async.race` was given (they count as observers), is not cancelled. The task of `Async.all` stops the walk, as the winner task of `Async.race` does, so neither cancels the handles it was given. Detached tasks, and tasks the cancelled task started but does not await, keep running. A task cancelled while it runs passes the cancel when it next suspends on an `await`. `await` on a cancelled handle waits for the body to return and gives its `T`; `Async.peek` gives `None` from the cancel on.
   - **Error type.** `std/async` exports `enum AsyncError { Cancelled, Failed(message: string) }`. Every suspending function of `std/async/net`, `std/async/file` and `std/async/time` returns `Result<T, AsyncError>`, so the unchecked-result rule (E0229) makes each body look at a cancel. `Failed` holds the operating system's message, as the `string` errors of `std/fs` do.
   - **Sockets are counted handles.** `Listener` and `Connection` are opaque structs of `std/async/net` over a builtin `Handle` type of `std/internal/asyncio`, whose last release closes the descriptor (section 6). Functions take a handle by value, not as `mutable`: `Net.read(connection, 4096)`. `host` is a numeric address (no name lookup in the first build). `Net.listen(host, 0)` with `Net.localPort(listener)` lets a test take a free port.

9. **Effects and copies.**
   - **Effects** are charged where the handle is made (D93). A call of an async function charges its effects plus `alloc` for the frame, and an `async { ... }` block or a call of an `async` arrow charges the body's effects plus `alloc`. `await` charges nothing. The type of an `async` arrow is `(x: int) => Async<T> uses E`, where `E` is the body's effects. `Async<T>` itself carries no effects, unlike `Generator<T>`, because its body has already started.
   - **Parameters** are retained into the frame, and a parameter passed by pointer is copied into it (`f->name = *name`), as for generators. A `mutable` parameter on an async function or arrow is E1104: the task outlives the call, so it cannot keep a pointer into the caller.
   - **Captures.** An `async` arrow or block captures like an escaping closure wherever it is written, also as the argument of a non-escaping parameter (`Arrays.map(items, async (item) => ...)`): the frame gets each captured value at creation. Capturing a `let` or a `mutable` parameter is E1110, with the hint to keep the state in a `Cell` (D90). An `async { ... }` block that returns a value sharing a captured one is E0976, as for an arrow function, with `copy(...)` as the fix.
   - **Shared writes (D94, D104).** The shared-write check treats a handle as holding every argument and capture of its task, as a result with `from` holds the parameter it names. While the local that holds the handle is live, a write to a place passed to the task is E0978, with the `copy(...)` fix at the argument. A direct `await f(items)` holds nothing of the handle after its statement, since the task has returned. After the handle's last use (passed to `Async.detach`, stored or returned), a task still running holds the value with no local to show it, and a later write copies; the debug copy check (`NARRA_CHECK_COPIES`) reports it. This is a documented gap of the same kind as D104 item 2.
   - **The returned value (`from`).** An async function follows the `from` rules of a plain function for the value it returns: a body that returns a parameter, or a value that shares one, names it with `from` after the result type (`async function keep(items: Array<int>): Array<int> from items`), and leaving it out is the same error as for a plain function. An `async` arrow follows the rules of a plain arrow the same way (`async (xs: Array<int>): Array<int> from xs => xs`). `await f(x)` of an async function or arrow with `from x`, called by name or through a function value, shares `x` as a plain call with that marker does, so a later write to the value while `x` is still used is E0978, with `copy(...)` as the fix. Only the awaited value counts: the handle itself still holds every argument, as above. Known gap: `from` is not followed through a stored handle, so after `const h = keep(items)` a write to the value of `await h` is not E0978, and the debug copy check reports the hidden copy.
   - `for (mutable item of items)` in an async body is E1105 (D85 rule 6).
   - `==`, `!=` and map keys on an `Async<T>` are E1106: a handle is an identity type (D80), and like `Cell` (D90) it gets no automatic Equatable or Hashable. A `Cell` or an `Async` must not reach another thread; the threads node rejects both.

10. **Debug checks.** At exit `main` drains and drops the unfinished tasks (item 6), then closes the poller descriptor, before `narra_consts_release`, the copy report and `narra_report_leaks`. A task cancelled at exit is therefore not a leak: AddressSanitizer and the leak check see every frame freed. A cycle through handles can still leak (a task whose frame holds a handle to a task that awaits it, or a handle in a `Cell` that its own task holds), and the leak check reports it with exit code 102, as D80 says. Under `NARRA_CHECK_LEAKS` an open socket counts as a live allocation until its handle is released. Async samples await or idle their tasks; one sample checks that tasks cancelled at exit leak nothing.

11. **Codes.** E1100-E1199 is the concurrency range (header of `diagnostics.nra`). Each node appends its rows inside its own block:
   - **async-core, E1100-E1129:** E1100 `await` outside an async body; E1101 left free (it was the statement-position limit the maintainer dropped; a code is never reused for another meaning); E1102 `await` on a value that is not an `Async<T>`; E1103 an unused `Async<T>`; E1104 a `mutable` parameter on an async function or arrow; E1105 `for (mutable ...)` in an async body; E1106 `==`, `!=` or a map key on an `Async<T>`; E1107 `async function*`; E1108 `async` not followed by `function`, an arrow function or `{`; E1109 the wrong number of type arguments for `Async`; E1110 an `async` arrow or block that captures a `let` or a `mutable` parameter; E1111 a function-type parameter of an async function that is not `escaping` (the task outlives the call).
   - **event-loop, E1130-E1149:** none expected; `Async.idle` and `std/async/time` are ordinary calls.
   - **async-api, E1150-E1169:** E1150 a type parameter inferred as void that stands for a value: outside `Async<T>` and the parameters of a function type, for example `Async.peek`, `Async.all` or `Async.race` on an `Async<void>`. Any other misuse of `then`, `detach`, `peek`, `cancel`, `all` or `race` is an ordinary type error.
   - **std-async-io, E1170-E1189:** none expected; a closed handle is a runtime `Err`.
   - **E1190-E1199** stay free for threads and channels (a `Cell` or an `Async` sent to a thread).

- **The `std/async` functions (async-api).** `then(handle, escaping callback)` charges the callback's effects at the call; `detach(handle)` releases the handle; `peek(handle): Option<T>`; `cancel(handle)`; `all(handles: Array<Async<T>>): Async<Array<T>>` gives the values in order; `race(handles: Array<Async<T>>): Async<Option<T>>` gives the first value and `None` for an empty array, which could otherwise never finish. Neither `all` nor `race` cancels the handles it was given.
- **`then` queuing.** A callback registered on a pending handle runs when the task finishes, in registration order. A callback registered on a finished handle runs on the next loop turn, not inside the `then` call, as in TypeScript. On a cancelled handle it is dropped.
- **`Async<void>` (async-api ruling, 2026-11-13).** Inference binds a type parameter to `void` when it is the value of an `Async<T>` and the argument is an `Async<void>`; elsewhere `void` binds nothing. A function-type parameter whose type is `void` takes no argument, so the `then` callback of an `Async<void>` is `() => void`: `Async.then(work(), () => ...)`. `detach`, `then` and `cancel` take an `Async<void>`. `peek`, `all` and `race` on one are E1150, since their results would be `Option<void>` and `Array<void>`, which are not types: await the handles one by one, or give the task a value.
- **Reason.** Each part reuses something the compiler already has: the generator frame, the runtime text per module, the builtin type names, the unused-local rule and the shared-write check. Programs without async are not touched.
- **Rejected: the loop in std source.** The ready queue, the poller and the timer heap call kqueue and epoll; in Narra they would need `unsafe` code and `Ptr` in every async program.
- **Cost.** About 2500 lines over the four nodes (estimate): parser, checker and emitter cases for one type and three syntax forms, about 600 lines of C runtime, and four std modules. Spilling the operands before a nested `await` adds frame fields to async frames. A file call blocks the loop while it runs. A cycle of awaits stops the program with exit code 101.

## D110. Async generators: `async function*`, `AsyncGenerator<T>`, `Async.next` and `for await`

Approved by the maintainer, 2026-11-13, with every recommendation of the spike (spike async-generators-design, 2026-11-13). Built by nodes async-generators, 2026-11-13, and for-await, 2026-11-14. Answers the D95 "Async exit" bullet. Builds on D109 and D19, amends D31.

1. **Type and protocol.** `async function* lines(connection: Connection): AsyncGenerator<string> uses io, alloc` declares an async generator. `AsyncGenerator<T>` is a builtin type name like `Generator` and `Async` (no import; a module type of that name hides it), with one type argument and the effects of the body on the type, as D78 gives `Generator<T>`. One step by hand is `Async.next(stream): Async<Option<T>>` in `std/async`: `Some(value)` for each yield, `None` once the body has ended. `for await` (item 2) is built on the same step.
   - **Reason for a handle per step.** The body awaits, so a step cannot give its value at once. A step that is an ordinary `Async<Option<T>>` works with everything D109 has: `await`, `Async.race` against a `sleep` for a timeout, `Async.then`, `Async.peek`, the unused-handle rule (E1103) and the cancel walk.
   - **Identity, not a value.** Copies of an `AsyncGenerator<T>` share one stream and one position, as copies of an `Async<T>` share one task (D80). A shared `Generator<T>` is copied before it resumes (section 8), but an async generator frame cannot be cloned while it waits: it sits in a waiter list or on a timer. So `for await` reads the shared stream, not a copy, and `==`, `!=` and map keys on one are E1106, as for a handle.
   - **Lazy start.** The call allocates the frame, stores the arguments and runs nothing of the body, as a `function*` call does and unlike an async function call (D93). A stream nobody reads does no work.
   - **Rejected: a step that is a suspension inside `for await` only, with no handle.** It saves one allocation per value, but a step could not be raced against a timeout, which network reads need, and reading by hand would need a second protocol.
   - **Rejected: a `Stream<T>` trait or a `next()` method.** Narra has no methods or hidden calls (D12, D93 "No `Thenable` trait"); `for await` runs only compiler code.

2. **Where `for await` is allowed.** `for await (const chunk of stream) { ... }` is a statement of an async body: an async function, an async arrow, an `async { ... }` block and an async generator. Elsewhere it is E1122, and the message names the place as E1100 does (outside an async body, in a `function*` that is not async, in an arrow that is not async). The source must be an `AsyncGenerator<T>`; anything else is E1123. A `Generator<T>` is E1123 with the hint `for (const x of g)`, which already works in an async body, and an `Array<Async<T>>` is E1123 with the hint to loop with `for ... of` and `await` each handle. `for (const x of stream)` over an `AsyncGenerator<T>` is E1124 with the hint `for await`. Labels, `break`, `continue`, `return` and the destructuring heads of `for ... of` work as there. Amends D31: an async iterator is an `AsyncGenerator<T>`.
   - **Rejected: TypeScript's wider `for await`,** which also takes a sync iterable and an array of promises. Each is a second meaning for one loop, and the plain loop covers both in an async body.

3. **`yield` and `await` in one body.** An async generator body follows the rules of both bodies. `await` stands in any expression position (D109 item 1, with the same spilling), `yield value` is a statement as in a `function*` (section 8), and `yield await f()` works. `return` takes no value (E0292). `const input = yield value` is E1115: there is no async coroutine. `yield* other` takes another `AsyncGenerator<T>` with the same `T` and passes on each of its values, one per step of the outer stream; any other operand is E1116, with the hint `for (const x of g) { yield x }` for a `Generator<T>`. `yield` in a plain async function stays E0291, and `await` in a `function*` that is not async stays E1100.
   - **Declarations.** The result of `async function*` must be written `AsyncGenerator<T>` (E1112). `AsyncGenerator<T>` as the declared result of a `function*` that is not async is E1113, with the hint `async function*`. A plain or async function may return a stream it got elsewhere (`return Net.chunks(connection, 4096)`). `AsyncGenerator` with a number of type arguments other than one is E1114. A `mutable` parameter is E1104 and a function-type parameter that is not `escaping` is E1111, since the stream outlives the call. There is no arrow and no block form (D88 stands).

4. **Cancel, `break` and what is released.**
   - **Frame.** An async generator compiles to a task frame (D109 item 1: header `narra_task`, resume and release functions, `recordLive` per state) with two more parts: a FIFO of pending steps and a step creation function, which allocates a step `{ narra_task h; Option<T> value; }` for the element's C type. A `yield` stores `Some(value)` in the first pending step, finishes that step (which wakes its awaiter), records its state and returns. The end of the body finishes every pending step with `None`. `Async.next` on a finished stream gives a step already finished with `None`.
   - **References.** Each copy of the stream, each pending step, and the loop while the body runs or waits. A stream parked at a `yield` with no pending step is out of the loop's list of live tasks, so dropping its last copy frees it at once.
   - **Early `break`, `return` or a labeled `break` out of `for await`.** The loop releases its reference to the stream. If that was the last one, the frame is freed through its release function, which releases what is live at the `yield` it is parked at (a `Connection` closes when its last copy goes). There is no `finally` and no `return()` call: release is the cleanup, as for a `Generator<T>`. A stream that another copy holds keeps its position.
   - **Cancel.** `Async.cancel(step)`, or a cancel of the task that awaits a step, passes down the await chain (D109 item 8): a pending step forwards the cancel to the stream, and the stream is cancelled when that step is its only pending step and has no `then` callbacks or `Async.all` observer. The stream's innermost wait then returns `Err(AsyncError.Cancelled)`, and so does every later suspending std call of the body, which ends as any body that checks its results does; later steps then give `None`. A step that is not the only pending one does not cancel the stream. A step nobody awaits any longer still runs the stream to its next `yield` and keeps that value; the value is lost when the step is dropped, as in TypeScript.
   - **Exit.** A stream running a step is a live task and is cancelled at exit like any other (D109 item 6). A parked stream is freed when its last holder is, so the leak check sees no frame left.
   - **Rejected: `Async.cancel(stream)`.** Cancelling the step covers it, and stopping the reads (`break`) frees the stream.

5. **Backpressure.** The body runs only while a step is pending. A step resumes it until its next `yield`, its end or its next wait, inline in the caller of `Async.next`, as an async call runs until its first wait; a stream whose values are ready gives them without a loop turn. After a `yield` with more steps pending, the stream queues itself on the ready queue to serve the next one, so a `yield` is a point where other tasks run. Steps are served in the order `Async.next` was called, and there is no buffer. A consumer that wants one value ahead keeps the next step's handle while it works on the current value (`const ahead = Async.next(stream)`).
   - **Rejected: an eager stream that runs ahead into a buffer.** The buffer size would be a hidden setting, and a stream nobody reads would still do I/O. A buffer between tasks is a channel, which the threads node designs.

6. **Effects, contracts and D85.**
   - **Effects.** As for generators (D78): an exported async generator writes its effects on the result, `AsyncGenerator<string> uses io, alloc`; a private one has them inferred. `Async.next` and `for await` charge the type's effects plus `alloc` for the step, and the call that makes the stream charges `alloc`.
   - **`ensures`** holds for each yielded value (D95), proven at each `yield` as in a `function*`, and `for await (const n of g())` gives the binding the facts `for (const n of g())` gives over a generator with `ensures`. `yield*` over a stream with `ensures` is the existing generator error: its values are not proven.
   - **D85.** `for await (mutable chunk of stream)` is E1105: a `for await` stands in an async body, and the source is not an array either. `for (mutable item of items)` in an async generator body is E1105 alone, not also E0957.
   - **Shared writes (D94).** A stream holds its arguments as a task handle does (D109 item 9): while a local holds the stream, a write to a place passed to it is E0978, with `copy(...)` at the argument as the fix.
   - **Threads.** An `AsyncGenerator<T>` must not reach another thread; the threads node rejects it with the `Async` and `Cell` cases.

7. **Stream functions.** `std/async/net` gets one function in the build: `Net.chunks(connection, maxBytes): AsyncGenerator<Result<bytes, AsyncError>> uses io, alloc`, an `async function*` in `std/src/async__net.nra` over `Net.read`. It yields `Ok(chunk)` for each non-empty read, ends at the end of the stream, and on an error yields one `Err` and ends, so a reader can tell the end from a failure. `File.lines` waits: `std/async/file` reads a whole file in one blocking call (D109 item 7), so a line stream adds no waiting point until a worker thread exists. `debounce`, `throttle` and `merge` stay in the inbox: each needs timers and a second task per stream, and `merge` needs a choice between fairness and order.

- **Codes.** E1112-E1129, inside the async-core block of D109 item 11. Node async-generators: E1112 the result of `async function*` is not `AsyncGenerator<T>`; E1113 `AsyncGenerator<T>` as the result of a `function*` that is not async; E1114 the wrong number of type arguments for `AsyncGenerator`; E1115 `const x = yield value` in an async generator; E1116 a `yield*` operand that is not an `AsyncGenerator<T>` of the same `T`. Node for-await: E1122 `for await` outside an async body; E1123 a `for await` source that is not an `AsyncGenerator<T>`; E1124 `for ... of` over an `AsyncGenerator<T>`. E1117-E1121 and E1125-E1129 stay free. E1107 is retired (its row says so, as E0022's does): `async function*` is valid now, and a code is never reused.
- **Reason.** Each part reuses what D109 built: the task frame, the await chain, the cancel walk and the `Async<T>` handle. Only the step FIFO and the step creation function are new in the runtime.
- **Cost.** One allocation per value: a step is the 128-byte `narra_task` header plus the `Option<T>` slot (sizeof measured with `cc` on macOS arm64). A new type variant `Type.TAsyncGenerator` with a case beside `Type.TGenerator` (58 matches in 22 files). A field on `ForStmt` for `await` (32 patterns in 22 files). About 1200 lines over two nodes (estimate): runtime 150, emitter 300, checker 400, parser, fmt and dumps 150, std 50, plus tests.
- **Rejected: no async generators** (the current E1107). HTTP bodies and line protocols would be callbacks, or an `Async<Array<T>>` that holds the whole body in memory.
## D111. How threads are built: Sendable, tagged counts in a thread mode, per-thread heaps, codes E1190-E1199 and E1400-E1419

Status: Approved by the maintainer, 2026-11-13, with every recommendation of the spike. Built by nodes threads-process, 2026-11-13, and threads, threads-check, threads-channels and threads-shared, 2026-11-14. Spike threads-design, 2026-11-13. It settles how the build nodes make SPEC section 8 "Threads", "Channels" and "Shared state" work on today's runtime, and it amends SPEC section 6 "Values across threads". Measurements are in `roadmaps/selfhost/nodes/threads-design/log.md`.

1. **Which values cross a thread: an automatic trait `Sendable`.** The compiler implements `Sendable` for every type that holds none of these, at any depth: a function type, `Dynamic<Trait>`, `Ptr<T>`, `Cell<T>`, `Async<T>`, `Generator<T>`, `Coroutine<In, Out>`, `Scope`, `Thread<T>`, and the socket handles of `std/async/net` (the builtin `Handle`). It is built like the automatic `Equatable` and `Hashable` (SPEC section 4): structs, enums, tuples, distinct types and the generic containers (`Array`, `Map`, `FixedArray`, `Box`, `Option`, `Result`) are `Sendable` when their parts are. `Shared<T>`, `Sender<T>`, `Receiver<T>` and `Atomic<T>` are `Sendable`; their own type argument must be.
   - **Where the checker asks for it:** each capture of a thread function, the result type of a thread function, and the type argument of `Channel.create`, `Shared.create` and `Atomic.create`. A failure is E1190; the message names the type and the part that is not `Sendable` (for example `Cell<int>` in field `counter`), and the hint for a `Cell` names `Shared`.
   - **Generic code** states it: `<T: Sendable>`. Writing `implement Sendable` is E1194: the trait is only automatic.
   - **Thread functions.** The function passed to `Thread.start` or `Parallel.map` must be an arrow function written at the call or the name of a top-level function (E1193), so the checker can see its captures. It may not be `async` (E1192, SPEC section 8). **Amended 2026-11-20 (D125 item 6):** `Thread.startAsync` runs an `async` thread function; E1192 now names it when `Thread.start` gets one. It captures only `const` values, by the existing rule for escaping closures (E0612).
   - **Reason.** A type rule catches the error at compile time, with no cost at run time, and follows the automatic traits Narra already has. Function values are left out because their type does not show their captures.
   - **Rejected: every value can be sent** (the current SPEC text). A `Cell`, an `Async` or a generator holds state that one thread changes in place without a lock (D90, D109), so sending one is a data race.
   - **Rejected for now: a `Sendable` form of function types.** It would let user code wrap `Thread.start` in its own helper, but it needs new type syntax. std modules pass a function parameter on through `std/internal/thread`, which skips E1193 and which only std modules can import.

2. **Reference counts: sign-tagged, in a thread mode.** A program that imports `std/thread` (directly or through `std/parallel`, `std/channel`, `std/shared` or `std/atomic`) is built in thread mode: the emitter writes `#define NARRA_THREADS 1` at the top of the C file. Every other program emits the same C as today, as D109 item 3 does for async.
   - **The encoding in thread mode.** A count above 0 is plain and owned by one thread. A count below 0 marks a shared object and changes with atomic operations (minus one per holder). A count of 0 marks an immortal object (static strings, closure environments on the stack); these move from -1 to 0 in both modes, so there is one encoding. The emitter writes every retain, release and "is unique" test through runtime macros (`NARRA_RC_RETAIN`, `NARRA_RC_RELEASE`, `NARRA_RC_UNSHARE`), which expand to today's code without `NARRA_THREADS`.
   - **Marking.** A value that crosses a thread (a capture at `Thread.start`, a `Channel.send`, a value stored in a `Shared`) is marked: an emitted per-type `share` function, built beside each `drop` function, walks it and makes every positive count negative. The walk stops at an object already shared, so a value is walked once. `Thread.join` takes the result without a walk: when a thread has ended, every unshared object it can still reach is owned only by its result.
   - **Writes.** A shared object never has a count of 1, so the existing uniqueness test copies it before an in-place change, which is the SPEC rule "an in-place update on a shared value copies first". The copy is plain again. `Shared.update` takes the value out of its slot under the lock and, when the top object's count is -1 (one holder), makes it 1, so the callback can change the top array or struct in place; its parts stay shared.
   - **Measured** on `narrac emit selfhost` (log): all counts atomic, +26% cycles; tagged counts, +6.4% instructions and about +5% cycles. bench programs change by less than 2%, except particles, +13% with atomic counts and unchanged with tagged ones.
   - **Reason.** The tagged form is what SPEC section 6 already describes (Lean 4 does the same). The thread mode keeps the compiler, the seed and every program without threads at today's speed.
   - **Rejected: atomic counts everywhere.** A quarter of the compiler's run time, paid by programs that never start a thread.
   - **Rejected: a deep copy at each boundary** (Erlang). No cost in a thread program until it sends, but each send copies the whole value, and a large table captured by eight threads exists nine times.
   - **Cost.** The share walkers add one emitted function per counted type, in thread mode only. A thread program pays one more branch per count operation. Constants (D61) are built once under a lock and marked shared, so their getter reads the ready flag with an acquire load in thread mode.

3. **The allocator: one heap per thread, frees go back to the owner.** In thread mode `narra_heap` is per thread. The 8-byte block header keeps the size class in its low byte and the number of the owning heap above it. A free on the owning thread pushes onto that heap's list as today. A free from another thread pushes the block onto the owner's remote list, a lock-free stack (one compare-and-swap); the owner takes the whole remote list with one atomic exchange when a size class runs empty. Heaps are never freed: a heap whose thread has ended is given to the next thread that starts. Chunks stay with their heap, as today.
   - **The main thread keeps the static heap** and reads no thread-local while no other thread runs: a global count of running threads, checked with a plain load, decides. The thread-local heap alone costs +6.5% instructions on macOS (TLV thunk calls), so it is paid only while threads run.
   - **`narra_live`** becomes per heap; the leak report adds them at exit.
   - **Reason.** Allocation stays lock-free and local. Returning frees to the owner keeps a producer and a consumer from growing memory without bound, which plain per-thread lists would do (the consumer's list fills with blocks only the producer allocates).
   - **Rejected: one heap behind a lock.** A lock on every allocation in the hot paths of a thread program.
   - **Rejected: `malloc` in thread mode.** It drops the size classes that made batch-5 fast, for every thread program.

4. **Threads, `Shared`, `Atomic` and channels.** All are Narra source modules over primitives of a builtin module `std/internal/thread` (rows in `std/modules/thread.nra`, C in `selfhost/runtime/std_thread.c`), as D90 and D109 do. The handle types are opaque structs over one builtin counted type of that module, `SyncSlot<T>`: an atomic count, a mutex, a condition variable and a value. Copies of a handle share the object.
   - **`std/thread`.** `Thread.scope(f)`, `Thread.start(scope, f): Thread<T>`, `Thread.join(thread): T`. A thread is a POSIX thread with an 8 MiB stack, the size of the main stack, so the 20000-frame depth of `selfhost/CLAUDE.md` holds on every thread. `Thread.join` waits once and keeps the result, so a second join gives the same value. `Thread.scope` joins every thread started in it before it returns. A `Scope` may be passed to functions, but storing one in a field, element, tuple or constructor, returning it, or capturing it in an escaping closure is E1191. None of the three functions has the `io` effect: joining is deterministic. `Thread.start` charges the thread function's effects and `alloc`. `std/parallel` has `Parallel.map(items, f)`, which splits the array into one part per core.
   - **`Shared<T>`** (`std/shared`): `Shared.create(value)`, `Shared.get(shared)` (a copy), `Shared.set(shared, value)`, `Shared.update(shared, change)` with `change: (value: T) => T uses E`, and `Shared.read(shared, look)` with `look: (value: T) => U uses E`. These are the names and the callback form of `Cells` (D90): the callback returns the new value, which settles the D81 open point of SPEC section 8. Each call holds the lock only while it runs. An `async` callback is E1410. No effect is charged for the lock, as for a `Cell` write.
   - **`Atomic<T>`** (`std/atomic`): `T` is `bool` or an integer type up to 64 bits (E1411 otherwise). `Atomic.create(value)`, `load`, `store`, `add` (integers; it gives the old value and wraps, D92), `exchange`, and `compareExchange(atomic, expected, replacement): bool`. Every operation is sequentially consistent; there is no memory-order argument.
   - **Channels** (`std/channel`): `Channel.create<T>(capacity)` is a generic source function, so the SPEC exception for builtin type arguments (E0326) is not needed. A capacity below 1 is 1 (D92: no panic). `Channel.send(sender, value): bool` blocks while the channel is full and gives `false`, dropping the value, once the channel is closed or every receiver is gone. `Channel.receive(receiver): Option<T>` blocks and gives `None` when the channel is closed and empty. `Channel.values(receiver)` is a `Generator<T> uses io`. Copies of a `Receiver` share the queue, so several threads may receive. `Channel.close(sender)`, or dropping the last copy of the sender, closes it. Blocking calls have `io`.
   - **Equality.** `==`, `!=` and a map key on `Thread`, `Scope`, `Shared`, `Atomic`, `Sender` or `Receiver` are E1195, as for `Cell` (E0965) and `Async` (E1106). This replaces the SPEC line "`==` on an identity type compares identity".
   - **Panics.** A panic on any thread takes a process-wide lock, writes its message, flushes `stdout` and ends the process with code 101. While other threads run it calls `_exit`, so no exit handler runs beside them. `narra_panic_jmp` and `narra_co_panicked` (test builds) become per thread.
   - **Rejected: a `mutable` parameter in the `Shared.update` callback.** D81 does not allow a scalar as `mutable`, and a callback that returns the value works for every `T`.
   - **Rejected: identity `==` on handles.** It is the one place the language would compare by address; `Cell` and `Async` already refuse it.

5. **Async with threads.** Each thread has its own event loop (D109 item 7, already `_Thread_local`). A thread function is not `async`, but it may start tasks. When it returns, its thread runs its loop with the exit rule of D109 item 6 (cancel what is left, drain, drop) before the thread ends, so `Thread.join` never leaves tasks behind. `Async<T>` is not `Sendable`, so a handle never reaches another loop. Work moves between loops through channels and `Shared`. A blocking channel call in async code blocks that thread's loop, as other blocking std calls do (D109 item 7).
   - **Rejected for now: an async receive** (`Channel.next(receiver): Async<Option<T>>`). It needs a wake-up descriptor in the poller (`EVFILT_USER`, `eventfd`). It can come later without changing these functions.
   - **Rejected: one loop shared by several threads.** Task frames would need atomic counts and `Sendable` captures, and tasks would lose their order.

6. **Runtime fixes before threads ship** (node threads-process). `Process.run` (`std_process.c`), the test runner (`test_runner.c`) and `Test.panics` (`std_test.c`) keep one child pid each and install the forwarding handlers per call with `sigprocmask`. With threads: a mutex-guarded count of active calls installs the handlers on the first call and restores them after the last; the child pids live in a fixed array the handler walks, so a signal reaches every child; `pthread_sigmask` replaces `sigprocmask`. `fork` from a thread is otherwise safe here: the child only runs `exec`, or the closure of `Test.panics`, and the narra heap has no lock to leave held. Thread mode links with `-pthread`. The debug copy-check tables take a lock in thread mode (debug builds only).

7. **Build nodes and codes.**
   - **threads-process** (S): item 6. No codes.
   - **threads** (L): items 2 and 3, the panic and constant changes of items 2 and 4, item 5, `std/internal/thread` and `std/thread`. No codes.
   - **threads-check** (M): item 1, the `Scope` rules and equality of item 4, and `std/parallel`. E1190 a type that is not `Sendable` where a value crosses threads; E1191 a `Scope` stored, returned or captured by an escaping closure; E1192 an `async` thread function; E1193 a thread function that is not an arrow function at the call or a top-level function name; E1194 `implement Sendable`; E1195 `==`, `!=` or a map key on a thread handle type. E1196-E1199 free.
   - **threads-channels** (M): channels. E1400-E1409; none expected (misuses are type errors, E1190 covers the element type).
   - **threads-shared** (M): `Shared` and `Atomic`. E1410 an `async` callback to `Shared.update` or `Shared.read`; E1411 an `Atomic<T>` whose `T` is not `bool` or an integer type. E1412-E1419 free.
   - Order: threads-process, then threads, then threads-check, then threads-channels and threads-shared side by side.

- **Cost.** About 3000 lines over five nodes (estimate): the count macros and share walkers in `emit/declarations.nra` and the runtime, about 500 lines of C for the heap, threads, locks and channels, four std source modules, and the trait and escape checks. Thread programs run about 5% slower in count-heavy code than the same code without threads, and pay one walk per value that crosses. Deadlocks from nested `Shared` calls are not reported.

Built: `Shared` and `Atomic` (node threads-shared, 2026-11-14). Amendments from the build:

- **`AsyncGenerator<T>` is not `Sendable`.** Item 1 does not list it. An async generator keeps a frame that waits on its own thread's loop, like an `Async<T>`, so the checker rejects it with E1190 and SPEC section 6 lists it.
- **A `Shared` re-entered on its own thread stops the program.** The lock of a `Shared` is an error-checking mutex. A call that reaches a `Shared` whose lock its own thread holds, from a callback of `Shared.update` or `Shared.read` (`Shared.read(cell, (v) => v + Shared.get(cell))`), stops the program with exit code 101 and a message that names the call: `Shared.get: this thread already holds the lock of this Shared; ...`. It is one more runtime stop beside the list of D92, as D109's stop for a cycle of awaits is; the other choice is a hang. Two threads that take two `Shared` locks in opposite orders still deadlock without a report.
- **`Atomic<T>` with a type parameter is E1411 by design.** No bound says "an integer type", so generic code cannot write `Atomic<T>`; only `std/atomic` itself does. E1412 is `Atomic.add` on an `Atomic<bool>`.
- `Shared.get` is `from shared`, like `Cells.get`, and `look` of `Shared.read` is `(value: T) => U from value`, with a result `from shared`.
## D112. SIMD vector types: twenty fixed types, operators lane by lane, functions in `std/simd`

Status: Approved by the maintainer, 2026-11-13, with every recommendation of the spike. Built by nodes simd and simd-library, 2026-11-14. Spike simd-design, 2026-11-13. It settles the `std/simd` types that D47 and SPEC section 4 name, and how they compile (section 11). Codes E1250-E1269.

1. **Types.** Ten lane types at two widths, twenty types in all:

   | Lane | 128 bits | 256 bits |
   | --- | --- | --- |
   | `i8`, `u8` | `I8x16`, `U8x16` | `I8x32`, `U8x32` |
   | `i16`, `u16` | `I16x8`, `U16x8` | `I16x16`, `U16x16` |
   | `i32`, `u32` | `I32x4`, `U32x4` | `I32x8`, `U32x8` |
   | `int` (`i64`), `u64` | `I64x2`, `U64x2` | `I64x4`, `U64x4` |
   | `f32` | `F32x4` | `F32x8` |
   | `f64` | `F64x2` | `F64x4` |

   - The names are visible in a module that imports `std/simd` (`import * as Simd from "std/simd"`), as `Ptr<T>` is with `std/ptr`. They are built in, not Narra source.
   - **The widths do not depend on the target.** Every type exists on every target and gives the same lane results. A 256-bit type on a 128-bit machine compiles to two 128-bit instructions per operation.
   - **A vector is a plain value,** like an `int`: copied on assignment, no heap, no reference count. It is not a contents type (D81), so it cannot be a `mutable` parameter or the argument of `copy`. It can be an element of `Array` and `FixedArray`, a struct field, a type argument and a `Ptr` target.
   - `==` and `!=` compare whole vectors and give `bool` (`Equatable`, so derived equality and generic code work). Integer vectors hash and can be map keys; float vectors cannot, by the float key rule. `Show` prints the lanes as a `FixedArray` does. No `Ordered`.
   - **Reason.** SPEC names `F32x4`, `F64x2` and `I32x8`. A fixed table keeps the names short and every vector a power of two bytes, which C vector types need.
   - **Reason for fixed widths.** On arm64, which has only 128-bit registers, the 256-bit type gave twice the gain of the 128-bit type (item 5): two registers per value let two operations run at once. A program that picked its width by target would compute different float sums on different machines.
   - **Rejected: a generic `Vector<T, const N: int>`.** Most instances would be invalid (`Vector<string, 3>`, `Vector<f32, 5>`), and a generic body over `N` cannot be checked against the hardware widths once. The fixed names say the same in fewer characters.
   - **Rejected: 512-bit types.** No baseline target has 512-bit registers (x86-64 needs AVX-512, arm64 has none), so each operation would be four instructions with no gain over two 256-bit values.
   - **Rejected: `bool` lanes and separate mask types.** C vector comparisons give an integer vector of all ones or zeros; item 2 uses that type as the mask.

2. **Operations.**
   - **Operators work lane by lane** (D12: built-in operators only). `+`, `-`, `*` and unary `-` on every vector type (unary `-` not on unsigned ones, E0296); `/` on float vectors only; `&`, `|`, `^` and `~` on integer vectors only. The compound forms follow (`total += a * b`). Integer lanes wrap, as `int` does (D92). Both operands have the same vector type: `v * 2.0` is a compile error whose hint is `Simd.splat(2.0)`.
   - **Not operators on vectors:** `<`, `<=`, `>`, `>=` (use the comparison functions), `%` and integer `/` (no SSE2 or NEON instruction divides integer lanes, and a zero lane would need a proof per lane), and `<<`, `>>` (the shift functions below). Each is a compile error that names the function to use.
   - **Building a vector.** An array literal with an expected vector type gives every lane: `const unit: F32x4 = [1.0, 0.0, 0.0, 0.0]`, as for `FixedArray`. `Simd.splat(value)` fills every lane. `Simd.fromFixed(values)` turns a `FixedArray<L, N>` into the vector of `N` lanes of `L`, and `Simd.toFixed(v)` turns it back.
   - **Lane access.** `v[i]` reads lane `i`. `v[i] = x` is a compile error: a vector is a value, so `Simd.withLane(v, i, x)` returns a new one.
   - **Comparisons give masks.** `Simd.equal`, `Simd.notEqual`, `Simd.less`, `Simd.lessOrEqual`, `Simd.greater` and `Simd.greaterOrEqual` take two vectors of one type and return its mask: the signed integer vector with the same lane width and count (`F32x4` gives `I32x4`, `U8x16` gives `I8x16`), whose lanes are `-1` (true) or `0`. `Simd.select(mask, ifTrue, ifFalse)` takes each bit from `ifTrue` where the mask bit is set and from `ifFalse` elsewhere. `Simd.any(mask)` and `Simd.all(mask)` test whether any or every lane is not `0`.
   - **Loads and stores.** `Simd.load(items, start)` reads lanes `start` to `start + count - 1` of an `Array<L>` and returns `Option<V>`, `None` when they are not all in range. `Simd.store(mutable items, start, v)` writes them and returns `true`, or writes nothing and returns `false` when they are not all in range. `FixedArray` goes through `Simd.fromFixed` and `Simd.toFixed`. `Simd.splat` and `Simd.load` take `V` from the expected type or a call type argument (`Simd.load<F32x8>(items, i)`); with neither, the call is a compile error.
   - **Shuffles.** `Simd.shuffle(v, [3, 2, 1, 0])` returns a vector of the same type whose lane `k` is lane `lanes[k]` of `v`. The lane list is a literal of constants, one per lane, each in range.
   - **Reductions and lane functions.** `Simd.sum(v)` adds the lanes in a fixed order (the high half to the low half, until one lane is left), so a float sum is the same on every target; integer sums wrap. `Simd.min(a, b)` and `Simd.max(a, b)` work per lane (`min` gives `a` where `a < b`, else `b`; `max` the reverse). `Simd.abs(v)` takes signed and float vectors; the lowest integer stays itself, as it wraps. `Simd.shiftLeft(v, count)` and `Simd.shiftRight(v, count)` take integer vectors (arithmetic on signed lanes, logical on unsigned), with an `int` count proven like a scalar shift count against the lane width (D92).
   - **Rejected: `<` giving a mask.** `==` would then give a mask too, which breaks `Equatable`, `match` and generic code. A mask from `<` but a `bool` from `==` would be two rules for one operator family.
   - **Rejected: a scalar operand broadcast (`v * 2.0`).** It breaks "both operands have the same type" (section 2). `Simd.splat` costs one call and nothing at run time.
   - **Rejected: shifts as operators.** Section 2 gives a shift count the type of the value shifted, which for a vector would need a proof per lane.
   - **Rejected for now: conversions between lane types, `sqrt` and shuffles of two vectors.** Float to integer conversion is undefined in C for NaN and out-of-range lanes, and `sqrt` has no lane form that clang and gcc share. `Simd.select` and two shuffles cover most two-vector shuffles. Each can be added later as a function without changing the rest.
   - **Cost.** About 25 std functions with checks of their own, because their types range over vector types and Narra has no trait for that. A program cannot write a function generic over vector types.

3. **Portability: C vector extensions, eight-byte alignment, no target flags.**
   - Each vector type is a C typedef, written into the program only when it is used: `typedef float narra_f32x4 __attribute__((vector_size(16), aligned(8)));`. clang and gcc both accept it in `-std=c11`. Operators are C operators on these types. Integer `+`, `-`, `*` and unary `-` go through the unsigned type of the same shape, as `narra_wrap_add` does for scalars, because C leaves signed overflow undefined. A load or store is a `memcpy`, which compiles to one unaligned load or store.
   - **Alignment 8, not 16 or 32.** Heap blocks of the runtime allocator start 8 bytes past a 16-byte boundary (`narra_block_new` in `runtime.h`), so an `Array<F32x4>` holds its elements at 8-byte boundaries. A vector type with its natural alignment there is undefined behavior. With `aligned(8)` the compiler emits unaligned loads (`movups` on x86-64, `ldr q` on arm64), which are as fast as aligned ones on both. Measured: `_Alignof` is 8 for both widths, and the loop over `Array<F32x4>` elements read in place ran as fast as the `memcpy` loads (0.049 s, item 5).
   - **No `-march` or `-mavx2`.** The release build keeps the plain `-O2` of `driver.nra`. x86-64 then has SSE2 and arm64 NEON, both 128-bit, so every binary runs on every machine of its target. Wider instructions can come later through build targets (`@target`).
   - **TCC and other compilers without vector extensions** cannot compile a program that uses `std/simd`. The driver already calls `cc` (clang or gcc), and SPEC's TCC debug builds are not wired.
   - **Rejected: vectors as structs of lanes.** They would compile everywhere but leave vectorizing to the C compiler, which does not reorder float sums without `-ffast-math`: no gain for reductions.
   - **Rejected: intrinsics (`arm_neon.h`, `immintrin.h`).** Two code paths per operation, and 256-bit types would need hand-split code on arm64.

4. **Effects and panics (D92).** No `std/simd` function has an effect, panics or allocates. A lane index (`v[i]`, `Simd.withLane`) follows the `FixedArray` rule: a constant from 0 to the lane count minus 1, or a name a check proves to be in that range; anything else is E0994, as for `FixedArray`. Out-of-range loads and stores give `None` and `false`. Shift counts use the scalar proof (E0980). Integer lanes wrap; float lanes follow IEEE.

5. **Benchmark.** New program `bench/dot`: the dot product of two `Array<f32>` of 1,048,576 elements, 200 times, with an `F32x8` accumulator fed by `Simd.load`, then `Simd.sum`. The Go and Rust versions keep eight scalar accumulators added in the same order, so all three print the same float. Measured on C written the way the emitter will write it (Apple arm64, clang 21, `-O2`, three runs, spread under 2%; `/private/tmp/claude-501/simd-design/dot.c` and `optload.c`):

   | C loop | Time |
   | --- | --- |
   | scalar, bounds checked (as Narra indexes `Array`) | 0.288 s |
   | scalar, unchecked | 0.198 s |
   | `F32x4` | 0.049 s |
   | `F32x8` | 0.025 s |
   | `F32x8` through an `Option` load (`Simd.load`) | 0.036 s |

   The `Option` of `Simd.load` costs about 40% over a raw load and still runs 8 times faster than the checked scalar loop. On x86-64 (assembly only, no machine) clang emits `movups`, `mulps` and `addps` for `F32x8` and `paddd` for the wrapping `I32x4` addition, and keeps the scalar loop scalar. gcc was not run (no Linux host or container on the spike machine); the Linux check of the build node covers it.

6. **Codes.** Node simd: E1250 an operator not defined on a vector type, E1251 a vector and a scalar operand, E1252 a write to a lane, E1253 a literal with the wrong number of lanes, E1254 no expected type or type argument for `Simd.splat` or `Simd.load`, E1255 a `FixedArray` whose lane type and length have no vector type. Node simd-library: E1260 a shuffle lane that is not a constant in range, E1261 a vector type the function does not take (`Simd.shiftLeft` on a float vector, `Simd.abs` on an unsigned one, a mask of the wrong type). E1256-E1259 and E1262-E1269 stay free.

- **Reason.** No new syntax: the types are names, the operations are existing operators and std calls, and lane indexes reuse the `FixedArray` proof. The parser, `fmt`, `astdump` and the language service need nothing beyond type names.
- **Cost.** One `Type` variant (`TVector(lane, count)`) in `types.nra` with its cases in the type switches (about 35 sites, as `TPtr` has), C typedefs, and about 25 std functions with their own checks. About 1600 lines over two nodes (estimate). A program that wants instructions wider than SSE2 waits for build targets.

**Built** (node simd, 2026-11-14): the types, literals, operators, lane reads, `==`, hashing, `Show`, `Simd.splat`, `Simd.fromFixed`, `Simd.toFixed` and `Simd.withLane`, as decided. A vector does not derive `Shape`, as a `FixedArray` does not (D84): `derives Shape` on a struct with a vector field reports that the vector has no Value form (orchestrator, 2026-11-14). A template does not take a vector; `Show.show` prints the lanes. `!` on a vector is the "expected bool" error it is on a number. A non-vector argument of a `std/simd` function is E1256. Node simd-library built the comparisons, `select`, `any`, `all`, `load`, `store`, `shuffle`, `sum`, `min`, `max`, `abs` and the shifts, and `bench/dot`. `Simd.abs` on a float vector clears the sign bit, so `-0.0` gives `0.0` and a NaN stays a NaN.
## D114. Tagged templates call a named function with the parts and an array of the values

Status: Approved by the maintainer, 2026-11-13, with every recommendation of the spike. Built by node tagged-templates, 2026-11-14. Spike tagged-templates-design, 2026-11-13. Evidence at commit b23bbd4f: `roadmaps/selfhost/nodes/tagged-templates-design/log.md`.

Decision: `` tag`a${x}b${y}c` `` is the call `tag(["a", "b", "c"], [x, y])`, written at the use site, so D12 holds: the tag is a function the code names, and no other call is added. The parts array always has one more item than the values array; an empty part is `""`.

1. **Signature.** A tag is a function, or a function value, of two parameters: the parts, of type `Array<string>` (escapes decoded) or `Template.Raw` (the source text, from the new module `std/template`), and the values, of type `Array<T>` for one `T`. The result is any type, and the tag's effects are charged at the use site as for any call, plus `alloc` for the two arrays. Each hole is checked against `T` with `T` as the expected type, so `None`, `[]` and `Map {}` holes take their type from the tag. A generic tag (`function list<T: Show>(parts: Array<string>, values: Array<T>): string`) takes its `T` from the holes, and every hole must have the same type. Holes of different types are converted at the hole, as in a plain template today: `` sql`... ${Int.toString(id)}` `` or a tag that takes an enum the caller builds (`${Param.Int(id)}`).
2. **The tag is a name.** Only a name or a dotted name (`tag`, `Sql.query`) right before the backtick, on the same line, is a tag. Spaces between them are allowed; `narrac fmt` removes them. A template right after `)`, `]` or a literal is E1200. A template that starts a line after a line that ends with a name is not tagged (a newline ends the statement), and it is E1203 instead of the plain "this expression does nothing", because TypeScript reads it as a tagged template.
3. **Raw parts.** When the first parameter is `Template.Raw`, each part is the source text between the backtick, `${` and `}` delimiters, with no escape decoded and no escape checked: the part of `` Template.raw`\d+` `` is the three characters `\`, `d` and `+`. A backslash still keeps the next character from ending the part, so `` \` `` and `\${` stay in the raw text with their backslash, as in TypeScript's `strings.raw`. With `Array<string>`, the parts take the escapes of plain templates and report the same errors (E0005, E0008 and the `\u{...}` codes) at the backslash. `Template.Raw` is `export distinct type Raw = Array<string>` in `std/template`, so the tag author imports it and the tag's users do not. `std/template` also exports `raw(parts: Raw, values: Array<string>): string`, TypeScript's `String.raw`, marked `@const`.
4. **Effects and `@const`.** No new rule. A tag marked `@const` can be called with a tagged template as the value of a top-level `const`, under D105 (`const DIGITS = Template.raw\`\d+\``); the parts array and the hole values are constant parts of the constant. A check of the parts at every use site at compile time (a regex or SQL tag that rejects a bad pattern where it is written, with holes known only at run time) is not in this decision: D105 runs `@const` code only for top-level constants, and it is the maintainer's question 2 in the spike outcome.
5. **std tags.** This decision ships `Template.raw` only. A JSON tag is left out: `Json.encode` covers it, and holes of mixed types would need `Value` constructors at each hole. Shell quoting and terminal styles are for std-design (batch-14) to decide; a style is a one-argument function (`Terminal.bold(text)`) unless a style spans holes, and a shell tag would take `Array<string>` values and return an argument array, not a string.
6. **Tooling.** `narrac fmt` prints the tag, then the template text as written, as it copies plain templates. The AST dump writes the call with a `tagged` mark on it, and the parts as their own leaf node. The language service and `narrac query` see an ordinary call: hover and go to definition on the tag, references and callers include tagged uses, and the holes work as they do in plain templates.
7. **How it is built.** The parser writes `CallExpr(tag, [TemplateParts, ArrayLit(values)])`, with a new leaf expression `TemplateParts(id, pos, parts)`. Each part keeps its raw text, its decoded text or the first escape error, and its position. The checker picks raw or decoded from the tag's first parameter type and records the choice by id for the emitter and the evaluator. A parser fact marks the call as tagged, for fmt, astdump and the tagged-template errors. A new leaf with no children needs a case only where leaves are read (checker, emitter, evaluator, the dumps, fmt); the 24 modules that walk the children of a template today (33 `Expr.TemplateLit` arms: effects, closures, shared writes, async spills and the others) see a call and an array literal and need no change.
8. **Codes E1200-E1209.** E1200 a template right after an expression that is not a name; E1201 the tag is not a function of `(Array<string>` or `Template.Raw`, `Array<T>)`, or a parameter is `mutable`; E1202 a hole's type is not the tag's value type, naming the hole and both types; E1203 a template at the start of a line after a name. E1204-E1209 stay free.

- **Reason.** The call is TypeScript's own reading of a tagged template, with one array for the values in place of the rest parameter Narra does not have (D12). A tag checks like any call, so the existing call check, effect check and `@const` rules apply with no new semantics.
- **Reason.** The raw choice is in the tag's type, where the author writes it once, and not at each use site.
- **Cost.** One expression kind, one std source module (a change to the generated `std/source/text.nra`), four codes and one fact map. Every evaluation builds the parts array (one allocation; the part strings are static literals) and the values array. Holes of mixed types need a conversion at the hole, which is longer than TypeScript's `${id}` with any value.
- **Rejected: a `Value` from `std/shape` per hole.** The compiler would call `Shape.toValue` on each hole without the code naming it, an implicit conversion (D12, no implicit calls), and it builds a `Value` tree per hole.
- **Rejected: the compiler calls one tag function per value type.** It is function overloading chosen by type, which SPEC section 2 rules out.
- **Rejected: one positional parameter per hole** (`tag(parts, x: int, y: string)`). It gives typed holes of mixed types, but a tag then fits one hole count only. It can be added later without changing the array form.
- **Rejected: a struct of decoded and raw parts, as TypeScript's `strings.raw`.** A part with an escape that does not decode would need an `Option` in the decoded array, as TypeScript's `undefined`, in every tag.
- **Rejected: any expression as the tag** (`f(x)\`...\``, `tags[0]\`...\``). The function called would not be a name at the use site.
- **Rejected: a new expression kind with children** (`TaggedTemplate(tag, parts, values)`). Each of the 33 template arms would need a second arm for it, and a walker that misses one skips the holes without an error.
## D115. Constant defaults on trailing parameters of declared functions

Status: Approved by the maintainer, 2026-11-13, with every recommendation of the spike. Built by node parameter-defaults, 2026-11-14.

Decision: a parameter of a declared function can have a default, `function render(node: Node, depth: int = 0, indent: string = "  ")`. A call may leave it out, by passing fewer positional arguments or by naming the later ones. Amends D12, which ruled out optional parameters; D87 stays as it is. The rules:

1. **Trailing only.** Once a parameter has a default, every later parameter has one (E1210). A call skips a middle default by naming a later parameter: `render(tree, indent: "\t")`.
2. **Constants only.** A default follows the rule of a struct field default (section 4): a literal, a unary operator on a constant, a constructor with constant arguments, or an array of constants. Anything else is E1212. A default cannot read another parameter, a local, a top-level constant or a function, and cannot call an `@const` function (as for field defaults, D105 item 8).
3. **Where defaults go.** On the parameters of `function` declarations, `function*`, `async function`, `@inline` and `@const` functions, exported or private. Not on a `mutable` parameter (E1211): a `mutable` argument must be a place of the caller. Not on arrow function parameters or in function types (E1213). Not in trait functions or their `implement` blocks (E1214). Not in an `extern` block (E1215). TypeScript's `name?: T` is E1216, with the fix `name: Option<T> = None`.
4. **Function values take every argument.** The type of a function value lists every parameter and no defaults: `const draw = render` has type `(node: Node, depth: int, indent: string) => string`, and a call through `draw` passes three arguments. There is no `(a: int, b?: int) => int`.
5. **The call fills the value in.** The checker puts the default of each missing parameter into the call, in parameter order, after the named arguments are matched. The emitted C is the call with every argument written, so each function stays one C function with a fixed parameter list (D12). The default is built at each call that leaves it out, as a struct literal builds an omitted field.
6. **Generics.** A default whose type uses a type parameter is checked once with the parameter open, as for generic struct fields: `fallback: Option<T> = None` works, `count: T = 0` is a type error. A left-out argument gives no evidence for inference; when nothing else fixes `T`, write the type arguments.
7. **Effects.** A default does no effect except `alloc` for an array literal. A call that leaves out such a parameter is charged `alloc` at the call, as if the caller had written the literal.
8. **Contracts.** A `requires` pattern on a parameter with a default is checked against the filled default at each call that leaves it out, as for a written constant argument.

- **Reason.** Callers repeat the same trailing argument. In `selfhost/src` at commit b23bbd4f, 50 of 102 calls to `checkExpression` pass `None` as the last argument, 41 of 57 calls to `argumentText` pass `0`, and 22 of 24 calls to `writeSlot` pass `""` (counted with `grep` on one-line calls, so the real shares are at least these).
- **Reason.** D12's answer, "a struct with defaults", is not used in practice: `std/src` has no option struct for any function today (its structs are `Random`, `Instant`, `Duration`, `Target` and a private JSON parser), and SPEC's `File.open(path, OpenOptions { create: true })` does not exist. A struct per function costs a type, a name and a literal at every call for one optional value.
- **Reason.** Constants keep D26's rule that building a value has no hidden calls, so a call reads the same with or without the default and its effects are those of the written arguments plus at most `alloc`.
- **Reason.** `function f(x: int = 1)` means the same in TypeScript, so the text has one meaning (D2). TypeScript's `f(undefined, 2)` has no counterpart: Narra has no `undefined`, and named arguments skip a middle default instead.
- **Reason.** Function values keep one type per signature. A default in a function type would make two types for one function, and a call through a value would need the default stored at run time.
- **Prior art.** Kotlin, C#, Swift and Python have defaults with any expression, evaluated at the call; C++ has trailing defaults filled in at the call site, as here. Rust and Go have none.
- **Rejected: keep D12, no defaults.** The counts above show the repeated arguments, and the option struct D12 points to has no users.
- **Rejected: any expression, evaluated at each call** (TypeScript, Kotlin, Python). A default could call functions, read earlier parameters and do `io`, so a call would run code its text does not show, and the evaluation order with named arguments would need another rule.
- **Rejected: defaults on any parameter, with named arguments to pass the later ones** (Kotlin). A positional call then skips parameters in the middle, so `f(1, 2)` would pass the first and the third parameter of some functions. Trailing defaults plus named arguments cover the same calls.
- **Rejected: `name?: T` as `Option<T>` filled with `None`.** It hides the wrapping: a caller passes `3` where the body reads `Some(3)`. `name: Option<T> = None` says the same in the rule above, and the caller writes `Some(3)`.
- **Rejected: defaults in traits for now.** Every implementation would have to repeat or inherit the trait's defaults. It can be added later without breaking code.
- **Rejected: overloading.** Two functions with one name break text search and D12's one reading per call.
- **Cost.** Parameter defaults are part of a function's interface, like parameter names (D87): changing a default changes every call that leaves it out.
- **Cost.** About 500 lines in one node (estimate): a `default` slot on `Param`, a default body per parameter as for field defaults (`checkFieldDefaults` in `selfhost/src/body.nra`), the fill step in `matchNamedArguments` and `checkArguments` (`calls.nra`, `check/body/expressions.nra`), the emitter, the effect pass, fmt, astdump, declsdump, the language service and `narrac query`. The compiler can use defaults only after the batch's seed update.
## D116. Refinement types: a distinct type with a `requires` pattern list

Approved by the maintainer, 2026-11-13, with every recommendation of the spike (spike refinement-types-design, 2026-11-13). Built by node refinement-types. Codes E1220-E1239.

```ts
export distinct type Port = int requires >= 1 && <= 65535
export distinct type Method = string requires "GET" | "POST"
```

Evidence, on `feat/batch-13` (b23bbd4f): `selfhost/src` and `std/src` declare no distinct type, so the feature has no user in the repo yet; `ByteIndex` is a builtin. The predicate, the proof and the runtime test reuse three parts that exist: the `ensures` patterns (`parsePatternBody`, `PatCompare`), the `ensures` prover (`isValueProven` in `contracts.nra`), and the integer facts (`Fact`, `findOperandFact` in `check/contracts/operands.nra`).

**1. The predicate is a list of `ensures` patterns joined by `&&`.**

- **Syntax.** `requires` follows the base and the trait lists: `distinct type Port = int derives Show requires >= 1 && <= 65535`. It may start on the next line. Each item is a pattern as an `ensures` line takes it (D95, D102): a comparison `< c`, `<= c`, `> c`, `>= c`, `!= c`, a literal, or an or-pattern of literals and comparisons. `&&` joins items at the top only, as several `ensures` lines do; `Some(>= 1 && <= 9)` stays a parse error. A bound is an integer constant that fits the base (literals and top-level `const` values), as in `ensures`.
- **Bases.** Integer types (`int` and the sized ones) and `string`. On `string` only literal patterns and or-patterns of them. Any other base (float, `char`, `bool`, structs, enums, arrays, another distinct type) is E1221.
- **Wrong patterns.** A comparison on a `string`, a bound that is not a constant or does not fit, a u64 bound from 2^63 up, a literal of another type, a wildcard, a name, a constructor, a struct, tuple or array pattern are E1222.
- **Reason.** Patterns have no subject, so the type needs no invented name. They cover strings, which `requires` conditions (integer parameters only) do not. The parser stops a comparison bound at `&&` already (`parseUnary`), and the list is stored as `Array<Pattern>`, the type of `FuncDecl.ensures`, so no `Pattern` variant is added.

**2. Where a value is built.**

- **`Port.from(value): Port` is proven at compile time**, as a call to a function with `requires`: the argument must be proven against every item by the `ensures` prover (an integer constant, a literal, an integer name narrowed by a check or by the caller's own `requires`). Nothing is checked at run time. An unproven item is E1223, and the message names the items that failed: `Port.from needs raw to satisfy <= 65535; check it first or call Port.check`. With a constant it names the value: `70000 does not satisfy Port (<= 65535)`.
- **`Port.check(value): Option<Port>` tests at run time.** It is generated only for a refined type, is pure (no `alloc`; an `Option<int>` is inline, D99), and emits the items as one C condition (`x >= 1 && x <= 65535`, `||` between alternatives, string equality for string literals). A refined type keeps `from` and its unwrap function (`toInt`, `toString`); `check` on a type without `requires` is E0322 as today.
- **`export opaque distinct type`** hides `check` as well as `from` (E0321).
- **No other way in.** A distinct type has no arithmetic (D108), so `Port.toInt(port) + 1` is an `int` and goes back through `from` or `check`. Struct defaults and top-level `const` values call `from` and are proven the same way. `@const` evaluation of `check` gives `Some` or `None` from the test (today `check/const/eval.nra:2847` evaluates every distinct call as its argument). `derives Shape` goes through `check` (part 4). Code inside `unsafe` may forge a value through a `Ptr`, the stated exception of D92.
- **Not a function value.** No distinct function is a value today: with the batch-13 base, `const unwrap = UserId.toInt` is `unknown name "UserId"`, and `const make = UserId.from` is a parse error. That stays. If distinct functions become values later, a refined `from` stays out, for the reason of E0986: a call through the value would skip the proof.

**3. What the prover knows about a `Port`.**

- **The fact lives in the type, not in a local.** A `Port` value cannot be compared (D108), so the fact appears where it is unwrapped. `Port.toInt(e)` is an operand with the type's fact, for any `e` of type `Port`: a parameter, a field (`config.port`), an array element. This is the gain over `requires`, whose facts stop at field paths (D102, out of scope there).
- **Where it is read.** `findOperandFact` treats a call of the unwrap function of a refined integer type as a fact source, so divisors, shift counts, `FixedArray` indexes, `requires` arguments and `ensures` returns accept it. `const n = Port.toInt(port)` (and `let` until assigned) seeds `n` with it, as `seedResultLocal` seeds the result of an `ensures` function.
- **The fact is the hull** of the items, built as `ensures` facts are: each comparison refines, a literal is its own interval, an or-pattern joins its alternatives, `!= 0` gives non-zero and another `!= c` gives nothing. `Port` gives `1 <= n <= 65535`, so `total / Port.toInt(port)` needs no check. A `string` refinement gives no fact: the prover has no string facts.
- **Rejected: a `match` over the literal set is exhaustive** (`match (Method.toString(m)) { "GET" => ..., "POST" => ... }` without `_`). It needs the match matrix to know refined unwraps. Later, if users ask.

**4. `Shape` and `Json.decode`.** A derived `Shape.fromValue` decodes the base, then calls `check`. A value that fails is `Err`, with the path rules of `std/shape`: `Json.decode<Config>(text)` gives `Err(".port: 70000 does not satisfy Port (>= 1 && <= 65535)")`, a string value is quoted (`"PUT" does not satisfy Method ("GET" | "POST")`). `toValue` is unchanged. This is the standard-schema behavior (a failed refinement is a decode issue with a path, never a panic). The error stays one string, as every `Shape` error is today; a list of issues would change the `Shape` trait for every type, a separate decision.

**5. Generics, derives, diagnostics.**

- **Generics.** A distinct type takes no type parameters, so a refinement is never generic. A refined type is an ordinary type argument (`Array<Port>`, `Option<Port>`). Generic code cannot build a `T` from a base value, so it cannot break the refinement; it calls `Shape.fromValue<T>`, which checks. A generic body learns no fact, since it never unwraps `T`. A bound cannot name a refinement.
- **`derives`.** Equatable, Hashable, Ordered and Show use the base (D108) and build no value, so they are unchanged. Only Shape changes (part 4).
- **Codes.** E1220 a malformed `requires` on a distinct type (parse: no item, `&&` with nothing after it, `requires` before the trait lists). E1221 a base that cannot be refined. E1222 an item that does not fit the base. E1223 an unproven `from`. E1224 to E1239 stay free. Each message prints the items as written, so the failed predicate is named.
- **Tools.** `fmt`, `astdump`, `narrac query` signatures (`tools/query/signature.nra:210`) and hover print the `requires` list after the trait lists.

**Cost.** Node refinement-types, size L: parser and AST field (`DistinctDecl.refinement: Array<Pattern>`), `DistinctInfo.refinement`, the item check, the `from` proof through `isValueProven`, `check` in the checker, emitter and `@const` evaluator, the unwrap fact in `findOperandFact` and the result seed, the `derives Shape` change in `check/traits/derive-shape.nra`, `fmt`, `astdump`, query, trivia, SPEC and README. About 700 to 900 lines of compiler (estimate). No runtime cost for a type without `requires`; `check` costs one test per call. Programs without refined types check as before, so `emit selfhost` should not move.

**Rejected.**

- **`Port.from(raw): Option<Port>` as the only constructor** (the inbox draft). A literal port needs a `match` around a value the compiler already knows, and adding `requires` to an existing type would change the type of every `from` call. With `from` proven, callers that pass literals or checked names keep compiling, and only the others move to `check`.
- **A condition with a subject** (`requires value >= 1 && value <= 65535`). It invents a name no one declares, and conditions are integer-only, so `Method` could not be written.
- **Any boolean predicate** (`requires Str.length(value) > 0`). The prover has no facts about calls, so `from` could never be proven and every value would need `check`. A later extension could allow call predicates with `check` only.
- **Struct, enum and array bases** (`distinct type Wide = Rect requires { width: > 0 }`). The prover accepts such patterns in `ensures`, but the runtime test needs comparison patterns in the match emitter, and callers would learn no field facts. Later.
- **Literal conversion by expected type** (`const port: Port = 8080`). Distinct types have no implicit conversion, and it would be the only one.

**Open for the maintainer.** (1) Proven `from` plus `check`, or `from` returning `Option`: recommended proven `from` plus `check`. (2) The name `check` or `tryFrom`: recommended `check`. (3) Integer and `string` bases only at first: recommended yes.

**Built** (node refinement-types, 2026-11-13). As decided, with these details. A top-level `const` and a struct field default may now call any distinct type's `from` (they were E0192 and E0106 for every distinct type; part 2 assumed they worked). After `&&` the list may go on on the next line only before a comparison or a literal; a second `requires` (on the same line or the next) is E1220. E0321 names the hidden function (`Port.check is not available outside module ...`), and E0322 lists `check` only for a refined type. A `!= c` item with `c != 0` adds no fact. The check emits the items as one C condition with `lstr_eq` for string literals; the `@const` evaluator runs the same tests. Opaque refined types print no `requires` list in `narrac query` signatures, as they print no base.
## D117. A `uses` list inside a type takes one effect or a list in parentheses

Status: Approved by the maintainer, 2026-11-13, with every recommendation of the spike. Built by node uses-list-syntax, 2026-11-14.

Decision: in a type (a function type or a `Generator<T>` or `Coroutine<In, Out>` type), `uses` takes one effect name, or a comma list in parentheses: `() => int uses io`, `() => int uses (io, alloc)`, `Map<Generator<int> uses (io, alloc), int>`. A function declaration's own list, after its parameters and result type, stays a bare comma list: `function f(): int uses io, alloc {`. Parentheses are not valid there. The bare comma list in a type is removed, with no migration path. A `,` after a type's one effect always ends the type, so a trailing comma after `g: Generator<int> uses io` in a parameter list is valid.

- **Reason.** Today `parseUsesList` (`selfhost/src/parser.nra`) takes every `, name` after `uses` as another effect. `Map<Generator<int> uses io, int>` parses as one type argument with effects `io, int` (`narrac parse` prints `uses=io,int`, and the checker then reports `Map takes two type arguments`). `#[Generator<int> uses io, Array<int>]` fails with `expected "]", found "<"`. A function type with unnamed parameters, `(() => int uses io, int) => int`, gets effects `io, int`. In a parameter list a guess (`isParamAfterComma`) ends the list before `name:`, so a trailing comma fails with `expected a name, found ")"`, and `narrac fmt` drops the trailing comma after such a parameter to avoid it (`endsWithUses` in `tools/fmt/expressions.nra`).
- **Reason.** `function f(): () => int uses io, alloc {` gives both effects to the result type and none to the function. With the new rule the result type gets `io` and the `, alloc` is an error, so the two lists can no longer be confused. D78's cost case reads plainly: `(): Generator<T> uses (io, alloc) uses alloc`.
- **Reason.** A declaration's list ends at `{`, a newline or `requires`, so it has no ambiguity and keeps the familiar form (Java's `throws A, B`). Parentheses after `uses` in a type follow Swift's typed throws, `throws(E)`, and read like a parameter list.
- **Measured** (`narrac parse` over every `.nra` file that parses, at `feat/batch-13`): declaration lists 2991, 447 with more than one effect, none change. Type lists 250, 27 with more than one effect: 0 in `selfhost/src`, 0 in `std/src`, 2 in `selfhost/tests/src/registry.nra`, 25 in `testdata`. So the compiler source needs no change and no seed step; the test runner is built by the compiler under test and changes with it.
- **Display.** Every printed type uses the new form, so a type in a message, a dump, `narrac query type-of` or a hover can be pasted back into code: `expected Generator<int> uses (E, alloc), found ...`. A declaration's effect list (the `uses a, b` line of a hover, the `effects:` line of `query`, `query signature` of a declaration) stays bare. `narrac fmt` prints `uses io` for one effect, also when written `uses (io)`, and `uses (io, alloc)` for more, on one line, and always writes the trailing comma of a broken parameter list.
- **Codes.** E1240 (parser): a `,` after a type's one-effect `uses` where the list cannot go on, after a declaration's result type (`function* lines(): Generator<string> uses io, alloc {`) or in a parameter list before a name with no `:`. It has no automatic fix, because the old form gets none. E1241 (checker): an effect name (`io`, `alloc`, `unsafe` or an effect variable in scope) used as a type, as in `Map<Generator<int> uses io, alloc>`; when the type before it ends in `uses`, the message says to write `uses (io, alloc)`. Both are plain grammar errors a new user can write, not migration errors. E1242 to E1249 are free.
- **Rejected: `+` between effects** (`uses io + alloc`), in every position. One form everywhere, but it changes the 447 declaration lists, 87 of them in seed-compiled `selfhost/src` and `std/src`, which needs a seed update between accepting `+` and removing `,`. `+` is no type operator in TypeScript, and `|` would read as "io or alloc".
- **Rejected: effects before `=>`** (`(x: int) uses io, alloc => int`). The list ends at `=>`, but generator types have no `=>`, and declarations write effects after the result type.
- **Rejected: parentheses always in types** (`uses (io)`). The one-name form has no ambiguity, and 223 type lists have one effect, 12 of them in seed-compiled source.
- **Rejected: parentheses also allowed on a declaration's list.** Two spellings of the same list. fmt could normalize them, but the grammar is smaller with one.
- **Cost.** One more rule to learn: parentheses for two or more effects in a type, none on a declaration. 27 test sources, about 19 goldens (`.err`, `.fmt`, `typesdump`, `query`), D78's and SPEC's generator examples, and the guide change. `isParamAfterComma` and the fmt trailing-comma exception go away.
## D113. Regions are dropped

Approved by the maintainer, 2026-11-13: regions are dropped (spike regions-plan). This record replaces D48 and D100's design for regions. SPEC section 6 "Regions" is removed, and node regions is dropped. The codes E1270-E1279 are retired.

Measured with D100's prototype (`roadmaps/selfhost/nodes/regions-design/prototype/variant.py`, patched to match the current `narra_free`; the patched copy is in `roadmaps/selfhost/nodes/regions-plan/prototype/`). Apple M2, 8 GB, macOS 27, compiler from `selfhost/bootstrap.sh`, `cc -O2 -DNARRA_RELEASE`, median of 5 alternating runs, load average 3.6 to 4.9, instructions retired from `/usr/bin/time -l`. Every variant emits the same C as the base compiler, except the one that skips counts.

| variant | `emit selfhost` | peak | `fmt --check selfhost/src` | peak |
| --- | --- | --- | --- | --- |
| base: size-class free lists (fast-alloc) | 3.03 G | 184 MB | 11.49 G | 40 MB |
| plain `malloc` and `free` | 5.25 G | 171 MB | 16.91 G | 35 MB |
| bump, counts kept, `free` does nothing | 3.08 G | 569 MB | 11.95 G | 625 MB |
| bump, counts kept, no drop walk | 2.81 G | 638 MB | 11.57 G | 756 MB |
| bump, no retain and no release | wrong output | | 11.32 G (3 runs) | 400 to 543 MB |
| sign check on retain and release, free lists | 3.09 G | 185 MB | 11.52 G | 40 MB |

One `emit selfhost` makes 9.76 M allocations (487 MB), 659 K reallocs, 38.3 M retains, 42.9 M releases and 6158 copies on write.

1. **D100's numbers no longer hold (question 1).** The compiler got 3 times faster since D100 (9.27 G to 3.03 G), and the free lists made allocation as cheap as bumping a pointer: a region that keeps counts is 1.7% slower on `emit selfhost` and 4% slower on `fmt --check`, at 3 to 15 times the peak memory. Skipping the drop walk gains 7% on `emit` and nothing on `fmt`. D100's 31% bound came from skipping all counts; that variant now makes the compiler report false shared-write errors on its own source (`check.nra:1334`: a loop over `checker.instanceTypes` relies on copy on write), so skipping counts is not safe and has no valid bound on the compiler. On the formatter alone, which still runs without counts, it gains 1.6%. The one realistic use D100 named, `formatSource` per file, gains at most 1.6%.
2. **What goes.** SPEC section 6 "Regions", the word "regions" from the runtime line of section 11 ("Output is C"), and D48, which this record replaces. Bulk freeing of a large structure is already covered: frees can be spread out (section 6), and `std/arena` (section 6 "Graphs", node std-arena, not built) frees all its slots at once.

- **Reason.** No measured use gains more than the noise, and every variant costs memory. The safe design, counts kept, removes the only source of gain D100 found.
- **Cost.** A SPEC feature goes away, and code with a clear end keeps freeing value by value. Nothing in the repo used regions.
- **Rejected: building regions with counts kept.** The design that would have been built: region objects keep their counts, a tag in the block header makes `narra_free` a no-op on region blocks, a write inside a region copies any older block first so older blocks never point into the region, identity objects (Cell slots, task frames) always live on the heap, and the result is copied out with one generated copy function per boxed type. One error for a write to a captured `let` or `mutable` parameter, and one for a generator in the result. About 1500 lines over three nodes for a 1.7% to 4% slowdown.
- **Rejected: D100's negative counts.** The compiler's own code depends on copy on write in places D94 accepts; a region that skips counts gives wrong results.
- **Rejected: region objects with the drop walk skipped (7% on `emit`).** A heap value held by a region container then needs a store list, and `fmt` gets 0.7% slower.

## D119. Feature review: what changes before release

Decision (maintainer, 2026-11-14), from the feature-review debate (`roadmaps/selfhost/debate/feature-review/debate.md`). Each accepted item is an outline node; nothing here is built yet.

- **Adopt field shorthand.** `Point { x, y }` means `Point { x: x, y: y }` in struct literals, as in TypeScript. This reverses the D26 item that rejected literal shorthand. `narrac fmt` keeps what was written; it does not rewrite `x: x` to `x`. Node field-shorthand.
- **Keep `Coroutine<In, Out>`, remove the overload.** Two-way generators stay: they are the only way to send a value into a generator, and async generators (D110) are one-way. The two-argument `Co.resume(mutable co, value)` becomes `Co.send(mutable co, value)`, so no function is chosen by argument count (D12 has no exception left). Node coroutine-send.
- **Remove `lazy` and `std/lazy`.** A `lazy` body may only allocate (E1034), so it is a pure computation deferred to its first force: the job of `@const` (D105), which runs at compile time, costs nothing at run time and turns a panic into a compile error at the constant. Non-scalar constants are already built on first use behind a getter (D61). What `lazy` covers beyond `@const` is the evaluator's gaps, which node const-functions-std closes. E1032 to E1035 are retired. Node remove-lazy.
- **Every build monomorphizes.** SPEC sections 11 and 12 drop the unbuilt layout tables, `@specialize`, `compact`, `.nrai` interface files and TCC debug builds; node layout-tables is dropped. Text only.
- **Benchmark `@inline` before keeping it.** A spike measures `@inline` on a quiet machine; if the gain is inside the noise, a follow-up removes it (about 830 compiler lines). Node inline-benchmark.
- **A stepped range in `std/range`.** `Ranges.stepped(start, end, step)` covers counting down and strides; a constant step of 0 is a compile error, a run-time step of 0 gives an empty range, so it never panics. Node range-step.
- **Rejected: integers in template holes.** `${count}` for an `int` would make holes the one place a value becomes text by itself, and the same argument then covers floats, `bool` and enums. That is an implicit conversion (D12, D26); holes stay `string`.
- **Rejected: `narra:` module paths for std.** `std` is a reserved package name, so `std/int` cannot collide with a package. The switch would rewrite 1,985 imports in 828 files and need two seed steps for a cosmetic gain.
- **Not taken up: removing bare block expressions and `if` as a value.** They stay.
## D118. Std modules for the tool layer: iterator, arena, unicode, args, toml, regex, terminal

Approved by the maintainer, 2026-11-13, with every recommendation of the spike (std-design): narrac drops single-dash long flags, TOML dates are `Value.Text`, `TomlError` is a struct, `Regexes.checked` is const-only, the alias is `Regexes`, normalization is its own node, and narrac-args and manifest-toml follow the batch.

Decision: seven std modules, each a Narra source file in `std/src/`. Only `std/terminal` needs runtime C. Names follow TypeScript and Node where they have one. Bad input is a `Result` or an `Option`, never a panic (D92). Every call is written out (D12): no methods, no pipe, no callbacks the caller did not pass. Measurements: Apple M2, macOS 27, `-release` builds of the batch-14 seed; programs in `roadmaps/selfhost/nodes/std-design/log.md`.

1. **`std/iterator` (alias `Iterators`).** Lazy operators are generator functions that return a `Generator`: `map`, `filter`, `flatMap`, `take`, `drop`, `takeWhile`, `dropWhile`, `enumerate` (yields `#[int, T]`), `zip` (yields `#[A, B]`, ends with the shorter), `concat`, `chunk` and `window` (yield `Array<T>`). Eager operators run the source to the end or to the first answer: `reduce(source, combine, initial)` (the argument order of `Iterator.prototype.reduce`), `toArray`, `forEach`, `some`, `every`, `find` (an `Option`) and `count`. The `Arrays.*` functions stay as they are.
   - **Callbacks.** A lazy operator stores its callback in the generator, so the parameter is `escaping` and its closure cannot capture a `let`. An eager operator takes a non-escaping callback, which can. Both take one effect variable that covers the source and the callback: `function* map<T, U, effect E>(source: Generator<T> uses E, escaping transform: (value: T) => U uses E): Generator<U> uses E`. This compiles today.
   - **Bad sizes.** `take` and `drop` treat a negative count as 0. `chunk` and `window` return `Option<Generator<Array<T>>>`, `None` when the size is below 1, as `Ranges.stepped` does for a zero step.
   - **Consuming.** An operator takes its source by value. `for ... of` and `Co.resume` inside the operator work on the operator's own copy, so the caller's binding does not move: after `const head = Iterators.take(lines, 10)`, a loop over `lines` starts from the first line again and redoes its work. To take a few items and go on from there, resume the generator by hand with `Co.resume(mutable lines)`.
   - **Cost per stage (measured).** 20 million integers summed: a plain `for` loop 9 ms, the same loop over a generator 63 ms (3.0 ns per item), one `map` stage on top 111 ms (2.4 ns more per item), `map` and `filter` 172 ms (2.8 ns per stage per item). Each stage is one generator resume and one indirect call. `@inline` cannot help, because a generator cannot be inlined (E1031). The cost is small next to the work of a stream of lines or tokens; tight numeric loops keep plain `for` loops.
   - **No pipe.** Nested calls read inside out, as D12 says; name the stages with `const`. A pipe operator is a language question for phase p3-review, not for this module.
2. **`std/arena` (alias `Arenas`).** `Arena<T>` and `Handle<T>` are opaque structs. A handle is a slot index and a generation, and derives `Equatable`, `Hashable` and `Show`, so it works as a map key. Functions: `create()` (the element type comes from the expected type or `Arenas.create<Node>()`), `insert(mutable arena, value): Handle<T>`, `get(arena, handle): Option<T> from arena`, `set(mutable arena, handle, value): bool`, `update(mutable arena, handle, change): bool`, `remove(mutable arena, handle): Option<T>`, `contains`, `size`, `clear(mutable arena)` and `entries(arena): Generator<#[Handle<T>, T]>`. A removed slot drops its value at once and goes on a free list; reusing it adds 1 to its generation, so an old handle gets `None` and `false`. `clear` keeps the slots and raises every generation. The arena is a value: copying it copies the slots on the first write, like an array. Pure Narra over `Array`; a prototype with a generic phantom `Handle<T>` used as a map key passes the leak check.
3. **`std/unicode` (alias `Unicode`).** Unicode 17.0.
   - **Functions.** `graphemes(text): Generator<string>` (extended grapheme clusters, UAX #29; each cluster is a slice of `text`), `graphemeCount(text): int`, `toUpperCase` and `toLowerCase` (full mappings with the unconditional rules of SpecialCasing and the final sigma rule; no locale, as JavaScript without a locale argument), `foldCase(text)` (full case folding, for comparing without case), `displayWidth(text): int` (terminal columns per cluster: East Asian Wide and Fullwidth are 2, marks and zero-width characters 0, emoji presentation 2), `normalize(text, form: NormalForm): string` and `isNormalized(text, form): bool` with `enum NormalForm { NFC, NFD, NFKC, NFKD }`.
   - **Tables are Narra source holding string literals.** A generator program (`scripts/unicode/generate.nra`, run with `narrac run`) reads the UCD files from a folder given on the command line and writes one source module with each table as a string constant of fixed-width ASCII records. Lookups do a binary search with `Str.byteAt`, with an ASCII fast path. The generated module is committed with the Unicode version and the hashes of its input files in its header; the UCD files are not.
   - **Measured.** A top-level `const TABLE: Array<int>` of 6,000 literals takes 52 s to build (1.4 s in narrac, the rest in clang on the D61 getter's 6,000 stores) and 235 KB of code. A 120,000-character string constant builds in 0.15 s and adds 112 KB, the size of the text. Literal arrays are not an option at Unicode sizes.
   - **Size (estimated from the counts in Unicode 13 through Python's `unicodedata`).** Grapheme break properties about 10 KB, case mappings and folding about 20 KB (1,485 code points change in upper case, 1,393 in lower case), display width about 3 KB, normalization about 70 KB (2,061 canonical and 3,675 compatibility decompositions, 549 combining-class ranges). Tree shaking leaves out the tables a program does not reach. Every std source is embedded in narrac (`std/source/text.nra`), so narrac and the seed grow by about 110 KB of text.
   - **Tests.** `GraphemeBreakTest.txt` is committed under `testdata/unicode/` (Unicode License v3 allows it, with its notice), and a sample of `NormalizationTest.txt` (part 0 and part 1 lines up to a size cap).
4. **`std/args` (alias `Args`).** Declarative: the program writes its command line as data, and one call parses it. The model is Node's `util.parseArgs`, with subcommands and help added.
   - **Types.** `struct Command { name: string, summary: string = "", flags: Array<Flag> = [], positionals: Array<string> = [], rest: Rest = Rest.None, commands: Array<Command> = [] }`. `struct Flag { name: string, short: string = "", value: string = "", repeated: bool = false, help: string = "" }`: an empty `value` is a flag without a value, any other text names the value in the help (`--output <path>`). `enum Rest { None, Positionals, Raw }`: extra positionals are an error, are collected (flags after them still parse), or end the flags (everything after the declared positionals is kept as written, for `narrac run file.nra args...`).
   - **Parsing.** `Args.parse(command, arguments): Result<Parsed, ArgsError>`, with `arguments` as `run` receives them (the program name first). Syntax: `--name`, `--name=value`, `--name value`, `-x`, `-x value`, `-xvalue`, bundled `-abc` for flags without a value, `--` ends the flags, and a lone `-` is a positional. A long name is never written with one dash. `-h` and `--help` are added to every command.
   - **Reading.** `Parsed` holds the command path (`["narrac", "build"]`), the flags and the positionals. `Args.has(parsed, name): bool`, `Args.value(parsed, name): Option<string>` (the last one given), `Args.values(parsed, name): Array<string>`, `Args.positional(parsed, name): Option<string>`, `Args.rest(parsed): Array<string>`, `Args.commandPath(parsed): Array<string>`.
   - **Errors.** `enum ArgsError { UnknownFlag(name), MissingValue(flag), UnexpectedValue(flag), Repeated(flag), UnknownCommand(name), MissingCommand(path), MissingPositional(name), ExtraPositional(text), Help(path), BadSpec(reason) }`. `Help` is how `--help` comes back, as clap does: the caller prints `Args.help(command, path)` and exits 0. `BadSpec` reports a spec mistake (two flags with one name, a short name longer than one character) on every parse, so the first test of the program finds it. `Args.formatError(error): string` gives the message line with a hint (`unknown flag --relase; did you mean --release?`).
   - **Help.** `Args.help(command, path): string` writes the usage line, the summary, the flags in two aligned columns and the subcommands. No wrapping, so no terminal width is needed.
   - **How narrac uses it.** `main.nra` declares one `Command` with every subcommand. `driver.nra`'s `parseOptions`, `fmt`'s and `query`'s loops go away, and the usage text is generated. narrac today takes Go-style single-dash long flags (`-release`, `-o`); with std/args it takes `--release` and `-o`. Two scripts use `-release` (`scripts/test.sh`, `bench/run.sh`) and change with it, with no shim. The seed embeds the std sources, so narrac can import `std/args` only after the seed update that brings it. The move is its own node after that update.
5. **`std/toml` (alias `Toml`).** TOML 1.0 into the `Value` of `std/shape`, like `std/json` (D83).
   - **Functions.** `parse(text): Result<Value, TomlError>`, `stringify(value): Result<string, string>`, `decode<T: Shape>(text): Result<T, string>`, `encode<T: Shape>(value): Result<string, string>` and `formatError(error): string`. `struct TomlError { line: int, column: int, reason: string }`; `formatError` gives the JSON form `<line>:<column>: <reason>`. The error is a struct because a tool must place it in its own file (narrac reports `narra.toml` errors at a line).
   - **Mapping.** A table is `Record`, keeping the order of the file; an array is `List`; an integer `Int` (all of TOML's 64-bit range fits); a float `Float` (`inf` and `nan` too); a string or a boolean `Text` or `Bool`. A date, time or date-time becomes `Text` with its RFC 3339 text, since `Value` has no date. `stringify` fails on `Null` and on a root that is not a `Record`, which TOML cannot write. It writes the plain keys of a table before its sub-tables, a `List` of `Record`s as `[[name]]` tables, quotes keys that are not bare, and loses comments and layout.
   - **How `manifest.nra` moves.** `parseManifest` calls `Toml.parse` and reads `package`, `link` and `[[binary]]` from the `Value`. Any syntax error becomes one code, E1340 (`narra.toml: <line>:<column>: <reason>`); the line-based errors E0405, E0406 and E0408 are retired, and E0409 stays for a value of the wrong type. Like std/args, this waits for the seed update and is its own node.
6. **`std/regex` (alias `Regexes`; the type is `Regex`).** The syntax of JavaScript regular expressions, limited to what a linear-time engine can run.
   - **Syntax.** Literals and escapes, `.`, classes (`[a-z]`, `[^...]`, `\d`, `\w`, `\s` and their negations, ASCII as JavaScript without the `u` flag), `\u{...}`, anchors `^`, `$`, `\b`, `\B`, groups `(...)`, `(?:...)`, `(?<name>...)`, alternation, `*`, `+`, `?`, `{n}`, `{n,}`, `{n,m}` (at most 1000) and their lazy forms. Flags are written in the pattern as RE2 does: `(?i)`, `(?m)`, `(?s)`; `(?i)` folds ASCII letters only in this version. Back references and lookaround are compile errors of the pattern, and the message says the engine is linear-time.
   - **Engine.** A Pike VM over the code points of the text, in Narra: time linear in the text times the pattern, leftmost-first matches with captures, as RE2. A pattern that starts with a literal searches for it with `Str.indexOf` first.
   - **Functions.** `compile(pattern): Result<Regex, RegexError>` with `struct RegexError { position: int, reason: string }`; `test(regex, text): bool`; `find(regex, text): Option<Match>` and `findFrom(regex, text, start)`; `findAll(regex, text): Generator<Match>` (`matchAll`); `group(match, index): Option<string>` and `namedGroup(match, name): Option<string>`; `replace` and `replaceAll(regex, text, replacement)`, where the replacement is plain text with no `$1` expansion; `replaceWith(regex, text, change)` with a non-escaping callback that gets the `Match`; `split(regex, text): Array<string>`. `struct Match { start: int, end: int, text: string }` plus its groups. Offsets are byte offsets, as `Str.indexOf` returns.
   - **Patterns checked while compiling.** `Regexes.checked(pattern): Regex` is an `@const` function: in a top-level constant (`const WORD = Regexes.checked("[a-z]+")`) the compiler runs it (D105), and a bad pattern stops the evaluation with E1053 and the pattern error. Called anywhere else it is E1360, so it never panics at run time. The compiled program is a struct of arrays, which the D105 writer puts into the C. This needs the evaluator to run the std modules the engine uses (`std/char`, `std/option`, `std/result` and `std/regex` itself). If D114 adds tags, a `re` tag can call `checked` later.
7. **`std/terminal` (alias `Terminal`).**
   - **Detection.** `enum Stream { Stdin, Stdout, Stderr }`. `isTerminal(stream): bool uses io` (`isatty`), `columns(stream): Option<int> uses io` (`ioctl` with `TIOCGWINSZ`; `None` when the stream is not a terminal), and `useColor(stream): bool uses io`: false when `NO_COLOR` is set and not empty, true when `FORCE_COLOR` is set to anything but `""` or `"0"`, false when `TERM` is `dumb`, and otherwise `isTerminal(stream)`.
   - **Styles.** Plain functions that always add the codes, with no effect beyond `alloc`, so they work in tests and `@const` bodies: the picocolors names `bold`, `dim`, `italic`, `underline`, `inverse`, `strikethrough`, `black`, `red`, `green`, `yellow`, `blue`, `magenta`, `cyan`, `white`, `gray` and the `bg` forms (`bgRed`). Each closes with its own reset code (22, 23, 24, 27, 29, 39, 49), and reopens the outer style after an inner close, so `` bold(`${red("x")} done`) `` keeps the bold after the red ends. `style(text, Style)` takes `struct Style { foreground: Color = Color.Default, background: Color = Color.Default, bold: bool = false, ... }` with `enum Color { Default, Black, ..., BrightWhite, Ansi256(index: u8), Rgb(red: u8, green: u8, blue: u8) }`. `stripStyles(text)` removes the SGR sequences. The caller decides: `const color = Terminal.useColor(Stream.Stderr)`, then style only when it is true.
   - **Width of text** is `Unicode.displayWidth`; `std/terminal` does not import `std/unicode`.
   - **Tags.** This module ships no tagged-template tag in this batch. If D114 adds std tags, a style tag can wrap these functions later without changing them.
8. **Runtime C.** Only `std/terminal`: `isatty` and `ioctl` behind `std/internal/terminal`, in `selfhost/runtime/std_terminal.c`. `std/unicode` needs none (tables are string constants), and neither does `std/regex` (the engine is Narra). `std/iterator`, `std/arena`, `std/args` and `std/toml` are pure Narra over existing modules. Environment variables come from `Env.get`.

- **Codes.** E1300-E1399: E1300-E1309 std/iterator, E1310-E1319 std/arena, E1320-E1329 std/unicode (E1325-E1329 for normalization), E1330-E1339 std/args, E1340-E1349 std/toml and narra.toml (E1340 is the TOML syntax error of a manifest), E1350-E1369 std/regex (E1350-E1359 the engine, E1360-E1369 the compile-time check; E1360 is `Regexes.checked` outside a constant), E1370-E1379 std/terminal, E1380-E1399 free.
- **Built** (batch-14). The modules differ from the text above in these points:
  - std/regex: the yes-or-no function is `matches`, not `test`, because `test` is a keyword. Each pass of a repeat clears the captures inside it, as in JavaScript. A program whose length times its slots is above 1,000,000 is a pattern error. `Regexes.formatError(error)` writes `<position>: <reason>`, like `Args.formatError` and `Toml.formatError`.
  - std/terminal, std/args and std/iterator first shipped with three workarounds: `Style` colors as `Option<Color>` with no `Color.Default`, no default for `Command.rest`, and a `uses alloc` source for `chunk` and `window`. After batch-13 merged (constructor-field-defaults, effect-var-nested-result) they follow the text above: `Style { foreground: Color = Color.Default, ... }`, `rest: Rest = Rest.None`, and `chunk<T, effect E>(source: Generator<T> uses E, size: int): Option<Generator<Array<T>> uses (E, alloc)> uses alloc`, the same for `window`. `Color.Default` adds no code in `style`; `Some(Color.Red)` was one wrapper more for every colored field.
  - std/iterator: a value of the bound type `Option<Generator<...> uses (E, alloc)>` cannot be passed on as an `Option` to a parameter (E0119, the nested bound type matches no written type), and a message prints it without its effects. Match the `Option` where it is made and pass the generator inside, which works.
  - std/arena: `remove` returns `copy(old)`. The checker counts the value read from the slot as shared with the `mutable arena` parameter (E0976 without the copy). The slot already holds `None`, so the copy only adds a reference.
  - Size: narrac grows by 333,664 bytes (about 7.8%), not the 110 KB estimated above. The Unicode tables are 92 KB, and the other sources add the rest.
- **Reason.** Each module is ordinary Narra over what exists: generators, `Value` and `Shape`, `@const`, `Env.get`. Only two C calls are new. The names are the ones TypeScript programmers already know (`toUpperCase`, `normalize`, `matchAll`, `util.parseArgs`, picocolors), and every failure is a value the caller can match.
- **Rejected: a backtracking regex engine.** It runs some patterns in exponential time, which a lint rule over user code cannot allow. Back references and lookaround are what it costs.
- **Rejected: a C regex engine (POSIX `regcomp` or a vendored RE2).** POSIX has a different syntax and backtracks on some systems; RE2 is C++.
- **Rejected: Unicode tables as C data or as literal Narra arrays.** C data needs runtime text and two seed updates for each Unicode version; literal arrays take minutes in clang (measured above).
- **Rejected: an args builder (`Args.flag(mutable spec, ...)` calls).** The spec is data, so it can be a top-level `const`, and help and errors come from one value.
- **Rejected: decoding arguments straight into a struct through `Shape`.** Flag names like `emit-c` do not match field names, and a hidden mapping between the two would be a second naming rule.
- **Rejected: a `Date` variant in `Value` for TOML.** It changes every exhaustive `match` on `Value` and `std/json`, for a type no manifest uses.
- **Rejected: style functions that check the terminal themselves.** They would need `io`, and tests could not compare styled output.
- **Cost.** About 4,500 lines of Narra and 60 lines of C over the builds (estimate: iterator 300, arena 200, unicode 600 plus the generated tables and the generator, args 700, toml 900, regex 1,500, terminal 300). narrac grows by the embedded sources and the Unicode tables (about 110 KB). A lazy stage costs about 2.5 ns per item. `stringify` of TOML loses comments, so a tool that edits a manifest rewrites its layout. Regex case folding is ASCII only until a later node.
- **Open for the maintainer** (each with the recommendation). (a) narrac drops single-dash long flags (`-release` becomes `--release`): yes. (b) TOML dates as `Text`: yes, rather than a `Value` variant. (c) `TomlError` is a struct while `std/json` keeps its string error: yes. (d) A std function allowed only in a constant (`Regexes.checked`, E1360): yes. (e) The alias `Regexes`, since an alias may not equal the type name `Regex`: yes. (f) Normalization (about 70 KB of tables) in this batch as its own node, landing last: yes. (g) The narrac and `manifest.nra` moves onto `std/args` and `std/toml` as nodes after the batch seed update: yes.

## D120. Remove `@inline`

Decision (maintainer, 2026-11-14), after the benchmark of node inline-benchmark (`roadmaps/selfhost/nodes/inline-benchmark/outcome.md`). Supersedes the `@inline` item of D119 (benchmark first, remove if no gain), the **Inline** bullet of D95 and the `@inline` amendments recorded under D95 for batch 11 (node inline). Those records stay as they are.

- **Why.** The benchmark ran `Options.map`, `andThen`, `orElse` and `withDefault` 100 million times in one loop. With `@inline` and without it the run took 1911.5 million instructions, and clang -O2 inlines the small functions anyway. The bench programs and the compiler itself call no `@inline` function, and their C is the same either way. The only users were three std functions that nothing in the repository calls. The feature cost about 830 lines of compiler (`inlining.nra`, `emitinline.nra`), two error codes and a second emitter path with its own labels.
- **What goes.** The `@inline` attribute, E1030 and E1031, the inliner and its emitter state, the SPEC text, and the samples that tested it. E0990 stays for the other attributes. A program that writes `@inline` gets the parser's unknown-attribute error, with no migration message.
- **What stays.** `map`, `andThen` and `orElse` in `std/option` keep their signatures and results. An arrow passed to them takes the non-escaping closure path: its environment is on the caller's stack and costs no allocation (D46 and SPEC section 2). An `@inline` function used as a value already had an ordinary C function.
- **Limit of the evidence.** The benchmark used small bodies that clang inlines by itself. A callee that clang refuses to inline could differ; no such function existed.

## D122. C libraries: `@export(C)` functions, copied strings, a guarded entry per export, shared and static output

Decision (spike c-abi-design, 2026-11-15). It settles C interop step 2 of SPEC section 9 and is the base of D123 (C libraries, Node addons, wasm glue). Narra follows Go's `-buildmode=c-shared` and Rust's `cdylib` with `extern "C"`: the library is a flag of the build, the manifest has no library table, and the language gets one attribute. Two proofs were run on an Apple M2 with zig 0.17.1, wasmtime 50.0.1 and Node 26.12.1, load average 8 to 10. Scratch files: `/private/tmp/claude-501/c-abi-design/`.

| measured | result |
| --- | --- |
| panic stopped by a `setjmp` guard around an export body, using the real `runtime.h` (`guard.c`), 1000 calls, every odd call panics | process alive, 500 messages returned, the next call returns the right value; 1000 allocations (2 per panic) stay live |
| cost of the guard on macOS, 10 million calls (`cost.c`) | `setjmp` 315 ns per call, `_setjmp` 6.8 ns per call |
| reactor module `zig cc -target wasm32-wasi -mexec-model=reactor` with a guarded export, `narra_alloc` and `narra_free` (`reactor.c`) | exports are `memory`, `_initialize` and the four named functions, no imports; Node 26 and `wasmtime run -W exceptions=y` both run it; after a caught panic the next call works |
| the same reactor built with the legacy exception model (the default of zig 0.17.1) | wasmtime 50 refuses it: `legacy_exceptions feature required for try instruction`. `-mllvm -wasm-use-legacy-eh=false` fixes it |
| link of a program that uses `setjmp` on wasm with zig 0.17.1 and `-lsetjmp` | `undefined symbol: __c_longjmp` until the program defines the tag with `__asm__(".globl __c_longjmp\n.tagtype __c_longjmp i32\n__c_longjmp:\n")` |

1. **Ownership: strings and bytes are copied, both ways.** An exported signature may hold `string` and `bytes`. No other reference-counted type crosses in the first build (`Array`, `Map`, `Box`, structs, enums, `Option`, function values: E1621).
   - **In.** The C side passes a pointer and a length that the call only borrows. The wrapper copies them into a new Narra value, calls the function, and releases the copy when the call ends. A `string` is checked for UTF-8 first (`narra_bytes_utf8_error`, `std_bytes.c`). Bad UTF-8 is `Err` in the checked entry (item 3) and a panic in the plain entry. A borrowed view would dangle as soon as the function stores its parameter, so no view is passed.
   - **Out.** A `string` or `bytes` result is a `narra_buffer { uint8_t* data; size_t length; }` filled through an out parameter. `data` is a `malloc` copy, followed by a zero byte that `length` does not count, and is `NULL` when `length` is 0. The host frees it only with `narra_<library>_free(data)`. Memory outside the Narra heap lets any host thread free it and keeps it out of the leak count.
   - **Support functions** in every library: `void* narra_<library>_alloc(size_t)`, `void narra_<library>_free(void*)` (accepts `NULL`) and `void narra_<library>_shutdown(void)`. They carry the library name so two Narra libraries in one process do not meet at one symbol. `shutdown` is optional: it releases the constants and tasks as `main` does at exit and runs the leak check under `NARRA_CHECK_LEAKS`. No export may be called after it.
   - **Opaque handles are designed, not built.** A struct that holds strings or arrays leaves the library only as `Opaque<T>` (`std/opaque`, later node c-handles): a counted reference to a Narra value. In C it is a pointer to an incomplete struct named for `T`. Returning one gives the host one count. An exported parameter of that type only borrows it. The header gets `narra_<library>_retain_<T>` and `narra_<library>_release_<T>`. `Ptr<T>` is not used for this, since SPEC section 9 makes a `Ptr` to a counted value E0998.
   - **The C shape.** The types written in the signature decide the C types through the table below, and the header shows the result. The wrapper does only what the table lists. This is not a hidden conversion: `@export(C)` is the written request for it, as `#[napi]` in napi-rs and `#[wasm_bindgen]` are. Go passes `GoString` by value and Rust passes only C types. Narra has to take `string` and `bytes` because D123 item 3 converts them in the glue.

   | Narra | C parameter | C result |
   | --- | --- | --- |
   | `i8` to `i32`, `u8` to `u32`, `int`, `i64`, `u64`, `f32`, `f64`, `bool` | `int8_t` to `uint64_t` (`int` is `int64_t`), `float`, `double`, `bool` | the same type |
   | `Ptr<T>` | `T*` | `T*` |
   | `string`, `bytes` | `const uint8_t* name, size_t name_length` | `narra_buffer*` out parameter |
   | none | not allowed | `void` |
   | `Result<R, string>` | not allowed | status code and out parameters (item 3) |

   - **Rejected: borrowed views passed straight in.** They dangle once the function stores the value, and the checker cannot see where it goes.
   - **Rejected: `free()` on the result.** On Windows the host and the library may use different C runtimes, and a single named free function is the same on every target.
   - **Rejected: structs by value (`GoString`).** Struct passing differs between ABIs and wasm passes a struct through memory. Flat pointers and lengths are the same everywhere.

2. **Layouts: `@repr`.** SPEC section 9 is written with `@repr(C)` for structs and `@repr(u8)`, `@repr(i32)` and the other integer types for enums. D73, D95 and the error text that asks for `@repr(i32)` use it, so `@layout(C)` was an earlier name and goes out of SPEC. It matches Rust. Allowed fields of an `@repr(C)` struct: numbers, `bool`, `Ptr<T>`, nested `@repr(C)` structs, `FixedArray` of these and `@repr` enums. `char`, strings, arrays, `Option` and function values are E1610. None of this is on the path of the first build: no D122, D123 or node-addon signature uses a struct, so node c-layout stays parked with E1610-E1619.

3. **Exported functions.** `@export(C, "name")` goes on a top-level function with a body.
   - **Allowed.** Parameters and results from the table of item 1. Any effects, written as for any function (`uses io, alloc`). A C caller needs no `unsafe`, since C has no checker. The function may be private. It is a tree shaking root.
   - **Rejected.** A type parameter, an effect parameter, `async`, a generator, a `mutable` parameter (E1622), a type outside the table (E1621), a missing body, a method, or an argument other than `C` and a string literal (E1620).
   - **Names.** The C name follows the E1001 rules of extern members (an identifier, not `main`, not starting with `narra_` or `lstr_`, not a generated name). Two exports with one name, or an export with the C name of an extern member, are E1623. The Narra function is an ordinary function: Narra code calls it directly, with no wrapper.
   - **Two entries per export.** The plain entry `name` has the C shape of item 1, and a panic ends the process with the usual message and exit code 101, as Rust's `extern "C"` aborts and Go's `c-shared` stops the program. The checked entry `narra_try_name` returns `int32_t`: 0 ok, 1 `Err`, 2 panic. It adds the result as an out parameter (not for `void`) and `narra_buffer* message`, which holds the `Err` text or the panic text (`panic at <where>: <message>`) and is freed like any buffer. Both are public in the header. The glue of D123 calls only the checked entry.
   - **`Result` exports.** A function that returns `Result<R, string>` has only the checked entry, because a plain C function cannot return an `Err`. Another error type is E1621.
   - **Reason.** A host that wants C-natural calls gets them, and a host that must survive a panic (Node, wasm) pays for a guard only there.

4. **Runtime state in a library.**
   - **No start-up.** Nothing in the runtime needs `main`: the heap is static and zero-initialized, constants build on first read (D61), and each thread's async loop is created on first use. No init export exists. A library build has no `int main`.
   - **The guard.** The checked entry sets `narra_panic_jmp`, calls the body, and restores it. `narra_panic` already does `longjmp` when the pointer is set. The runtime switches every `setjmp` and `longjmp` to `_setjmp` and `_longjmp` (macros `NARRA_SETJMP` and `NARRA_LONGJMP`; plain `setjmp` on Windows and the sjlj form on wasm). A panic then also saves where it happened, next to the message. `_setjmp` costs 6.8 ns per call and `setjmp` 315 ns on macOS (signal mask system call), so the guard is only affordable with `_setjmp`.
   - **What a stopped panic costs.** The frames between the panic and the guard are not released, so what they held leaks: 2 blocks for the string in the proof. The library stays usable. The wrapper also clears `narra_draining`, and in thread mode releases the constant lock if the panic came from a constant getter. A `Shared` locked by an unwound `Shared.update` callback stays locked, and a later call on it stops with the re-entry message of D111. A panic is a bug, so Narra does not add cleanup frames. A host that cannot accept the leak treats status 2 as fatal.
   - **Host threads.** One lock per library, recursive, taken by every plain and checked entry when the output is shared, static or wasm (`NARRA_LIBRARY`), so one host call runs at a time. A host thread that calls in uses the static heap, so no per-thread heap or thread-exit hook is needed, and a program that imports `std/thread` keeps D111's thread mode inside a call. An export that calls the host, which calls an export again on the same thread, is allowed by the recursive lock. An executable that has `@export` functions takes no lock: they are callbacks on the program's own thread (the `qsort` comparator).
   - **Async.** The lock does not run the async loop, and no `async` export exists. A task that an export detaches stays in the loop of that thread, and `shutdown` drops it as program exit does. Running the loop from a call is outline node-addon-async (D123 item 5).
   - **Rejected: one heap per host thread.** It needs a registration on first call, a hook at thread end (a `pthread` key, `DllMain` on Windows), and the limit of 4096 heaps. No D123 use needs parallel calls.
   - **Rejected: abort on every panic.** It ends a Node process for a bug in one call, against D123 item 3.
   - **Rejected: a trap on wasm.** A trap leaves the shadow stack pointer where the panic left it, so the glue would have to save and restore a global, and the C test harness could not test the same path.

5. **Output.** Flags, no `narra.toml` table (Go has none, and D123 keeps the manifest free of output formats): `narrac build --emit shared-lib|static-lib|node-addon|wasm-js [--target name] [-o path]`. The library name is the package name, or the `-bin` value, and must be a C identifier (E1630). Each build writes the library file and `<name>.h` beside it.

   | target | `shared-lib` | `static-lib` |
   | --- | --- | --- |
   | macOS | `lib<name>.dylib` (`-dynamiclib`, install name `@rpath/lib<name>.dylib`) | `lib<name>.a` |
   | Linux, musl too | `lib<name>.so` (`-shared -fPIC`) | `lib<name>.a` |
   | Windows | `<name>.dll` and the import library `<name>.dll.lib` | `<name>.lib` |
   | `Wasi-Wasm32` | `<name>.wasm`, a reactor module (`-mexec-model=reactor`) | E1631 |

   - **Visibility.** Runtime and emitted functions are `static`. The only public symbols are the entries of item 3 and the support functions of item 1, marked `NARRA_API` (`visibility("default")`, `__declspec(dllexport)` on Windows, `export_name` on wasm). `nm` shows nothing else.
   - **The header** has the include guard, `extern "C"`, `NARRA_API`, the type `narra_buffer` (guarded, so two Narra headers can be included together), the status macros, one prototype per entry and the support functions. It builds with `cc -std=c11 -Wall -Werror` and as C++.
   - **Wasm reactor.** The exports are `memory`, `_initialize` (the glue calls it once), both entries of every export and the three support functions. The module imports only what the runtime needs from `wasi_snapshot_preview1`, which the glue provides. The compiler flags for the row: `-mexception-handling -mllvm -wasm-enable-sjlj -mllvm -wasm-use-legacy-eh=false`, `-lsetjmp`, and the `__c_longjmp` tag defined by the emitted C. The legacy form fails on wasmtime 50. The run needs `-W exceptions=y`.
   - **Node addon.** `<name>.node` is a shared library whose only symbol is `napi_register_module_v1` (D123 item 3), with the wrappers `static` in the same file as the entries.

6. **Cost and codes.**

   | node | changes | codes |
   | --- | --- | --- |
   | c-export-functions (M) | attribute rows, `driver/manifest/exports.nra` (signature check), `emitexports.nra` (two entries per export), roots for tree shaking, runtime (`NARRA_SETJMP`, panic location, UTF-8 check, the library lock, `shutdown`) | E1620-E1629 |
   | c-abi-export (M) | driver flag `--emit shared-lib` and `static-lib`, header writer, visibility, wasm flags | E1630-E1639 |
   | node-addon (M) | glue writer and driver output | E1640-E1649 |
   | wasm-js-glue (M) | JS and `.d.ts` writer | E1650-E1659 |
   | c-layout (M, parked) | one attribute and one check | E1610-E1619 |

   - E1620 wrong place or arguments for `@export`. E1621 type not allowed in a signature. E1622 type parameter, effect parameter, `async`, generator or `mutable` parameter. E1623 duplicate C name or clash with an extern member. E1630 library name not a C identifier. E1631 output not available for the target. E1632 no `@export(C)` function in the program.
   - `SPEC.md` section 9 loses the `@layout` text and gets the rules above. `compiler/README.md` records the runtime changes.

7. **Node-API (first build).** The glue calls `narra_try_name` as a `static` function of its own file, so a `.node` has no other symbol. A call is argument check, copy in, call, copy out.
   - **Types.** `i8`, `i16`, `i32`, `u8`, `u16`, `u32`, `f32` and `f64` are JS `number`. `int`, `i64` and `u64` are `bigint`, so no value loses digits and the source type shows the choice (an author who wants a `number` writes `i32` or `f64`). `bool` is `boolean`. `string` is `string` (lone surrogates become U+FFFD in V8's conversion). `bytes` is `Uint8Array` in and out (a `Buffer` is returned). `Result<R, string>` is `R`. No result is `undefined`. An export with a `Ptr<T>` parameter or result has no JS meaning: E1640.
   - **Errors.** A wrong argument count or type throws `TypeError` that names the parameter. `Err` throws `Error(message)` with `code` `ERR_NARRA_ERR`. A panic, stopped by the guard of item 4, throws `Error("panic at <where>: <message>")` with `code` `ERR_NARRA_PANIC`. The process continues.
   - **Later builds.** `Array<T>` as a JS array, `Option<T>` as `T | undefined` (`Option<Option<T>>` is rejected) and plain structs as objects, all by copy. Fieldless enums as their name strings. None of these needs the C layout.
   - **`.d.ts`.** `number`, `bigint`, `boolean`, `string`, `Uint8Array`, `void`. The wasm glue writes the same file.

8. **Node threads.** The runtime state is per process, not per Node environment, and calls are serialized by the library lock of item 4. A `.node` loaded in several `worker_threads` is one shared library in one process, so its globals exist once, and `napi_register_module_v1` runs once per environment. It keeps no state, so no instance data is used. An export called on a worker waits for the lock if another thread is inside one, then runs on the worker's thread with the static heap. No Narra value crosses between calls except constants, which are immutable. A host that calls an export on one thread and waits for a worker that calls an export has the usual lock-order deadlock.

9. **Wasm reactor.** The module of item 5. The glue (`wasm-js-glue`) uses these memory calls.
   - **Setup.** Instantiate with the WASI imports, call `_initialize`, then allocate one 64-byte scratch area with `narra_<library>_alloc` for the result and message buffers.
   - **Argument.** Encode the string or bytes, call `narra_<library>_alloc(length)`, write the bytes, pass the pointer and length, and call `narra_<library>_free` after the call. Re-read `memory.buffer` after every call and allocation, since memory growth detaches old views.
   - **Result.** Read `data` and `length` (two 32-bit values on wasm32) from the scratch area, decode or copy, and call `narra_<library>_free(data)`. 64-bit integers are `bigint` here too. Status 1 and 2 build the same `Error` as item 7.
   - **Engines.** Node 26 and wasmtime 50 run the module. The exception model that `-wasm-use-legacy-eh=false` writes must exist in the browser; the headless check of wasm-js-glue says which versions have it.

- **Reason.** One body per export, two C entries, and a guard only where a host asks for one match D123: C hosts keep the Rust and Go behavior, and Node and wasm get errors instead of a dead process. Flat pointers and lengths, `malloc` copies and a named free work the same on every ABI, and the host needs no knowledge of the Narra heap. Measured: 6.8 ns for the guard with `_setjmp`, against the 0.18 µs per addon call of T3.
- **Cost.** About 2,700 lines over four nodes (estimate: 700, 500, 800, 700). Every library call pays a lock (about 20 ns uncontended, estimate) and the checked entry a guard. A caught panic leaks what its frames held. The runtime changes `setjmp` for every build, so the test builds that use it (D109, `Co.resume`) change too.
- **Rejected: a `[library]` table in `narra.toml`.** The format is a build flag in Go and in D123. A table would tie the manifest to output kinds.
- **Rejected: exports that return `Result` as C structs.** One struct per `R` needs a type name in the header for each, and the status form needs none.
- **Rejected: checked entries only.** A pure function like `add` would need an out parameter and a status for C hosts that cannot panic.

Not built yet.

## D123. Narra for JS and TS: C libraries and Node addons from the compiler, npm packaging outside it

Decision (spike js-interop-design, a goal debate, revised with the maintainer's answers of 2026-11-15): Narra sits on the layer of Go and Rust. The compiler builds programs, C libraries, Node addons and wasm modules for every row of contract `targets`. It does not know about npm: no `[npm]` table in `narra.toml` and no `narrac package` command. Packaging for npm is a script owned by the package that ships, as esbuild ships Go binaries with its own scripts. narrac is the first such package. The website REPL is parked (priority later). The measurements below stay for when it comes back. Debate: `roadmaps/selfhost/debate/js-interop/debate.md`. Measurements: proofs T1, T2 and T3 in the debate's `evidence/`, on an Apple M2 (8 GB, macOS 27) with zig 0.17.1, wasmtime 50.0.1 and Node 26.12.1, load average 4 to 48 (other workers building).

The maintainer's question (2026-11-14): how would Narra serve JS and TS packages, the way Go and Rust do through esbuild and oxc, and how does the website REPL compile and run Narra. Answers (2026-11-15): either shape should work, park the REPL, write the wasm glue in narrac instead of depending on emnapi, and do not center Narra on npm packages.

| measured | result |
| --- | --- |
| `seed/narrac.c` built with `zig cc -target wasm32-wasi -O2` | builds after three runtime patches, 68 to 190 s |
| narrac.wasm after `llvm-strip` | 6.23 MB, 1.58 MB gzip, 0.99 MB brotli (native narrac 5.08 MB) |
| `check` and `emit` on hello and regex | same diagnostics, emitted C byte-identical to native |
| `check regex.nra` (211 lines) | wasmtime 0.07 s cached (native 0.01 s), Node 219 ms cold |
| fresh wasm instance and `check` per call, module compiled once (V8) | 93 to 325 ms |
| hand-written Node-API glue around emitted C (T3), `cc -shared -undefined dynamic_lookup` | 51 KB `.node`, `greet("Node")` from `require`, 176 ms per million calls |
| clang 22 in wasm (`@yowasp/clang`), for a later REPL | 72 MB module and 28 MB sysroot, about 19.8 MB brotli |
| clang in wasm, warm, `-O0`, compile and link | 2-line file 0.10 s, hello 0.47 s, regex 2.9 s |

1. **Programs.** A Narra program reaches JS as a command: a native build per `--target` row, or the `Wasi-Wasm32` build run under a WASI host. Nothing in the compiler is specific to JS.
2. **C libraries.** The C library chain (D122, nodes c-abi-design, c-export-functions, c-abi-export) builds a shared or static library from `@export(C, "name")` functions, as Go's `-buildmode=c-shared` and Rust's `cdylib` do. For `Wasi-Wasm32` the output is a reactor module whose only exports are the `@export(C)` functions and the allocator calls D122 names, with no `main`.
3. **Node addons.** `narrac build --emit node-addon` builds `<name>.node`, a shared library that exports only `napi_register_module_v1`. For each exported function, narrac writes a Node-API wrapper: it converts the arguments from `napi_value`, calls the export, and converts the result back. A panic or an `Err` becomes a thrown JS `Error`, with the panic stopped at the boundary. A `.d.ts` file lists the functions with TypeScript types. The first build converts numbers, `bool`, `string` and `bytes`. Headers come from the Node install (`include/node`) or from `NARRA_NODE_INCLUDE`. Link flags per target: `-undefined dynamic_lookup` on macOS, none on Linux, and on Windows an import library for `node.exe` (with windows-runtime).
4. **JS glue for wasm.** `narrac build --emit wasm-js --target Wasi-Wasm32` writes the reactor module from item 2 and a JS module that loads it and wraps each export in a JS function with the same conversions, errors and `.d.ts` as item 3. The JS module holds the WASI preview1 calls the runtime imports, so it runs in Node without `node:wasi` (experimental in Node 26) and in a browser. narrac writes this glue itself: no outside package such as emnapi.
5. **Synchronous calls.** Every export is synchronous in the first build. An export that returns a `Promise` needs a design over D109's loop and Node's (outline node-addon-async).
6. **npm packaging, outside the compiler.** A package that ships on npm uses the esbuild layout: one package per platform (`<name>-<os>-<arch>[-<libc>]`, with `os`, `cpu` and `libc` fields), the wasm build as `<name>-wasm`, and a main package that picks one. That layout is written by the shipping package's own script, not by narrac.
7. **Runtime on wasi.** T1 found two bugs that affect every wasi program, so they join node wasi-runtime. `Env.args` reads `/proc/self/cmdline` everywhere but macOS, and needs `args_get` on wasi. Writing to `/dev/stdout` or `/dev/stderr` fails, and needs descriptors 1 and 2. A program that uses threads, sockets or processes cannot build for `Wasi-Wasm32` (E0991).
8. **narrac is not an npm package.** Revised by the maintainer on 2026-11-16. Go and Rust do not ship their compilers through npm: Go has archives and installers, Rust has rustup (`curl ... | sh`). esbuild and oxc are npm packages because those projects chose to ship to JS users, with their own scripts. narrac ships the same way as go and rustc: release archives and the installers `install.sh` and `install.ps1`. The wasm build of narrac (`scripts/wasm-build.sh`) stays for a REPL or the site. A person who writes a Narra library publishes it as source in a git repository with version tags, which other packages name in `[dependencies]`. A person who ships a Narra program ships release binaries. A person who wants JS users builds a Node addon or a wasm module with narrac and publishes it to npm with their own script, as esbuild does.
9. **C layouts stay parked.** Values cross Node-API as `napi_value` and the wasm glue as converted scalars, strings and bytes, so struct layouts (node c-layout) are not on either path. c-layout keeps its brief for C users.
10. **The REPL, parked.** If it comes back, check, `fmt` and the emitted C run in the page with narrac's wasm package. Run either loads clang built for wasm on the first press (about 19.8 MB once, 0.5 s per warm run on a guide sample) or uses a server (about 3 s per run, a sandbox host to keep up). That choice is not made.

- **Reason.** Go and Rust give JS tools the same things: native binaries per platform, C libraries, and wasm. The npm side lives in each project (esbuild's scripts, napi-rs as a separate tool). Narra does the same, so `narra.toml` names no package registry. Node addons and the wasm glue stay in the compiler because only narrac knows the types of the exports. T3 measured 0.18 µs per addon call, against 93 to 325 ms for a fresh wasm instance per call, so a library called in a loop needs in-process calls.
- **Cost.** The C library chain comes back (three M nodes). node-addon (M) and wasm-js-glue (M) are new. narrac-wasm (S) builds the compiler as wasm. npm-narrac (M) was built, then removed on 2026-11-16 (item 8). Two items join wasi-runtime. Wasm narrac runs `check` about 7 times slower than native. Windows packages wait for windows-runtime.
- **Rejected: an `[npm]` table and `narrac package` (maintainer, 2026-11-15).** They tie the manifest and the compiler to one package registry. Go and Rust have neither.
- **Rejected: emnapi for the wasm fallback (maintainer, 2026-11-15).** It adds an outside npm package under every wasm build. narrac already knows the export types, so it writes the JS wrappers directly.
- **Rejected: one form only.** Wasm only leaves a library called in a loop paying a fresh instance per call. Node-API only leaves browsers out.
- **Rejected: an interpreter or a wasm backend for the REPL.** The D105 evaluator runs an alloc-only subset without `print`, closures or generators, and D10 picked C.

Not built yet.

## D124. A second name for a value that changes in place is an error

Decision (maintainer, 2026-11-16, from the debate `roadmaps/selfhost/debate/value-copy/debate.md`): `const b = a`, `let b = a` and `b = a` are a compile error (E0971) when `a` is a bare name whose type can change in place. One value that can change has one name; `copy(a)` makes a second value. The maintainer's case was `const synonym = prices; Arrays.push(mutable prices, 300)`: E0978 at the push read as if the binding copied, while a TypeScript reader expects `synonym` to name the same array.

- **Rule.** The right side is a bare name (a local, a parameter, a pattern or loop binding, a top-level constant) and its type is one D94 tracks: a struct (all-scalar ones too), `Array`, `Map`, `FixedArray`, `Box`, `StringBuilder`, a generator or a coroutine. The error is at the binding and names the other name. The fix is `copy(a)`.
- **Allowed.** Renames of numbers, `bool`, `char`, `string`, `bytes`, enums, tuples and function values, which never change in place.
- **Unchanged.** Reading a field or element into a name (`const items = bag.items`), arguments, results, literals and captures keep the rules of D94 and D104 (E0978, E0976).
- **Reason.** The binding is where the confusion starts, so the error goes there and says nothing about copying. Go and Rust measured (debate J12): Go slices alias and split on `append`, Rust rejects the case (E0382, E0502).
- **Rejected:** silent copy-on-write (a hidden copy, while `copy` exists); rewording E0978 only; references for arrays and maps (cycles need a collector, threads would race); an implicit local alias (buildable per proof T1, but it needs the store-into-`mutable` gap closed, E0978 kept for container `mutable` calls, release guards after branches and an inline-struct design, for 1.05M to 1.7M tokens and 900 to 1,900 lines, and it still stops at plain parameters); a Rust move.
- **Parked:** an explicit `const b = alias a`, if code needs two names for one value.
- **Amends** D94 (a rename is no longer a sharing start that E0978 checks; it is rejected at the binding) and D104.
- **Cost.** About 13 typed sites in the compiler (all a default reassigned later), some of 30 untyped std sites, error samples, SPEC section 6 and guide chapters 2, 9 and 13. About 100k to 200k tokens, 50 to 150 lines.

Built (node restrict-renames). The check runs in the shared-write walk (`selfhost/src/check/sharing/writes.nra`), at `const b = a`, `let b = a` and `b = a` when `a` is a bare local, parameter, pattern or loop binding or top-level constant of a tracked type; a type parameter is not checked. It reports E0971 with an `apply-fix` that wraps the name in `copy(...)`, and the rename starts no sharing, so E0978 does not repeat it. A destructuring declaration is not a rename. The compiler and std had 67 sites, all rewritten with `copy(...)`.

## D125. One form per std API: async when the system can wait in the background

Decision (maintainer, 2026-11-20, batch-22): each std function has one form, async or plain, never both. A function is async when the operating system can wait for it in the background (timers, sockets), and plain when it cannot (files, processes, standard input).

1. **Files are plain.** `std/async/file` is removed. Async code calls `std/fs`, which blocks every task of the thread for the length of the call, and may `await Async.idle()` between calls to let the other tasks run.
2. **Sleep is async.** `std/async/time` is removed, and `Time.sleep(duration): Result<Duration, AsyncError>` in `std/time` is its async sleep, with the same cancel and exit behavior. The blocking sleep and its primitive `Clock.sleepNanos` are removed. A plain function that has to wait spins on `Time.now()`, or becomes async.
3. **Sockets are async.** `std/async/net` moves to `std/net`, with the same names (`Listener`, `Connection`, `listen`, `localPort`, `accept`, `connect`, `read`, `chunks`, `write`). The guide imports it as `Net`.
4. **Plain stays plain.** `Process.run`, standard input, `Thread.join` and channels keep their blocking form.
5. **No migration path.** An import of a removed path is an unknown module, like any other.
6. **A thread function may be async** (node async-thread-functions). `Thread.startAsync(scope, work)` of `std/thread` takes an `async` arrow written at the call or the name of a top-level `async` function. The thread runs that task on its own event loop until it finishes, then cancels and drains the tasks still running, and `join` gives the awaited value. Captures and the value must be `Sendable` (E1190). `Thread.start` keeps taking only plain functions: an `async` one is E1192, whose message names `Thread.startAsync`. One call name runs one function, so the checker does not pick a second implementation of `Thread.start` by the kind of its argument (no hidden implementations, no overloading). Without this, code on a thread has no way to sleep or use `std/net`. `Parallel.map` stays plain: it splits CPU work into one part per core, and an async callback would run the items of a part one after another on that part's loop, so waiting work gains nothing over `Async.all` on one loop. The callbacks of `Shared.update` and `Shared.read` stay plain (E1410).

- **Reason.** Two forms of one function make a reader pick between them and double the API to document and test. The async file form gave no gain: kqueue and epoll do not wait on regular files, so it did the same blocking call and then yielded once. A blocking sleep in async code stops every task, which the async form never does.
- **Rejected:** keeping both forms of sleep (a plain program that waits is rare, and a spin or an async entry covers it); a worker thread behind async file calls (more runtime for a gain no program here needs).
- **Amends** D109 items 7 and 8.

Built (node std-async-fold).

## D126. One version per compatibility line, and several lines in one build

Decision (maintainer, 2026-11-27): version selection picks one version per compatibility line of a package, and a build may hold several lines of one package.

1. **The line.** The major version from 1.0.0 up. Below 1.0.0 it is `0.MINOR`, so a 0.x minor bump is a breaking change, as in Cargo and npm's `^`. Each `0.0.PATCH` is a line of its own.
2. **Selection.** Each line gets the highest version that a requirement on that line names. Requirements on one line merge; requirements on two lines give two packages, as in Cargo.
3. **Only what is in the build counts.** A line is in the build when a root, or the selected version of a line in the build, requires it. Every version a manifest names is fetched to read its manifest, and a failed fetch is kept, not reported. Selection starts from the highest version any fetched manifest names, then counts only the requirements of the roots and the selected versions, and repeats until the selection stops changing. So a version that lost the selection adds no package or line, raises no version, and causes no error. A selection that settles meets every requirement in the build. In the rare graph where it never settles, the starting selection is kept: it meets every requirement of every fetched version, so it is valid, only higher than needed. A failed fetch is reported when a requirement in the build names that version.
4. **Names in the build.** A package on one line keeps its name, so module paths and C names do not change. A package on several lines becomes `name@line` (`json@1`, `json@0.2`) in module paths, C name hashes and diagnostics. Each importer's `"json/..."` is renamed to the line its own manifest requires, and a package imports its own modules on its own line. The two lines share no types.
5. **C packages.** A package with `[c]` tables has one line per build, since its C files compile and link once. Two lines of it are error E0459, which names both requesters.
6. **Overrides** put every requirement on their name on one version, so an overridden package has one line.
7. **The lock** has one entry per name and line (E0439 for a repeat), sorted by name, then version.
8. **No line in source.** `name@line` is a name the loader gives; an import path that writes `@` is error E0464. An `[exports]` key of a package on several lines is renamed with the package.

- **Reason.** Merging requirements on different lines built a package against an API it never saw, and an error on every split left a user stuck until each dependency moved to the same line. The first-party packages are at 0.x, where every minor bump may break, so splits will be common.
- **Rejected:** an error for every split (users cannot fix it in their own manifest); Go's rule that a lost version's requirements still raise the selection (it adds packages, raises versions and reports errors from versions not in the build); a backtracking solver (requirements have no upper bound, so the settle loop finds a valid selection without one); Go's major version in the import path (it puts the version into every import); npm's copy per range (two versions of one line add size and split types for no compatibility gain).
- **Amends** D16 and SPEC section 15 ("one version per package").

Built (branch feat/compatibility-lines): selection by line, pruning and the C check in `selfhost/src/driver/dependencies/resolve.nra`; build names and import renaming in `selfhost/src/driver/dependencies/load.nra` and `modules.nra`.

## D84 amendment. `Shape.readJSON` decodes JSON without a `Value` tree

Decision: `Shape` gets a third function, `readJSON(mutable reader: JSONReader): Result<Self, string>`. `Json.decode<T>` calls it on the text, so `T` is built as the text is read and no `Value` tree exists in between. `JSONReader` is a pull scanner in `std/internal/json` that `std/shape` exports under that name. The compiler provides `readJSON` for the same types as `fromValue`, and `derives Shape` writes it. An `implement Shape` block must write it too; the simple form reads a `Value` and calls `fromValue`. Only JSON streams. TOML and YAML stay on `Value` and `fromValue`. Chosen by the maintainer on 2026-12-17 for issue 191, where `Json.decode` of 18 MB of text peaked at 246 MB and the tree was 95 percent of it.

- **Reason.** Each JSON object became a `Map` with five arrays and a string per key, about 1.1 KB per small record. Reading into the type keeps the peak near the text plus the result.
- **Mechanism.** `nextKey` and `keyIs` match a key against a field name by bytes with no allocation. A key that is not a field is skipped with `skipValue`, which checks its syntax and builds nothing. A derived enum streams when `"type"` is the first key and holds Text; any other object is rewound and read as a `Value`, then given to `fromValue`.
- **Errors.** A failed `readJSON` makes `Json.decode` scan the whole text again, and a syntax error found there wins, as it did when the whole text was parsed first. The success path scans once.
- **Differences from `fromValue` on a tree.** Errors come in text order, where `fromValue` goes in declaration order. A key that repeats is read each time, so an error in an earlier copy is reported. A second `"type"` in an enum is skipped. A tuple reads its items in order, and its length error is reported when the list ends or runs on, so an item error before that comes first.
- **Alternative rejected.** A format-neutral `Decoder` enum of events that every format produces: it puts a variant match between every value and its reader, and it asks TOML and YAML to fit a pull model they do not have yet.
- **Alternative rejected.** A `Decoder` trait with generic trait functions, as in serde: trait functions cannot take their own type parameters, so each type would need an implementation per format.
- **Alternative rejected.** An event stream that the type consumes: the type has to hold partial state for every nesting level, which is what the tree avoided.
- **Cost.** Every hand-written `implement Shape` block gains one function. A format other than JSON that wants streaming adds its own function and reader later. Two paths still scan twice: an enum whose "type" key is not first (it is read as a `Value`), and any failed decode (the rescan for a syntax error).

## D128. The seed is a release asset, pinned by the repository, not a committed file

Decision (maintainer, 2026-12-18): the C seed leaves the tree. Every compiler release publishes it as an asset, `narrac-<version>.c` with a `.sha256`, next to the binaries. The repository keeps a small pin, a release tag and the sha256 of that asset. The bootstrap fetches the pinned file into a cache outside the tree, checks the hash, and builds it with `cc`. Amends D89, which kept the seed in git.

1. **One file per release.** The seed is the same C on every platform (D89), so one asset serves every host. The release workflow emits it with the compiler built from that commit, the way `scripts/seed-update.sh` does, and builds it with `cc` before publishing.
2. **The pin.** `seed/version` holds the tag and the sha256. A compiler pull request that moves the seed changes the pin, a few lines, not 14 MB. `NARRA_SEED=<path>` replaces the download for offline and distro builds; the hash is checked either way, before `cc` runs.
3. **A feature without a full release.** `selfhost/src` may use only features the pinned seed compiles. To let a new feature reach the compiler's own source, a manual run of the release workflow with `publish_seed` publishes a prerelease tagged `seed-<YYYYMMDD>` (`-2`, `-3` for a repeat) from the dispatching commit. It holds only the `.c` and its `.sha256`. The workflow creates the tag, and a tag is never moved or reused. A prerelease is skipped by `releases/latest`, so the installer never sees it.
4. **Hosting.** GitHub releases only.

- **Reason.** Every compiler pull request regenerated the 14 MB file, so parallel pull requests always conflicted on it, and history grew with each copy.
- **Rejected:** keep committing the seed (the conflicts and the growth stay); download a release `narrac` binary to bootstrap (there is no binary for a host without a release row, and the build then trusts a binary where it can read C); Git LFS (needs an LFS client on every build host and still stores a version per change); a pin to a CI artifact (artifacts expire, and only a signed-in user can download them).
- **Trust.** The pinned hash is the only trust anchor. Whoever changes the pin changes what every build compiles first, so a pin change is reviewed as code, and only a run on `main` publishes a seed. Pinned `seed-*` prereleases are never deleted.
- **Cost.** A first build needs the network, or a seed file placed by hand. The first seed asset must be published before the tree drops its copy, so the change lands in two pull requests.

## D129. Benchmarks are a std library, not syntax or a command

Decision (maintainer, 2026-12-18): `std/bench` is a library of the language. A benchmark is an ordinary program, built and run with the commands that already exist. Issue 188.

1. **A program, not a block.** `export function run(args)` builds a `Suite` with `Bench.suite(args)`, adds cases with `Bench.add(mutable suite, name, () => ...)` and returns `Bench.finish(suite)`. It runs with `narrac run -release file.nra`. There is no `bench` keyword, no `narrac bench` command, no manifest entry and no discovery by name.
2. **A case runs when it is added.** A suite cannot hold closures of different result types, so `add<T>` runs the case at once when its name contains the `--filter` text, and keeps the measurement. `finish` prints the summary or the JSON and gives the exit code: 0, 1 when a case failed or `--filter` matched nothing, 2 for a wrong flag.
3. **Setup is what runs before `add`.** It runs once and is not timed. Only the closure is timed. A fresh input for each run (`addWith`) is left for a later change.
4. **The result stays live by an explicit call.** `add` passes the result of every run to `Bench.keep`, which is a compiler barrier (`__asm__ volatile("" : : "r"(&value) : "memory")`). `keep` is public for inputs that the C compiler could fold into constants. Nothing is written into the program that the source does not show.
5. **Scaling.** The batch doubles until one batch lasts at least 1 ms, then batches run until the budget (1000 ms, `--budget`) is spent, with at least 10. A case reports the median time per run, the mean, minimum, maximum and standard deviation, the allocations and bytes of one run, and the total number of runs.
6. **Allocations.** The runtime counts allocations and bytes since the start (two integer additions in `narra_alloc` and in the `narra_realloc` paths that get new memory). A reallocation that moves or grows a block counts as one allocation.
7. **Output.** One line per case, then `N benched, M failed`. `--json` prints one object: `version`, `budgetMS` and `benches`, each with `name`, `status`, `runs`, `samples`, `nsPerRun` (`median`, `mean`, `min`, `max`, `standardDeviation`), `allocationsPerRun` and `bytesPerRun`. A failed case has `name`, `status` and `message`. Comparing two runs is left to a script or a later tool that reads the JSON.
8. **Flags.** `--filter`, `--budget`, `--json` and `--help` take two dashes, as `std/args` reads long flags. `Bench.summarize` is public besides `suite`, `keep`, `add` and `finish`: it turns timed samples into statistics, and a program that times its own code can call it.
9. **Release builds.** A program built without `-release` writes a warning to standard error (`Build.debug`), since a debug build times the checks.

- **Reason.** The language needs no new syntax for a program that calls functions. The existing run command already builds, optimizes and passes arguments, and `std/args` already reads flags. A library has nothing to remove from other builds and nothing for the formatter, the language server or the manifest to learn.
- **Rejected:** `bench "name" { ... }` blocks (a new keyword, a new declaration kind in the parser, formatter, query tools and checker, and a second stripped build, for what a function call does); a `narrac bench` command with a manifest entry (a second build path and a place in the manifest for something `run -release` covers); discovery by name, as Go finds `Benchmark*` functions (a naming rule that the compiler would have to know and that no other part of the language has); a timing loop written by the user around a `b.N` count (the setup runs again on every growth step); `start` and `stop` calls around the timed part (a clock read for every run spoils the short cases).
- **Cost.** Every allocation adds two integer additions to the allocator, with no build flag. `bench/run.sh -n 7` on `origin/main` and on this branch, one after the other on an Apple M2: the base run started at load average 1.78 and ended at 3.05, the branch run started at 2.25 and ended at 2.56, so the branch run was above the 2 that `bench/CLAUDE.md` asks for and the numbers are not a new baseline. Narra column, base then branch, in seconds: fib 0.116 and 0.111, sieve 0.133 and 0.135, matmul 0.106 and 0.107, strings 0.217 and 0.233, interp 0.186 and 0.186, particles 0.067 and 0.067, dot 0.034 and 0.034, compiler 1.642 and 1.649 (the compiler row of `BASELINE.md` is 0.405, from before the compiler grew). The C column of `strings` moved the same way (0.179 to 0.190), so that difference is drift of the machine. Nothing is recorded in `BASELINE.md`.
