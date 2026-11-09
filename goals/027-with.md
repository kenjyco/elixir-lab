# 027 · Compose fallible steps without losing failure meaning

**Outcome and question.** Can several validations read linearly while preserving the first useful failure?

**Prerequisites.** [025](025-parse-results.md), [026](026-exceptions.md). Result contracts, case, guards and named functions.

**Dispatch gate.** Core

**Language and library.** `with`, `<-`, `else`; `Map.fetch/2`; the whole-number parser from Goal 025.

**Permitted scope.** Read a string quantity from a map, parse it and require a positive integer. First show nested case, then an equivalent with expression. Normalize each step's error shape explicitly.

**Expected artifacts.** `lab/lib/lesson_027.ex`, `lab/examples/027-with.exs`, and `lab/test/027-with_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/027-with.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/027-with_test.exs)
```

**Baseline observations.** `%{"quantity" => "3"}` returns `{:ok, 3}` in both forms.

**Changed input or failure.** A missing key, `"3x"`, and `"0"` produce `{:error, :missing}`, `{:error, :invalid_text}` and `{:error, :nonpositive}`. An isolated deliberately incomplete else demonstration receives an unexpected nonmatching value and raises WithClauseError.

**Driver verification.** Compare both implementations for all stated inputs and test the unexpected-result behavior rather than adding a blanket rescue. Reuse only the declared earlier parser module, with an explicit module reference. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** The first nonmatching <- short-circuits with its value. With is useful when intermediate success values feed later steps, but a single else can erase context unless failure shapes are designed carefully.

**Explicit exclusions.** Custom result monads, validation libraries and deeply nested domain objects.

**Stop condition.** Equivalent success and distinct failure cases justify or reject the with rewrite on readability.
