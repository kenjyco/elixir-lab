# 003 · Choose integer and floating-point arithmetic

**Outcome and question.** How do division and numeric comparison change when a result is not an integer?

**Prerequisites.** [001](001-values.md), [002](002-bindings.md). Integer values, expressions and bindings.

**Dispatch gate.** Core — dispatch only after the first two-goal pause/checkpoint has been verified and the driver has reconciled authorized resume. This goal must remain undispatched while paused.

**Language and library.** Float literals; `/`, `div/2`, `rem/2`, `==`, `===`, `<`; `is_integer/1`, `is_float/1`; `Integer` and `Float` documentation.

**Permitted scope.** Compare integer quotient/remainder with floating division. Introduce `true` and `false` as comparison results, with their atom relationship developed next. Show that ordinary unqualified functions here come from Kernel.

**Expected artifacts.** `examples/003-numbers.exs`, with concise explanation beside the expressions.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
elixir examples/003-numbers.exs
```

**Baseline observations.** For 7 and 2, `/` yields `3.5`, `div` yields `3`, and `rem` yields `1`. `1 == 1.0` is true while `1 === 1.0` is false.

**Changed input or failure.** With numerator 8, the results are `4.0`, `4`, `0`. Include `0.1 + 0.2 == 0.3` as false and explain approximate binary floating-point representation.

**Driver verification.** Compare values and type predicates for both inputs; do not use rounded display as evidence of exact floating equality. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Operations have contracts, not just similar-looking notation. Integer and floating values differ even when numeric equality succeeds; choose exact integer arithmetic when the problem requires it.

**Explicit exclusions.** Decimal packages, financial applications, bit operations and custom numeric types.

**Stop condition.** The two division cases, type distinctions and floating-point counterexample are reproducible.
