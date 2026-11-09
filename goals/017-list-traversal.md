# 017 · Traverse a list with recursive accumulation

**Outcome and question.** How can a traversal transform every list element while preserving order?

**Prerequisites.** [006](006-lists.md), [013](013-clauses.md), [016](016-recursion.md). Head/tail patterns, base cases, immutable accumulators and function clauses.

**Dispatch gate.** Core

**Language and library.** Recursive list clauses; accumulator parameter; `Enum.reverse/1`, `Enum.map/2` comparison.

**Permitted scope.** Double a short numeric list using prepend accumulation followed by one reverse. Trace the accumulator and contrast the readable body-recursive version on the same tiny input.

**Expected artifacts.** `examples/017-list-traversal.exs`, with concise explanation beside the expressions.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
elixir examples/017-list-traversal.exs
```

**Baseline observations.** `[10, 20, 30]` becomes `[20, 40, 60]`; the original remains unchanged. The accumulated intermediate order is reversed.

**Changed input or failure.** `[]` becomes `[]`, and `[10]` becomes `[20]`. Compare the outcomes with Enum.map using the anonymous function syntax already introduced.

**Driver verification.** Check equality with the library result for these three cases and a duplicate-containing list. Inspect that the recursive call is in tail position in the accumulator version. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Prepending changes order; reversing once restores it. An accumulator makes state explicit. Tail recursion is a technique, not a blanket speed or memory guarantee for every list problem; ordinary mapping is usually Enum.map.

**Explicit exclusions.** Custom list types, repeated append in the accepted implementation and unmeasured performance superiority.

**Stop condition.** Order, empty input, duplicates and equivalence to the builtin are verified.
