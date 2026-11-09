# 024 · Give a record a named shape with a struct

**Outcome and question.** When is a named record clearer than a map with informal field conventions?

**Prerequisites.** [012](012-functions.md), [014](014-guards.md), [021](021-repeatable-tests.md), [023](023-keywords.md). Maps, modules, clauses, keyword defaults and guarded validation.

**Dispatch gate.** Core

**Language and library.** `defstruct`; `%Module{}`; struct patterns and updates; `struct!/2`; `Map`; `@enforce_keys` only if needed.

**Permitted scope.** Define a small builtin Elixir struct for a reading with `value` and `unit`, plus an explicit validating constructor. This is a record using the language facility, not a custom collection. Explain `defstruct` syntax and compile-order needs.

**Expected artifacts.** `lab/lib/lesson_024.ex`, `lab/examples/024-structs.exs`, and `lab/test/024-structs_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/024-structs.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/024-structs_test.exs)
```

**Baseline observations.** A validated reading of 20 in :celsius matches the named struct and updates to value 21 without changing the original.

**Changed input or failure.** An unknown field passed to struct!/2 raises KeyError; a string value in the known :value field is still constructible directly, but the validating constructor returns `{:error, :invalid_value}`.

**Driver verification.** Test record pattern matching, immutable update, unknown field rejection and the difference between field shape and constructor validation. Keep intentionally invalid compile-time syntax out of files required by passing tests. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Structs provide names and known fields, not automatic field types or runtime validation. Use the ordinary language facility before inventing a representation; protocols are separate dispatch facilities and are not required here.

**Explicit exclusions.** Custom collection internals, a protocol just for display, schema libraries and claiming struct construction guarantees domain correctness.

**Stop condition.** The record solves the naming problem and its validation limitation has an executable counterexample.
