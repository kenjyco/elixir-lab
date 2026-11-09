# 011 · Choose behavior by matching a result

**Outcome and question.** How should ordinary code react differently to an empty payload and a missing key?

**Prerequisites.** [007](007-matching.md), [009](009-map-fetch.md), [010](010-map-put.md). Patterns, pinned values, map fetch outcomes and expression evaluation.

**Dispatch gate.** Core

**Language and library.** `case do/end`, `->`, clause order, branch-local bindings; `Map.fetch/2`.

**Permitted scope.** Turn the lookup outcomes into simple messages with clauses for `{:ok, ""}`, `{:ok, value}`, and `:error`. Explain that case returns the selected expression.

**Expected artifacts.** `examples/011-case.exs`, with concise explanation beside the expressions. Create and run `elixir examples/011-case-failure.exs` separately.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
elixir examples/011-case.exs
```

**Baseline observations.** Full, empty and absent inputs produce `"found"`, `"empty"` and `"missing"` respectively; the specific empty clause precedes the general present clause.

**Changed input or failure.** A companion omits the missing branch and receives :error, raising CaseClauseError. Show that a nonmatching branch itself is normal selection, unlike a failed top-level match.

**Driver verification.** Run all selected branches and the isolated failure file; verify every stated result shape is handled once and broad clauses do not hide the empty case. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Patterns are control flow. Clause order matters, and case returns a value. Names introduced inside a branch are not a mechanism for mutating an outer binding.

**Explicit exclusions.** Named functions, guards, with and blanket catch-all branches that hide unexpected results.

**Stop condition.** All supported fetch results select the intended branch and the missing-clause failure is visible.
