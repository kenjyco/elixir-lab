# 039 · Compare linked failure with monitoring

**Outcome and question.** When should a failure propagate to another process instead of merely being reported?

**Prerequisites.** [038](038-monitors.md). Process exits, monitor notifications and independent observer processes.

**Dispatch gate.** Core

**Language and library.** `spawn_link/1`, `Process.link/1`, exit reasons; `Process.flag(:trap_exit, true)` in a narrowly isolated demonstration.

**Permitted scope.** Let an outer unlinked observer monitor a parent linked to a crashing child. Compare with a parent that merely monitors the same kind of child. Keep intentional crashes away from the test process.

**Expected artifacts.** `lab/lib/lesson_039.ex`, `lab/examples/039-links.exs`, and `lab/test/039-links_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/039-links.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/039-links_test.exs)
```

**Baseline observations.** The abnormal child exit terminates the linked parent; the monitored-only parent survives and reports DOWN.

**Changed input or failure.** A normally terminating linked child does not kill an ordinary parent. In a separate isolated demonstration, trapping exits turns a chosen catchable exit signal into an EXIT message.

**Driver verification.** Assert survivor/death facts and reasons via the outer observer; restore any changed flags inside their owning process and terminate all probes. Do not rely on log ordering or imply that :kill is trappable. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Links express a two-way fate relationship; monitors report one-way lifecycle events. Trapping exits is an advanced tool for explicit lifecycle handling, not a general way to make failed work safe.

**Explicit exclusions.** Supervision implementation, trapping exits in the test runner and blanket recovery from all crashes.

**Stop condition.** Abnormal propagation, normal exit and monitored survival demonstrate the distinct contracts.
