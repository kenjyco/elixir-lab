# 019 · Reduce values into a useful summary

**Outcome and question.** How can many inputs become one summary with an explicit initial state?

**Prerequisites.** [010](010-map-put.md), [018](018-enum-transform.md). Enum traversal, closures, tuples, maps and immutable updates.

**Dispatch gate.** Core

**Language and library.** `Enum.reduce/3`, `Enum.sum/1`, `Enum.frequencies/1`; tuple/map accumulators.

**Permitted scope.** Compute sum and count together for a small numeric list using a `{sum, count}` accumulator. Separately compare a tiny frequency count with Enum.frequencies before considering a manual count.

**Expected artifacts.** `examples/019-aggregation.exs`, with concise explanation beside the expressions.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
elixir examples/019-aggregation.exs
```

**Baseline observations.** `[2, 4, 6]` produces `{12, 3}`; its sum equals Enum.sum. `[:tea, :tea, :coffee]` has counts 2 and 1 via Enum.frequencies.

**Changed input or failure.** Empty input produces `{0, 0}` and an empty frequency map. Do not compute a mean by dividing by zero.

**Driver verification.** Check the accumulation trace and builtin cross-checks, including empty input. Compare maps as values, not printed key order. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** The accumulator contract defines what has been summarized after each element. A specialized function should win when it already states the desired operation; reduce is useful when the combined summary has no equally clear direct function.

**Explicit exclusions.** A statistics framework, custom map types and unrelated aggregation APIs.

**Stop condition.** The combined summary, its empty identity and standard frequency baseline are runnable.
