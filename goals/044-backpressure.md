# 044 · Bound admitted work and expose overload

**Outcome and question.** How can a producer avoid sending work faster than a consumer can complete it?

**Prerequisites.** [032](032-file-streams.md), [040](040-tasks.md), [042](042-genserver.md), [043](043-supervision.md). Lazy consumption, Task concurrency, coordinated state, failure cleanup and supervision.

**Dispatch gate.** Core

**Language and library.** `Task.async_stream/3` with max_concurrency; GenServer protocol; `:queue` comparison for FIFO; explicit acknowledgements or credits.

**Permitted scope.** First run a finite job list through Task.async_stream with concurrency 2. Then demonstrate one coordinated producer holding at most two credits and sending the next job only after completion. Count admitted/in-flight work and expose a busy result at the admission boundary. Use an ordinary list or :queue only if a pending FIFO is actually needed.

**Expected artifacts.** `lab/lib/lesson_044.ex`, `lab/examples/044-backpressure.exs`, and `lab/test/044-backpressure_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/044-backpressure.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/044-backpressure_test.exs)
```

**Baseline observations.** With five barrier-controlled jobs, every job completes and measured admitted/in-flight work never exceeds 2; withheld completions stop further production.

**Changed input or failure.** An uncooperative sender can still fill the receiving mailbox with raw messages. A small bounded counterexample proves that application admission limits do not make BEAM mailboxes capacity-limited.

**Driver verification.** Assert completion count, maximum in-flight count, paused producer behavior and the measured mailbox counterexample. Release barriers and drain or terminate every process. Compare with the simpler Task stream before accepting any manual protocol. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Concurrency, pending application queues and process mailboxes are different bounds. Backpressure requires producer cooperation or an enforced upstream boundary; rejecting inside a callback cannot prevent messages already queued there.

**Explicit exclusions.** Load-testing infrastructure, a custom queue structure, production capacity claims and a promise to bound hostile senders.

**Stop condition.** The standard baseline, cooperative bound and explicit limit of that bound are all demonstrated.
