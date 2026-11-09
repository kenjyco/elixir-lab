# 056 · Implement a justified contiguous-prefix buffer

**Outcome and question.** Can the approved representation release verified contiguous bytes while retaining fragments beyond a gap?

**Prerequisites.** [055](055-structure-decision.md). Approved gate R evidence; validated batch contract; immutable state and explicit resource limits.

**Dispatch gate.** Conditional R1 — requires explicit approval of the Goal 055 proposal plus current evidence that its stated pressure still exists. If the baseline wins, do not dispatch this goal. Goal 057 additionally requires an accepted buffer, not merely completed paperwork.

**Language and library.** Map/list or the approved standard-backed representation; pure new/insert/finish operations; byte intervals; no new dependencies.

**Permitted scope.** Implement only the approved resequencing buffer. Define state with next offset, pending non-overlapping fragments, total extent and pending-byte limit. Reject duplicate/overlapping, negative, empty and out-of-extent fragments. Determine the possible contiguous release, then check the remaining pending bytes against the cap; on rejection emit nothing and preserve the entire prior state. On acceptance release and delete exactly the contiguous prefix from next offset.

**Expected artifacts.** `lab/lib/lesson_056.ex`, `lab/examples/056-resequencing-buffer.exs`, and `lab/test/056-resequencing-buffer_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/056-resequencing-buffer.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/056-resequencing-buffer_test.exs)
```

**Baseline observations.** For the Goal 055 trace, first insertion emits nothing, second emits `<<3, "cat">>`, third emits `<<0>>`; finish succeeds with next offset 5 and no pending bytes.

**Changed input or failure.** Leave the initial gap unresolved, insert an overlap, repeat an already-released range and exceed a small pending-byte limit; each has its specified error or incomplete finish and leaves prior valid state intact.

**Driver verification.** Assert next-offset monotonicity, exact byte conservation, disjoint pending intervals beyond the gap, pending-byte count, no duplicate release and fail-without-change. With a cap at least the fixture total, compare all six valid arrival permutations with Goal 054; test a smaller cap separately. Run gate R's disproof test; abandon the proposed advantage if it fails. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** This is an established resequencing buffer, not a novel data structure. Explain actual operation costs for the chosen representation and where sorting/scanning or retained binary references still cost memory. A standard-backed implementation may be the winning design.

**Explicit exclusions.** A custom balanced tree, process wrappers, overlap merging, retransmission support and uncapped retained fragments.

**Stop condition.** The approved benefit survives its disproof tests and all invariants hold, or record its rejection and keep the simpler baseline; either outcome blocks unearned expansion.
