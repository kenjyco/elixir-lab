# 012 · Name reusable functions and their arities

**Outcome and question.** How can two callers reuse the same small transformation?

**Prerequisites.** [011](011-case.md). Expressions, case, maps, result tuples and bindings.

**Dispatch gate.** Core

**Language and library.** `defmodule`, `def`, `defp`, parameters, final-expression return, `Module.function/arity`.

**Permitted scope.** Define a tiny module in the script with `add/2` and `add/3`, then call both. Use a private helper only if it does real work; otherwise explain public/private without adding one. Explain lexical scope and explicit arguments.

**Expected artifacts.** `examples/012-functions.exs`, with concise explanation beside the expressions. Create and run `elixir examples/012-functions-failure.exs` with the same minimal module definition.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
elixir examples/012-functions.exs
```

**Baseline observations.** `add(2, 3)` returns 5 and `add(2, 3, 4)` returns 9; the caller's inputs remain unchanged.

**Changed input or failure.** Use -2 as the first input to obtain 1 and 5; an isolated call to undefined `add/1` raises UndefinedFunctionError.

**Driver verification.** Run both supported arities and the failure companion. Inspect that each implementation has a meaningful body and the explanation identifies name plus arity as the function identity. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Functions return their final expression. Module names group functions; arity is the number of arguments, so equal names need not identify the same function. `.exs` can define and call a module in one execution.

**Explicit exclusions.** Default arguments, macros, Mix and an unused abstraction hierarchy.

**Stop condition.** Both arities work with two inputs and the wrong-arity failure is explained.
