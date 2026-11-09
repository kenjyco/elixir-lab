# 037 · Expose the ambiguity of a timed-out operation

**Outcome and question.** Does a caller's timeout prove that the server did not perform the operation?

**Prerequisites.** [036](036-request-reply.md). Correlated requests, process state and finite receive timeouts.

**Dispatch gate.** Core

**Language and library.** `receive after`; correlation references; explicit commit/reply barriers.

**Permitted scope.** Create a controlled server that applies an addition, acknowledges application to a coordinator, then withholds the client reply until released. Let the client report timeout before releasing the reply.

**Expected artifacts.** `lab/lib/lesson_037.ex`, `lab/examples/037-timeouts.exs`, and `lab/test/037-timeouts_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/037-timeouts.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/037-timeouts_test.exs)
```

**Baseline observations.** The caller reports timeout while a coordinated state query proves the addition already happened; releasing the barrier produces the late reply carrying the original reference.

**Changed input or failure.** Retry the same logical addition without deduplication and observe a second application. Contrast with a new run where the reply arrives before the deadline.

**Driver verification.** Synchronize through acknowledgements, then assert timeout, actual state, late-reply identity and duplicate effect. Use time only for the event being taught, not a fragile relative-speed race; clean up clients and late messages. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** A timeout bounds how long the caller waits. It does not cancel work, reverse a state change or establish the outcome. Retry safety requires an explicit operation contract; correlation alone is not deduplication.

**Explicit exclusions.** Implementing a durable idempotency store, wall-clock benchmarks and promises of exactly-once delivery.

**Stop condition.** Both before/after-deadline outcomes and the unsafe retry have reproducible evidence.
