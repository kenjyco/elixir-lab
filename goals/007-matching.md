# 007 · Destructure, pin and recognize failed matches

**Outcome and question.** When does `=` bind a name, and when does it demand an existing shape or value?

**Prerequisites.** [002](002-bindings.md), [005](005-tuples.md), [006](006-lists.md). Rebinding, atoms, tuples, proper lists and head/tail representation.

**Dispatch gate.** Core

**Language and library.** `=`; tuple and list patterns; `_`; repeated variables; `^`; `==` comparison.

**Permitted scope.** Destructure `{:ok, 12}` and `[10, 20, 30]`, use a wildcard for an ignored part, and pin a previously bound expected value. Explain pattern versus expression positions.

**Expected artifacts.** `examples/007-matching.exs`, with concise explanation beside the expressions. Create `examples/007-matching-pin-failure.exs` and `examples/007-matching-shape-failure.exs`; run each with `elixir` separately.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
elixir examples/007-matching.exs
```

**Baseline observations.** Extract 12, head 10 and tail `[20, 30]`; matching `{same, same} = {4, 4}` succeeds. A pinned 12 matches 12.

**Changed input or failure.** A companion pins 12 against 13 and raises MatchError. Explain why unpinned `value = 13` would instead rebind; also show a shape mismatch as an isolated failure.

**Driver verification.** Run the success file and both failure companions; require the specified successful bindings or nonzero MatchError respectively. No rescue is needed yet. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Matching can introduce bindings, enforce structure and compare pinned values. `=` is not an equality question; it either succeeds with the right-side value or raises outside a branch context.

**Explicit exclusions.** Case branches, guards, maps and a general exception framework.

**Stop condition.** Shape, repeated-variable and pinning behavior each have a visible success or counterexample.
