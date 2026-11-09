# 015 · Pass functions and capture lexical values

**Outcome and question.** Can behavior itself be passed as a value, and which binding does it remember?

**Prerequisites.** [014](014-guards.md). Named functions, arguments, rebinding and numeric operations.

**Dispatch gate.** Core

**Language and library.** `fn ... -> ... end`, anonymous invocation `.()`, function values, `&Module.function/arity`.

**Permitted scope.** Build an adder closure that captures a bound increment. Rebind the outer name afterward. Pass the closure to a tiny named apply-twice function. Introduce capture shorthand only after the long form.

**Expected artifacts.** `examples/015-closures.exs`, with concise explanation beside the expressions.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
elixir examples/015-closures.exs
```

**Baseline observations.** A closure created with increment 2 still maps 3 to 5 after the outer increment is rebound to 10; applying it twice maps 3 to 7.

**Changed input or failure.** A newly created closure captures 10 and maps 3 to 13. A named-function capture and equivalent explicit fn produce the same result.

**Driver verification.** Compare old/new closures and both callable forms; inspect that invocation uses `.()` for a function value and no process or mutable cell is implied. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** A closure carries access to its lexical environment. Later rebinding does not mutate that environment. Higher-order functions can separate a traversal from the operation performed at each step.

**Explicit exclusions.** Process spawning, advanced capture shorthand and custom callback frameworks.

**Stop condition.** Captured values, invocation syntax and passing behavior are demonstrated independently.
