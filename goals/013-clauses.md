# 013 · Dispatch function calls through patterns

**Outcome and question.** Can a function express its supported input shapes directly?

**Prerequisites.** [012](012-functions.md). Modules, functions, arity, tuples, lists and ordered case matching.

**Dispatch gate.** Core

**Language and library.** Multiple `def` clauses; literal, tuple and list parameter patterns; FunctionClauseError.

**Permitted scope.** Give a small `describe/1` function clauses for `[]`, `[head | tail]` and `{:ok, value}`. Compare the decisions with an equivalent case expression.

**Expected artifacts.** `examples/013-clauses.exs`, with concise explanation beside the expressions. Create and run `elixir examples/013-clauses-failure.exs` for the unsupported shape.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
elixir examples/013-clauses.exs
```

**Baseline observations.** Empty list returns `:empty`; `[10, 20]` returns `{:head, 10}`; `{:ok, 12}` returns `{:value, 12}`.

**Changed input or failure.** Use `[20]` to exercise a one-element tail, then call with :unexpected in a separate process to get FunctionClauseError.

**Driver verification.** Compare case and function forms on supported inputs; verify clause ordering and the unsupported-shape failure. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Pattern dispatch selects the first matching function clause of that arity. It makes supported shapes visible but does not automatically constrain the types inside those shapes.

**Explicit exclusions.** Guards, recursion and a fallback that silently accepts every term.

**Stop condition.** Each supported shape and the unsupported input have unambiguous replay evidence.
