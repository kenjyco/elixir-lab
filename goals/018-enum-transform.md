# 018 · Filter and map with Enum

**Outcome and question.** How can a programmer state a collection transformation without managing recursive traversal?

**Prerequisites.** [015](015-closures.md), [017](017-list-traversal.md). Anonymous functions, list traversal and equality of returned collections.

**Dispatch gate.** Core

**Language and library.** `Enum.filter/2`, `Enum.map/2`; ranges; `rem/2`; eager enumeration.

**Permitted scope.** Filter even integers from a small list, then square them with explicit intermediate bindings. Introduce the enumerable idea through lists and ranges, without implementing protocols.

**Expected artifacts.** `examples/018-enum-transform.exs`, with concise explanation beside the expressions.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
elixir examples/018-enum-transform.exs
```

**Baseline observations.** `[1, 2, 3, 4]` yields `[2, 4]` then `[4, 16]`.

**Changed input or failure.** An all-odd input yields `[]`; `[2, 2]` preserves multiplicity and produces `[4, 4]`. A finite range produces the same baseline result.

**Driver verification.** Compare the baseline and all-odd/duplicate outcomes, and inspect that callback order and intermediate collections are described accurately. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Enum supplies traversal while callbacks supply decisions and transformations. These operations eagerly construct their results. Standard functions express intent more directly than a bespoke recursive loop here.

**Explicit exclusions.** Pipelines, lazy streams, custom Enumerable implementations and benchmarks.

**Stop condition.** Filtering, mapping, empty output and duplicate preservation have concrete evidence.
