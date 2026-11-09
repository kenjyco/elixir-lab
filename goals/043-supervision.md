# 043 · Restart a failed child and observe lost state

**Outcome and question.** What does supervision restore after a crash, and what does it leave lost?

**Prerequisites.** [038](038-monitors.md), [039](039-links.md), [042](042-genserver.md). Links, monitors, GenServer callbacks and explicit state initialization.

**Dispatch gate.** Core

**Language and library.** `Supervisor.start_link/2`, child specifications, `:one_for_one`, restart policy and intensity; supervisor child inspection.

**Permitted scope.** Supervise one small GenServer initialized with a counter of 0. Set it to 5, crash that child deliberately, and observe the replacement through the supervisor. Explain stable child identity versus changing PID.

**Expected artifacts.** `lab/lib/lesson_043.ex`, `lab/examples/043-supervision.exs`, and `lab/test/043-supervision_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/043-supervision.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/043-supervision_test.exs)
```

**Baseline observations.** The supervisor survives, the old PID terminates, a different child PID starts, and its state is 0 from init, not the previous 5.

**Changed input or failure.** Crash successive replacements beyond a deliberately small configured restart intensity in an isolated tree; observe the supervisor also terminate. Keep this failure away from the main test process.

**Driver verification.** Use monitors and bounded readiness polling or acknowledgements, not fixed sleeps. Verify PID replacement, reinitialized state and restart-intensity behavior. Stop surviving trees and distinguish restarted child from continued old process. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Supervision re-establishes processes according to policy. It does not automatically recover volatile state, retry an operation safely or make a repeatedly broken child healthy. Recovery state must have a separate source.

**Explicit exclusions.** Custom supervisors, persistence implementation, distributed failover and claims of guaranteed availability.

**Stop condition.** Restart, state loss and the bounded restart policy each have observable evidence.
