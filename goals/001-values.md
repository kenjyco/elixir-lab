# 001 · Evaluate values and observe results

**Outcome and question.** What does evaluating an expression do? Run a tiny integer calculation and inspect its value.

**Prerequisites.** None. No Elixir prerequisites; a terminal and the declared Elixir installation.

**Dispatch gate.** Core

**Language and library.** Integer literals; `+`, `*`, parentheses; `IO.inspect/1`; the IEx prompt and `elixir` executable.

**Permitted scope.** One short script and a changed-input companion. Introduce Elixir as an expression-oriented functional language on the BEAM. Explain `IO.inspect(2 + 3 * 4)` token by token, including the module name, dot, argument and parentheses; `/1` in documentation means one argument.

**Expected artifacts.** `examples/001-values.exs`, with concise explanation beside the expressions. Provide `examples/001-values-changed.exs` as well. Replay it with `elixir examples/001-values-changed.exs`; run `iex` for the two bare expressions, then exit with Ctrl-C twice.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
elixir examples/001-values.exs
```

**Baseline observations.** The baseline evaluates `2 + 3 * 4` and `(2 + 3) * 4`, printing `14` and `20` on separate lines. In IEx, entering either expression displays its value; a script needs explicit output.

**Changed input or failure.** The companion changes only `3` to `5`, printing `22` and `28`. It is independently runnable.

**Driver verification.** Run both scripts as separate OS processes; compare exact numeric lines and exit status 0. Also evaluate the bare baseline expressions in IEx and record the displayed values; do not count the extra IEx display of IO.inspect's return as a second evaluation. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** An expression has a value. IEx displays the returned value; executing a file evaluates expressions in source order without automatically displaying every value. `IO.inspect/1` prints a representation and returns its argument.

**Explicit exclusions.** Bindings, maps, tuples, result tags, a catalogue of types, functions defined by the learner, Mix and tests.

**Stop condition.** Both scripts and the IEx comparison agree with the four numeric expectations, with a short explanation beside the expressions.
