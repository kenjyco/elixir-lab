# 038 · Observe process lifetime without joining its failure

**Outcome and question.** How can a caller learn that a worker died without dying with it?

**Prerequisites.** [036](036-request-reply.md), [037](037-timeouts.md). PIDs, references, receive patterns and process lifetime.

**Dispatch gate.** Core

**Language and library.** `spawn_monitor/1`, `Process.monitor/1`, `Process.demonitor/2`; `:DOWN` tuples.

**Permitted scope.** Monitor a bounded worker and distinguish its result message from its termination notification. Explain every field in the DOWN tuple and match the monitor reference.

**Expected artifacts.** `lab/lib/lesson_038.ex`, `lab/examples/038-monitors.exs`, and `lab/test/038-monitors_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/038-monitors.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/038-monitors_test.exs)
```

**Baseline observations.** A normal worker sends its result and a DOWN notification reports :normal; the monitoring caller continues.

**Changed input or failure.** A worker exits with a chosen failure reason and the caller receives that reason while remaining alive. Demonitor a separate controlled live worker with [:flush] and verify it does not leave a stale DOWN for that reference.

**Driver verification.** Use explicit barriers around the demonitor case and assert monitor references/reasons rather than PID rendering. Ensure all processes terminate and flush only messages belonging to the example. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Monitoring is one-way observation. A result and process death are different events; a snapshot such as Process.alive? cannot prove a later operation will succeed. Atomic spawn-and-monitor avoids an avoidable observation race.

**Explicit exclusions.** Links, restart policies, global process registries and asserting no process can die between checks.

**Stop condition.** Normal completion, abnormal death and monitor cleanup are independently verified.
