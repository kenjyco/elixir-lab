# 054 · Reject gaps and overlap before joining bytes

**Outcome and question.** How can a complete batch prove that each byte has one valid position?

**Prerequisites.** [053](053-batch-fragments.md). Sorted batch assembly, byte offsets, guards, reduction and tagged errors.

**Dispatch gate.** F selected; Goal 053 verified. This validated batch result is the later equivalence oracle.

**Language and library.** `Enum.sort_by/2`, `Enum.reduce_while/3`; byte_size; integer guards; IO.iodata_to_binary after validation.

**Permitted scope.** Validate nonnegative integer offsets, binary nonempty payloads and a declared total byte length. After sorting, require each offset to equal the running next offset from 0 and the final offset to equal the declared total. Reject duplicates and overlaps explicitly; define empty batch with total 0 as valid.

**Expected artifacts.** `lab/lib/lesson_054.ex`, `lab/examples/054-validate-fragments.exs`, and `lab/test/054-validate-fragments_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/054-validate-fragments.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/054-validate-fragments_test.exs)
```

**Baseline observations.** The Goal 053 fragments with total 5 validate, reconstruct `<<3, "cat", 0>>` and produce the known two-message result.

**Changed input or failure.** Reject a gap, overlapping range, duplicate offset, negative/noninteger offset, empty fragment and mismatched total; a fragment beginning before the expected offset is not silently trimmed.

**Driver verification.** Assert every invalid category and that no bytes are joined before validation succeeds. Compare all six permutations of the three valid fragments with the same complete-batch result; use a tiny local permutation function with base/progress explanation, not a dependency. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Sorting determines order, while validation establishes continuity and uniqueness. The declared final extent is necessary to distinguish a complete short batch from a missing suffix. Strict rejection is a policy, not universal network semantics.

**Explicit exclusions.** Incremental insertion, merging overlaps, retransmission policy and a new collection type.

**Stop condition.** The validator proves complete coverage before assembly and each failure category has a counterexample.
