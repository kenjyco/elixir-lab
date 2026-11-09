# 020 · Read function composition as data flow

**Outcome and question.** When does a pipeline make a multi-step transformation easier to read?

**Prerequisites.** [018](018-enum-transform.md), [019](019-aggregation.md). Ordinary nested calls, argument positions, Enum transformations and explicit intermediate values.

**Dispatch gate.** Core

**Language and library.** `|>`; first-argument insertion; Enum.filter/map/sum.

**Permitted scope.** Express the even-square-sum transformation first with named intermediates, then nested calls, then a pipeline. Explain each pipe as an ordinary call rewrite.

**Expected artifacts.** `examples/020-pipelines.exs`, with concise explanation beside the expressions.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
elixir examples/020-pipelines.exs
```

**Baseline observations.** All three forms turn `[1, 2, 3, 4]` into 20.

**Changed input or failure.** For `[1, 3]` all forms return 0. Include a small subtraction example showing that piping 10 into `subtract(3)` means subtract(10, 3), which returns 7.

**Driver verification.** Compare all forms on baseline and changed input; inspect the first-argument explanation and that piping does not imply laziness or concurrency. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Pipelines are readable composition when each result naturally becomes the next call's first argument. Intermediate names can still be clearer when a value has an important meaning or the argument position is awkward.

**Explicit exclusions.** Custom pipe macros, placeholder libraries and unrelated rewrites of earlier lessons.

**Stop condition.** The equivalent forms and argument-position counterexample are reproducible.
