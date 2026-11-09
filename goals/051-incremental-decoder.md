# 051 · Carry incomplete frames across ordered chunks

**Outcome and question.** What state is necessary when a frame arrives in several ordered pieces?

**Prerequisites.** [050](050-frame-recursion.md). Complete-batch recursion, exact leftovers, immutable state and result contracts.

**Dispatch gate.** F selected; Goal 050 verified. Retain OTP decoding unless the comparison establishes a specific missing capability.

**Language and library.** Pure `new`, `feed`, `finish` operations; :erlang.decode_packet; binary concatenation; byte conservation.

**Permitted scope.** Represent decoder state with an ordinary map or tuple holding the incomplete suffix and required policy. Feed residual plus the next chunk through the standard decoder, emit complete payloads, and retain only the incomplete suffix. Establish this as the first component for a possible later composition.

**Expected artifacts.** `lab/lib/lesson_051.ex`, `lab/examples/051-incremental-decoder.exs`, and `lab/test/051-incremental-decoder_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/051-incremental-decoder.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/051-incremental-decoder_test.exs)
```

**Baseline observations.** Chunks `[<<3, "c">>, <<"at", 0>>]` emit nothing after the first feed and `["cat", ""]` after the second, with no residual.

**Changed input or failure.** Split the same bytes at every byte boundary, including empty chunks, and compare final payloads with Goal 050. Finish on `<<3, "ca">>` reports incomplete instead of success.

**Driver verification.** Assert every split agrees with the batch baseline, each emitted payload appears once, and complete bytes are never retained as an incomplete suffix. Trace one state transition by hand; test invalid packet policy separately. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** An incremental decoder is an established state machine: its prerequisite is contiguous ordered bytes. This implementation adapts the OTP decoder to chunk boundaries; it does not invent the framing algorithm. Account for concatenation/copy costs and payload-size bounds.

**Explicit exclusions.** Out-of-order fragments, processes, a custom collection and claims of zero-copy buffering.

**Stop condition.** State representation, operations, invariants, finish policy and all single-split equivalence checks are verified.
