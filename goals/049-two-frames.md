# 049 · Decode two complete frames without losing the remainder

**Outcome and question.** What must a second decode call receive after the first has succeeded?

**Prerequisites.** [048](048-otp-packet.md). OTP decoder success and incomplete shapes; ordinary function composition.

**Dispatch gate.** F selected; Goal 048 verified.

**Language and library.** Two explicit `:erlang.decode_packet/3` calls; tagged matching and byte remainders.

**Permitted scope.** Decode a known batch of exactly two frames by passing the first Rest to the second call. Return both payloads and final rest. This fixed-count example isolates remainder handling before a loop.

**Expected artifacts.** `lab/lib/lesson_049.ex`, `lab/examples/049-two-frames.exs`, and `lab/test/049-two-frames_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/049-two-frames.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/049-two-frames_test.exs)
```

**Baseline observations.** `<<1, "A", 1, "B">>` yields `"A"`, `"B"` and an empty final remainder.

**Changed input or failure.** With `<<0, 1, "B", 9>>`, first payload is empty, second is `"B"`, and final remainder is `<<9>>`; a missing second body is reported incomplete, not silently discarded.

**Driver verification.** Assert each intermediate Rest and final leftover bytes. Compare consumption counts with byte_size and ensure the second call never reuses the entire original input. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** A successful decode consumes exactly one frame and transfers responsibility for the remaining bytes to its caller. Payload emptiness says nothing about whether bytes were consumed.

**Explicit exclusions.** Recursion, incremental arrival state, file streaming and general batch APIs.

**Stop condition.** Both complete frames and trailing/incomplete remainder cases can be traced independently.
