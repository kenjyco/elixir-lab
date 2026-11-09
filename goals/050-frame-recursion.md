# 050 · Decode a variable-size complete batch recursively

**Outcome and question.** How can the same operation consume zero, two or many complete frames?

**Prerequisites.** [016](016-recursion.md), [017](017-list-traversal.md), [049](049-two-frames.md). Recursive base/progress arguments, accumulators and one-frame remainder handling.

**Dispatch gate.** F selected; Goals 016, 017 and 049 verified.

**Language and library.** Recursive clauses around :erlang.decode_packet; reverse accumulator; explicit finalization result.

**Permitted scope.** Decode complete frames until no bytes remain, preserving payload order. Declare an incomplete trailing frame as a separate result containing already-decoded payloads and exact leftover bytes; preserve decoder errors distinctly.

**Expected artifacts.** `lab/lib/lesson_050.ex`, `lab/examples/050-frame-recursion.exs`, and `lab/test/050-frame-recursion_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/050-frame-recursion.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/050-frame-recursion_test.exs)
```

**Baseline observations.** `<<1, "A", 0, 1, "B">>` yields `["A", "", "B"]`; empty input yields an empty batch.

**Changed input or failure.** `<<1, "A", 2, "B">>` yields one completed payload and leftover `<<2, "B">>` as incomplete. A constrained packet limit preserves an error, not an infinite retry.

**Driver verification.** Test zero, one and several frames, the empty-payload frame, incomplete tail and decoder rejection. Assert each successful recursion consumes at least the header byte and total consumed plus remaining equals original byte size. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** The termination measure is remaining bytes, not payload length. A zero-length payload is still progress because its header is consumed. This is established recursive framing over a standard decoder.

**Explicit exclusions.** Custom framing algorithms, out-of-order input and throwing away partial results.

**Stop condition.** Variable batch sizes, byte conservation, order and explicit incomplete/error outcomes are verified.
