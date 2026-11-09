# 022 · Choose membership and uniqueness with MapSet

**Outcome and question.** When do duplicates and sequence position stop being part of the problem?

**Prerequisites.** [021](021-repeatable-tests.md). Lists, Enum, immutable values and repeatable tests.

**Dispatch gate.** Core

**Language and library.** `MapSet.new/1`, `member?/2`, `put/2`, `intersection/2`, `size/1`; `Enum.uniq/1` comparison.

**Permitted scope.** Compare a list of selected labels with the unique membership view; intersect two selections. Explain that MapSet is a builtin struct without requiring custom struct definitions yet.

**Expected artifacts.** `lab/lib/lesson_022.ex`, `lab/examples/022-sets.exs`, and `lab/test/022-sets_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/022-sets.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/022-sets_test.exs)
```

**Baseline observations.** `[:tea, :tea, :coffee]` has list length 3 and set size 2; intersection with `[:coffee, :water]` contains only :coffee.

**Changed input or failure.** Adding :tea again leaves size 2, adding :water makes size 3 while the original is unchanged; an empty intersection has size 0.

**Driver verification.** Assert set equality and membership, never enumeration order. Cross-check unique cardinality with Enum.uniq and keep a list example where duplicate counts matter. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Sets model membership and uniqueness; lists preserve order and multiplicity. The builtin solves the membership problem without a custom tree or hash table.

**Explicit exclusions.** Custom sets, internal hashing claims and sorting merely to pretend sets have order.

**Stop condition.** Duplicate, membership, intersection and preserved-original cases demonstrate the representation tradeoff.
