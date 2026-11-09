# 055 · Test whether incremental reordering earns a structure

**Outcome and question.** Is releasing a contiguous prefix before the full batch arrives valuable enough to justify retained pending state?

**Prerequisites.** [032](032-file-streams.md), [051](051-incremental-decoder.md), [054](054-validate-fragments.md). Thorough language/collection fundamentals, incremental decoder invariants, validated batch baseline and bounded-resource reasoning.

**Dispatch gate.** Decision gate R — F selected; Goals 032, 051 and 054 verified. Goal 056 remains locked unless the evidence establishes a specific unmet operation/resource requirement and the owner approves that custom-structure proposal. Store the approval/dispatch record outside the learner repository.

**Language and library.** Ordinary list or Map storage; Enum.sort_by/reduce_while; standard `:gb_trees` and `:queue` contract comparison where their operations fit.

**Permitted scope.** Run a small arrival trace through the complete-batch baseline and a straightforward accumulated-list/map plus sort-and-prefix-scan baseline. Measure available prefix after each arrival, retained bytes and a transparent operation count. Investigate standard ordered structures before proposing a custom representation. Do not implement the proposed custom buffer here.

**Expected artifacts.** `lab/lib/lesson_055.ex`, `lab/examples/055-structure-decision.exs`, and `lab/test/055-structure-decision_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/055-structure-decision.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/055-structure-decision_test.exs)
```

**Baseline observations.** For total 5 and arrivals `{2, <<"at">>}`, `{0, <<3, "c">>}`, `{4, <<0>>}`, released prefix lengths under the incremental baseline are 0, 4, 1; the batch baseline waits for all data.

**Changed input or failure.** An in-order trace and a tiny complete batch may favor the simplest implementation. A missing initial fragment retains later bytes and emits none; demonstrate that resource limits and finish semantics are required.

**Driver verification.** Replay both baselines with exact output/retention traces; verify observations against Goal 054 and count operations without using wall time as a universal claim. Record a concrete falsifiable requirement and compare cost/complexity, not novelty. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Resequencing and reorder buffers are established techniques. A custom level-1 proposal must name representation, operations, invariants, invalid-input policy, a hand trace, plausible benefit and tests that could refute it. If no unmet requirement remains, the standard solution wins and the branch ends successfully.

**Explicit exclusions.** Automatically approving a custom structure, custom trees, speculative throughput targets and treating reaching this goal number as justification.

**Stop condition.** The executable comparison reaches either a documented standard-solution win or a reviewable proposal with an unmet requirement and disproof tests. No custom implementation is dispatched by this goal.
