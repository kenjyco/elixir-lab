# 052 · Feed ordered file chunks without collecting the whole input

**Outcome and question.** Can a file feed the decoder incrementally while the consumer keeps only a small summary?

**Prerequisites.** [032](032-file-streams.md), [051](051-incremental-decoder.md). File byte streams, bounded consumption and incremental decoder state.

**Dispatch gate.** F selected; Goals 032 and 051 verified.

**Language and library.** `File.stream!/3`, `Enum.reduce/3` or `reduce_while/3`; Stream inspection where useful; Goal 051 feed/finish.

**Permitted scope.** Consume a tiny framed fixture in fixed byte chunks and count payloads/bytes without retaining all payloads. Separately stop after two payloads and make the early-stop policy explicit: unconsumed input is not finalized as a complete file.

**Expected artifacts.** `lab/lib/lesson_052.ex`, `lab/examples/052-streamed-frames.exs`, and `lab/test/052-streamed-frames_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/052-streamed-frames.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/052-streamed-frames_test.exs)
```

**Baseline observations.** For `<<1, "A", 0, 1, "B">>`, full consumption counts 3 messages and 2 payload bytes; the final residual is empty.

**Changed input or failure.** Chunk sizes 1, 2 and 4 give the same full summary. Truncate the last byte to get incomplete-at-EOF; early stopping after two messages is a deliberate partial result.

**Driver verification.** Compare full results with Goal 050, verify residuals, and instrument consumed chunks for early stopping. A chunk may contain extra decoded messages beyond the chosen prefix; define how those are counted/discarded without claiming the file was physically read only up to a frame boundary. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Input chunks and frame boundaries differ. The memory argument must include file buffering, incomplete suffix, per-chunk outputs and retained aggregate; a Stream name alone proves no bound. Binary mode preserves bytes, while line mode can transform input.

**Explicit exclusions.** Out-of-order input, streaming frameworks, infinite-memory payload lists and performance promises from tiny fixtures.

**Stop condition.** Full, truncated and deliberately partial consumption have distinct verified outcomes.
