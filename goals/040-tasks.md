# 040 · Use Task for bounded asynchronous work

**Outcome and question.** When can independent calculations use a standard process abstraction?

**Prerequisites.** [023](023-keywords.md), [024](024-structs.md), [030](030-streams.md), [038](038-monitors.md), [039](039-links.md). Closures, keyword options, struct values, streams, links, monitors and timeout ambiguity.

**Dispatch gate.** Core

**Language and library.** `Task.async/1`, `await/2`, `yield/2`, `shutdown/2`, `async_stream/3`; max_concurrency and timeout options.

**Permitted scope.** Run two independent arithmetic jobs and collect their results. Compare with direct calls, then use async_stream over a small finite list with maximum concurrency 2. Teach keyword options and returned task/result shapes in context.

**Expected artifacts.** `lab/lib/lesson_040.ex`, `lab/examples/040-tasks.exs`, and `lab/test/040-tasks_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/040-tasks.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/040-tasks_test.exs)
```

**Baseline observations.** Jobs for 2 and 3 return squares 4 and 9; the bounded stream over `[1, 2, 3]` yields successful results 1, 4 and 9.

**Changed input or failure.** A barrier-held task yields nil at a short timeout and is explicitly shut down. A crashing async child propagates failure to an isolated linked caller, as documented.

**Driver verification.** Assert result equivalence and cleanup; use acknowledgements to measure at most two active stream jobs. Verify the timeout task terminates after shutdown and keep crash probes outside the test process. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Task packages linked, monitored work whose result belongs to a caller. Starting async creates an obligation to await or yield and shut down; async is not automatic failure isolation. Bounded concurrency is distinct from bounding all queued input.

**Explicit exclusions.** Throughput claims, detached background jobs, retry frameworks and infinite input collected into a list.

**Stop condition.** Results, bounded concurrency and timeout/failure cleanup are verified.
