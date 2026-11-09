# 047 · Match one complete length-prefixed frame

**Outcome and question.** How does one byte specify the payload length of a small binary message?

**Prerequisites.** [029](029-binary-patterns.md), [021](021-repeatable-tests.md). Byte counts, binary patterns, remainders and assertions; no BEAM goals required.

**Dispatch gate.** Optional framing path F — select this learning path explicitly; require Goals 021 and 029. Its goals are not prerequisites for the BEAM path.

**Language and library.** Unsigned 8-bit prefix; `binary-size(length)`; trailing binary; byte_size; pattern clauses.

**Permitted scope.** Define the format as a one-byte unsigned payload length followed by exactly that many bytes; maximum payload 255 bytes. Match one complete frame and retain trailing bytes. Introduce no streaming state.

**Expected artifacts.** `lab/lib/lesson_047.ex`, `lab/examples/047-one-frame.exs`, and `lab/test/047-one-frame_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/047-one-frame.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/047-one-frame_test.exs)
```

**Baseline observations.** `<<3, "cat", 1, "x">>` yields payload `"cat"` and rest `<<1, "x">>`.

**Changed input or failure.** `<<0>>` is a complete empty payload; `<<3, "ca">>` and `<<>>` are incomplete. A payload of `<<255>>` is data rather than invalid text.

**Driver verification.** Assert payload and exact remainder for all cases. Require incomplete data to be a declared result, not an empty message or fabricated padding. Check the format is documented beside the function. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Lengths count payload bytes, exclude the header, and need not describe UTF-8 text. This small pattern teaches the format; it does not establish that a custom parser is needed.

**Explicit exclusions.** Multiple-frame loops, processes, sockets and incremental buffers.

**Stop condition.** Complete, empty-payload, incomplete-header/body and arbitrary-byte cases are verified.
