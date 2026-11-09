# 023 · Use keyword lists for ordered options

**Outcome and question.** Why are some option values represented as lists rather than maps?

**Prerequisites.** [006](006-lists.md), [009](009-map-fetch.md), [021](021-repeatable-tests.md). Lists of tuples, atoms, maps and ExUnit assertions.

**Dispatch gate.** Core

**Language and library.** Keyword syntax; `Keyword.get/3`, `get_values/2`, `put/3`; `Keyword` and `Map` contracts.

**Permitted scope.** Expand `[mode: :fast, mode: :safe, limit: 2]` into its atom-key tuple-list form. Demonstrate lookup and replacement; explain keyword arguments as data rather than a separate magical type.

**Expected artifacts.** `lab/lib/lesson_023.ex`, `lab/examples/023-keywords.exs`, and `lab/test/023-keywords_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/023-keywords.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/023-keywords_test.exs)
```

**Baseline observations.** Keyword.get for :mode returns :fast and get_values returns `[:fast, :safe]` in order.

**Changed input or failure.** Putting mode :steady leaves exactly one :mode entry and leaves the original duplicate entries intact; a missing key uses the supplied default.

**Driver verification.** Assert duplicate counts, get_values order and missing behavior. Compare with a map where one key can have only one current value; avoid assumptions about put's unrelated entry positions unless documented. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Keyword lists preserve sequence and can repeat atom keys; maps express unique keyed lookup. Read each API's duplicate handling rather than treating the representations as interchangeable.

**Explicit exclusions.** A configuration framework, dynamic atoms and arbitrary collection benchmarks.

**Stop condition.** The duplicate, replacement and missing-option contracts are verified.
