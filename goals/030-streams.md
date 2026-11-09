# 030 · Observe eager and lazy enumeration

**Outcome and question.** When does work happen if only a prefix of transformed input is needed?

**Prerequisites.** [018](018-enum-transform.md), [020](020-pipelines.md), [021](021-repeatable-tests.md). Enum transformations, closures, pipelines and test assertions.

**Dispatch gate.** Core

**Language and library.** `Enum.map/2`, `Stream.map/2`, `Stream.iterate/2`, `Enum.take/2`; bounded enumeration.

**Permitted scope.** Instrument a small finite transformation with visible callback markers. Build an equivalent stream before enumerating it, then take two values. Use an infinite stream only with an explicit finite consumer.

**Expected artifacts.** `lab/lib/lesson_030.ex`, `lab/examples/030-streams.exs`, and `lab/test/030-streams_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/030-streams.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/030-streams_test.exs)
```

**Baseline observations.** On `[1, 2, 3, 4]`, eager map performs four doubling callbacks before take returns `[2, 4]`; stream construction performs none and its take performs two.

**Changed input or failure.** Take zero from the stream and observe no callbacks. Taking three from an infinite increasing stream terminates with `[1, 2, 3]`.

**Driver verification.** Compare results and captured callback counts. Check that every unbounded source has a bounded consumer and that repeating enumeration is explained as repeating work. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Laziness delays traversal and can avoid unused work; it does not automatically cache, parallelize or bound every downstream buffer. Enum remains simpler when all data is small and needed.

**Explicit exclusions.** File input, concurrency, memory benchmarks and claims that lazy always means faster.

**Stop condition.** Construction, partial consumption and zero consumption have observed callback evidence.
