# 026 · Separate exceptional failures from expected results

**Outcome and question.** When is a raised exception appropriate, and how narrowly should it be handled?

**Prerequisites.** [025](025-parse-results.md). Ordinary error values, modules and tests.

**Dispatch gate.** Core

**Language and library.** `String.to_integer/1`, `raise`, `try/rescue`; `assert_raise`; bang naming convention.

**Permitted scope.** Compare Integer.parse with String.to_integer on complete and invalid strings. Demonstrate a narrow rescue at a boundary and a deliberately raised ArgumentError for a programmer-contract violation.

**Expected artifacts.** `lab/lib/lesson_026.ex`, `lab/examples/026-exceptions.exs`, and `lab/test/026-exceptions_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/026-exceptions.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/026-exceptions_test.exs)
```

**Baseline observations.** `"42"` produces 42 through conversion and a successful parser result through the earlier policy; ordinary callers can choose the appropriate contract.

**Changed input or failure.** `"42kg"` raises ArgumentError through String.to_integer while the parser returns a value describing trailing input. A scoped rescue converts only the anticipated conversion exception into an error result.

**Driver verification.** Assert the exception class and the narrow rescued result; introduce another exception inside the test boundary and verify it is not swallowed by a catch-all rescue. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Exceptions interrupt normal evaluation; error tuples remain normal values. A trailing bang often signals a raising variant, but the absence of a bang never proves a function cannot raise. Rescue only where the caller has a meaningful recovery policy.

**Explicit exclusions.** Process exits, throw/catch tutorials, broad rescues and logging frameworks.

**Stop condition.** Both failure representations and the limit of the rescue are demonstrated.
