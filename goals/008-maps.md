# 008 · Represent values by keys

**Outcome and question.** How do you name fields without relying on tuple positions?

**Prerequisites.** [004](004-atoms.md), [005](005-tuples.md), [007](007-matching.md). Atoms versus strings, tuples, immutable bindings and basic matching.

**Dispatch gate.** Core

**Language and library.** Map literals `%{key => value}` and atom-key shorthand; `map_size/1`, `Map.get/3`; map subset patterns.

**Permitted scope.** Construct a tiny map with explicit string keys first, then an atom-key example. Explain commas, arrows and `%{}` before using library access. Prefer explicit Map calls; defer access sugar.

**Expected artifacts.** `examples/008-maps.exs`, with concise explanation beside the expressions.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
elixir examples/008-maps.exs
```

**Baseline observations.** For `%{"drink" => "tea", "size" => 2}`, size is 2, lookup of `"drink"` returns `"tea"`, and a subset pattern extracts 2 without requiring every key.

**Changed input or failure.** Look up atom `:drink` with default `:missing` and get `:missing`. Also show that an explicitly stored nil and a missing key both return nil with the default Map.get/2 behavior.

**Driver verification.** Compare values, not map print order. Verify the key-type distinction and the nil/missing ambiguity that motivates Goal 009. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** A map associates exact keys with values and has no promised traversal order. A map pattern specifies required entries, not the entire map. Defaulted lookup is convenient only when ambiguity is acceptable.

**Explicit exclusions.** Map.fetch, map updates, nested access, keyword lists and structs.

**Stop condition.** Keyed access, exact key identity and the default-value limitation are runnable.
