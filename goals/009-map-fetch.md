# 009 · Distinguish present, empty and missing values

**Outcome and question.** Can a lookup distinguish a present empty value from an absent key?

**Prerequisites.** [008](008-maps.md). Map construction, atom tags, tuples, strings, empty strings and call arity.

**Dispatch gate.** Core

**Language and library.** `Map.fetch/2`, `Map.get/3`; installed `h(Map.fetch/2)`.

**Permitted scope.** Use a map with `"full" => "tea"`, `"empty" => ""`, and `"unset" => nil`. Inspect returned terms directly; branch handling comes later.

**Expected artifacts.** `examples/009-map-fetch.exs`, with concise explanation beside the expressions.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
elixir examples/009-map-fetch.exs
```

**Baseline observations.** Fetch returns `{:ok, "tea"}`, `{:ok, ""}`, and `{:ok, nil}` for the three present keys, while fetching `"missing"` returns `:error`.

**Changed input or failure.** Fetch any key from `%{}` and get `:error`; contrast a map containing that key with an empty string value.

**Driver verification.** Run all five lookups and compare exact term shapes, including the bare atom :error. Read the installed contract and check the explanation against the actual results. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Presence and payload are different facts. Map.fetch preserves both through a tagged result, while a defaulted lookup can erase that distinction. Empty map, empty string and missing key are different cases.

**Explicit exclusions.** Case handling, exceptions, custom lookup wrappers and application architecture.

**Stop condition.** Present, empty payload, nil payload, missing key and empty-map cases agree with the documented contract.
