# 045 · Test whether shared reads justify ETS

**Outcome and question.** Would direct shared reads solve a concrete coordination bottleneck, and who owns the table lifetime?

**Prerequisites.** [043](043-supervision.md), [044](044-backpressure.md). State ownership, process failure, supervision and measured workload bounds.

**Dispatch gate.** Conditional E — dispatch only after Goal 044 records a concrete shared-read requirement and a GenServer baseline that fails that requirement. The driver must cite that evidence and the approved branch selection before starting; otherwise skip this branch, not BEAM fundamentals.

**Language and library.** `:ets.new/2`, `insert/2`, `lookup/2`, `delete/1`; protected tables and owner lifetime; GenServer baseline.

**Permitted scope.** Use the reservation occupancy from Goal 042 as a small shared-read workload with two readers and one writer. Keep its GenServer status call as the baseline. If the dispatch gate passes, demonstrate an unnamed protected ETS table containing an occupancy record, with explicitly shared table identifier; test ownership without claiming persistence.

**Expected artifacts.** `lab/lib/lesson_045.ex`, `lab/examples/045-ets-ownership.exs`, and `lab/test/045-ets-ownership_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/045-ets-ownership.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/045-ets-ownership_test.exs)
```

**Baseline observations.** Both readers see an acknowledged inserted value. Only the owner can write to the protected table; successful lookup returns a list of matching objects.

**Changed input or failure.** Stop the owner and show that the table disappears; a replacement owner starts with an empty table. Reject an unauthorized writer in an isolated probe.

**Driver verification.** Compare lookup results with the GenServer baseline, test access restrictions and loss on owner death. Measure the actual read coordination pressure named by the gate; do not infer superiority from timing a tiny fixture once. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** ETS is a standard runtime facility for concurrent table access, with different ownership and atomic-operation semantics from passing every read through a server. It is not automatically durable or tied to a supervisor's lifetime.

**Explicit exclusions.** Custom concurrent maps, heirs/transfers, distributed tables and claiming ETS restores data after a crash.

**Stop condition.** If selected, baseline equivalence, access policy and owner-loss behavior are verified; otherwise leave the goal undispatched.
