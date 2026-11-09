# 002 · Rebind names without mutating values

**Outcome and question.** If a name changes, does an earlier value change too? Make binding and rebinding observable.

**Prerequisites.** [001](001-values.md). Integer expressions, explicit observation, script versus IEx evaluation.

**Dispatch gate.** Core

**Language and library.** Variable names; the `=` match operator in its variable-binding form; integer arithmetic; `IO.inspect/1`.

**Permitted scope.** Bind `count` to 3, bind `saved` to `count`, then rebind `count` to `count + 1`. Print saved and current values separately. Explain that the right side is evaluated before the left-side pattern binds. General matching failure belongs to Goal 007.

**Expected artifacts.** `examples/002-bindings.exs`, with concise explanation beside the expressions. Provide `examples/002-bindings-changed.exs` too; replay with `elixir examples/002-bindings-changed.exs`. No later lesson may be necessary to replay Goals 001–002.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
elixir examples/002-bindings.exs
```

**Baseline observations.** Print `saved` as `3` and `count` as `4`; evaluating the original literal still yields 3.

**Changed input or failure.** An independent companion starts at 10 and prints `10` then `11` using the same operations.

**Driver verification.** Run baseline and companion separately, compare ordered values and status 0, and inspect that saved was bound before the rebinding. Neither file may require the other or a persistent IEx session. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** A binding associates a name with an immutable value. Rebinding changes what that name refers to at that point in the program; it cannot change the value another binding already holds. This small example makes no claim about copying or runtime memory layout.

**Explicit exclusions.** Maps, tuples, mutation demonstrations in another language, custom types, Mix, ExUnit and driver implementation.

**Stop condition.** Both independent runs agree with the expected pairs. This closes the initial two-goal batch; Goal 003 must await the required driver checkpoint.
