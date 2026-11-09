# 010 · Transform a map without changing its source

**Outcome and question.** What remains available after replacing or adding a keyed value?

**Prerequisites.** [009](009-map-fetch.md). Maps, fetch results and rebinding versus mutation.

**Dispatch gate.** Core

**Language and library.** `Map.put/3`, `Map.fetch/2`; immutable map values.

**Permitted scope.** Bind an original map, produce a changed map, and fetch the same key from each. Use a new binding before optionally demonstrating rebinding.

**Expected artifacts.** `examples/010-map-put.exs`, with concise explanation beside the expressions.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
elixir examples/010-map-put.exs
```

**Baseline observations.** Replacing `"drink" => "tea"` with `"coffee"` changes the new lookup only; the original still returns `{:ok, "tea"}` and both maps have size 1.

**Changed input or failure.** Insert a previously missing `"size" => 2`; new size is 2, old lookup remains :error. Starting from `%{}` also creates a one-entry result.

**Driver verification.** Compare old/new values and sizes for replace and insert. Inspect that no mutation or deep-copy claim is used to explain the observation. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Map.put returns a map; retaining or rebinding that returned value is the caller's decision. Immutable updates enable before/after reasoning without requiring a custom store.

**Explicit exclusions.** Processes, nested updates, performance claims and compatibility wrappers.

**Stop condition.** Replacement, insertion and empty-map insertion preserve the original as expected.
