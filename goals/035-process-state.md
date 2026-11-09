# 035 · Own evolving state in a receive loop

**Outcome and question.** How can a counter change over time when its values are immutable?

**Prerequisites.** [016](016-recursion.md), [017](017-list-traversal.md), [034](034-mailboxes.md). Tail-position recursive calls, immutable arguments, messages and mailboxes.

**Dispatch gate.** Core

**Language and library.** Recursive receive loop; message clauses; state argument; explicit stop acknowledgement.

**Permitted scope.** Implement a tiny counter process whose next recursive call receives the updated integer. Support add, read and stop messages for one controlled client; correlations come next.

**Expected artifacts.** `lab/lib/lesson_035.ex`, `lab/examples/035-process-state.exs`, and `lab/test/035-process-state_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/035-process-state.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/035-process-state_test.exs)
```

**Baseline observations.** Starting at 0, add 2 then add 3 and read 5; the parent's original 0 is unchanged.

**Changed input or failure.** Start a second counter at 10 and add -1; it reports 9 while the first still reports 5. Reject a noninteger addition without changing the state.

**Driver verification.** Use acknowledged operations to establish completion, read each process independently, and stop every child. Assert state transitions and invalid-input behavior rather than inspecting private process memory. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** The process owns an evolving sequence of immutable states. Its loop serializes its messages; immutable data does not imply a state-free system. Raw loops make the obligation visible before Agent or GenServer handles the mechanics.

**Explicit exclusions.** Global registration, shared mutable variables, persistence, timeouts as rollback and reusable server frameworks.

**Stop condition.** Independent state, updates, rejection and clean termination are verified.
