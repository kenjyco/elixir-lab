# 016 · Make progress toward a recursive base case

**Outcome and question.** How can a function repeat a calculation without a mutable loop counter?

**Prerequisites.** [014](014-guards.md), [015](015-closures.md). Named clauses, guards, arithmetic and function calls.

**Dispatch gate.** Core

**Language and library.** Self-recursion; base and recursive clauses; integer guards; `Enum.sum/1` as the forthcoming ordinary alternative.

**Permitted scope.** Sum integers from n down to 1 for small nonnegative n. Trace arguments and returned values for n=3. State a decreasing measure and the supported domain.

**Expected artifacts.** `examples/016-recursion.exs`, with concise explanation beside the expressions.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
elixir examples/016-recursion.exs
```

**Baseline observations.** Input 3 returns 6 and reaches base input 0; input 0 returns 0 immediately.

**Changed input or failure.** Input 4 returns 10; -1 returns `{:error, :negative}` before recursion. Make this exact domain contract visible beside the function.

**Driver verification.** Check all four inputs and the termination argument. Compare the positive cases with `Enum.sum(1..n)` only after briefly explaining range syntax; do not use descending `1..0` as an empty-range oracle. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Recursion replaces repeated control flow by another function call with new immutable arguments. Correctness needs both a base case and progress toward it; recursion is not a reason to ignore a library solution.

**Explicit exclusions.** Large-input benchmarks, tail-call claims for a non-tail call and general recursion combinators.

**Stop condition.** The hand trace, zero case, changed input and invalid-domain behavior agree.
