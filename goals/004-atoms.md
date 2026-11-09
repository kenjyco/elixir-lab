# 004 · Use atoms, booleans and nil deliberately

**Outcome and question.** How can a value name a state without being text, and which values count as false?

**Prerequisites.** [003](003-numbers.md). Literal values, bindings and boolean comparison results.

**Dispatch gate.** Core

**Language and library.** Atoms such as `:ready`; string literals; `true`, `false`, `nil`; `is_atom/1`, `is_binary/1`; `!`, `and`, `&&`; `if do/else/end`.

**Permitted scope.** Contrast symbolic atoms with double-quoted strings and introduce a tiny conditional expression. Explain block delimiters and that an if expression returns the selected branch value. Use only literal atoms.

**Expected artifacts.** `examples/004-atoms.exs`, with concise explanation beside the expressions.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
elixir examples/004-atoms.exs
```

**Baseline observations.** `is_atom(:ready)`, `is_atom(true)`, `is_atom(false)` and `is_atom(nil)` are true; `:ready == "ready"` is false. A condition of nil selects the else branch.

**Changed input or failure.** Replace nil with `0` and then `""`; both select the true branch. Compare `nil && :ready` with `true and false` without passing non-booleans to strict `and`.

**Driver verification.** Check the predicates and selected values, including false as the other falsey value. Inspect that the explanation distinguishes strict boolean operators from truthiness-based operators. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Booleans and nil are atoms with language roles; only false and nil are falsey. Strings are binary text values, explored fully later. Atoms are suitable for a fixed vocabulary; do not create atoms from arbitrary incoming strings.

**Explicit exclusions.** Tuples, result handling, dynamic atom creation, Unicode internals and macro expansion.

**Stop condition.** The symbolic/text distinction, atom relationships and three conditional cases are executable.
