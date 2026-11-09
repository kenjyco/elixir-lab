# 048 · Compare the frame match with OTP packet decoding

**Outcome and question.** Which parts of the teaching parser does the runtime already provide?

**Prerequisites.** [047](047-one-frame.md). The exact one-byte frame format and complete/incomplete distinctions.

**Dispatch gate.** F selected; Goal 047 verified. A disagreement with the installed runtime must be resolved before advancing.

**Language and library.** `:erlang.decode_packet/3`; Erlang module atom and remote-call notation; packet_size option.

**Permitted scope.** Compare Goal 047 with decode_packet type 1. Explain the success tuple, incomplete total-size hint and error tuple using installed OTP documentation; keep the runtime as the default framing baseline.

**Expected artifacts.** `lab/lib/lesson_048.ex`, `lab/examples/048-otp-packet.exs`, and `lab/test/048-otp-packet_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/048-otp-packet.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/048-otp-packet_test.exs)
```

**Baseline observations.** `<<3, "cat">>` returns `{:ok, "cat", ""}`; `<<3, "ca">>` returns `{:more, 4}`; `<<0>>` returns `{:ok, "", ""}`.

**Changed input or failure.** Empty input returns `{:more, :undefined}`; a length-3 frame with `[packet_size: 2]` returns `{:error, :invalid}`. A trailing complete frame remains in Rest.

**Driver verification.** Assert all documented shapes on the installed runtime and compare successful payload/rest pairs with Goal 047. Inspect a short relevant local OTP source/doc section; do not copy the implementation. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** The :more number is expected total packet size, not bytes missing. OTP already handles framing distinctions and limits; the teaching match serves understanding, while the standard decoder is the baseline for later work.

**Explicit exclusions.** Socket setup, unsupported packet formats, compatibility wrappers and replacing OTP on intuition.

**Stop condition.** The comparison covers complete, incomplete, empty and rejected frames and records why OTP is the normal choice.
