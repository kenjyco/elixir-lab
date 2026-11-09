# 041 · Coordinate a small state value with Agent

**Outcome and question.** When can a standard state holder replace a handwritten receive loop?

**Prerequisites.** [035](035-process-state.md), [040](040-tasks.md). Process-owned state, pure update functions, Task completion and OTP lifecycle basics.

**Dispatch gate.** Core

**Language and library.** `Agent.start_link/1`, `get/2`, `update/2`, `get_and_update/2`, `stop/1`.

**Permitted scope.** Implement a small counter with Agent and compare its contract with Goal 035. Use an atomic update for each increment; keep callbacks short and local.

**Expected artifacts.** `lab/lib/lesson_041.ex`, `lab/examples/041-agents.exs`, and `lab/test/041-agents_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/041-agents.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/041-agents_test.exs)
```

**Baseline observations.** A counter starting at 0 reaches 5 after additions 2 and 3, then stops cleanly.

**Changed input or failure.** Force two clients to read the same value before either writes: separate get/put-style updates lose one increment. Repeat using atomic Agent.update calls and retain both increments.

**Driver verification.** Use barriers for the deliberate lost-update interleaving; assert the exact flawed and corrected results. Await all clients and stop Agents, without claiming arbitrary get/update sequences are transactions. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Agent supplies state ownership and serialized callbacks, but atomicity applies to an individual operation. Slow callbacks block other requests. Choose it for a small state transformation; richer protocols may warrant GenServer.

**Explicit exclusions.** Remote stores, long-running work inside callbacks and custom state-container implementations.

**Stop condition.** The standard counter works and the forced lost-update counterexample explains atomic updates.
