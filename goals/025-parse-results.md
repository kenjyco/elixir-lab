# 025 · Represent expected failures as ordinary values

**Outcome and question.** How can input parsing distinguish a complete number from a valid prefix?

**Prerequisites.** [011](011-case.md), [014](014-guards.md), [021](021-repeatable-tests.md). Tagged results, guards, case and tests.

**Dispatch gate.** Core

**Language and library.** `Integer.parse/1`, `Float.parse/1`; tuples and :error; case and guards.

**Permitted scope.** Build a narrow whole-integer parser for a user-provided string using Integer.parse. Preserve failure information for no numeric prefix versus leftover text. Inspect Float.parse for a decimal example without building another parser.

**Expected artifacts.** `lab/lib/lesson_025.ex`, `lab/examples/025-parse-results.exs`, and `lab/test/025-parse-results_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/025-parse-results.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/025-parse-results_test.exs)
```

**Baseline observations.** `"42"` returns `{:ok, 42}`; underlying Integer.parse returns `{42, ""}`. Float.parse of `"3.5kg"` exposes `3.5` and `"kg"`.

**Changed input or failure.** `"42kg"` returns `{:error, :trailing_input}`; `"tea"` and `""` return `{:error, :no_number}`. Spell these error tuples beside the public function and assert them exactly.

**Driver verification.** Assert full, prefix-only, no-number and empty cases and compare each with the underlying parser result. Do not label partial parsing itself a library bug. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Expected invalid input can be a value callers must handle. Library return shapes are not universally {:ok, value}; inspect the contract before matching. Domain policy decides whether remaining text is acceptable.

**Explicit exclusions.** Regex replacement parsers, locale support, automatic atom conversion and exceptions for every invalid user input.

**Stop condition.** The narrow parser has explicit results for every listed input and explains why the library baseline is useful.
