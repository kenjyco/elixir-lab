# 053 · Assemble a known complete batch by sorting offsets

**Outcome and question.** If every fragment is already available, does sorting solve reassembly?

**Prerequisites.** [019](019-aggregation.md), [022](022-sets.md), [029](029-binary-patterns.md), [050](050-frame-recursion.md). Enum aggregation, binary byte lengths, tuple records and complete-batch decoding.

**Dispatch gate.** F selected; Goals 019, 022, 029 and 050 verified. Goal 051 is not required for this batch baseline.

**Language and library.** `Enum.sort_by/2`, `Enum.map/2`, `IO.iodata_to_binary/1`; offset/byte-count tuples.

**Permitted scope.** Use an explicitly known-valid complete set of nonempty, non-overlapping fragments covering offsets starting at 0. Sort by byte offset and join payload binaries as iodata. Explain iodata briefly as nested byte/binary data accepted by IO.

**Expected artifacts.** `lab/lib/lesson_053.ex`, `lab/examples/053-batch-fragments.exs`, and `lab/test/053-batch-fragments_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/053-batch-fragments.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/053-batch-fragments_test.exs)
```

**Baseline observations.** Fragments `{4, <<0>>}`, `{0, <<3, "c">>}`, `{2, <<"at">>}` reconstruct `<<3, "cat", 0>>` after sorting and decode `["cat", ""]`.

**Changed input or failure.** Reverse the valid input order and get the same bytes. Use a documented gap example to show that naive sorting/joining would conceal missing offsets; it is outside the accepted input contract until Goal 054.

**Driver verification.** Assert exact reconstructed bytes and baseline decoder result for several orders, and exhibit the gap counterexample without presenting naive joining as a validator. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** For a complete valid batch, ordinary sorting plus joining is a strong baseline. Byte offsets describe layout, not arrival order. No custom tree or streaming buffer is needed merely because fragments arrived in a different sequence.

**Explicit exclusions.** Incremental release, accepting unvalidated external fragments and claiming a general reassembly API.

**Stop condition.** The complete-batch baseline and its explicit validation limitation are executable.
