# 029 · Match binary segments with explicit byte sizes

**Outcome and question.** How can a binary pattern consume a fixed header and leave a remainder?

**Prerequisites.** [007](007-matching.md), [014](014-guards.md), [028](028-unicode.md). Pattern matching, guards, binary bytes and text-versus-data distinction.

**Dispatch gate.** Core

**Language and library.** `<<>>`; integer segment sizes and endianness; `binary-size(n)`; trailing `::binary`; `binary_part/3`.

**Permitted scope.** Use a two-byte unsigned integer header followed by two bytes of arbitrary data and a remainder. Explain bits in integer sizes versus bytes in binary-size and require an already-bound size where used.

**Expected artifacts.** `lab/lib/lesson_029.ex`, `lab/examples/029-binary-patterns.exs`, and `lab/test/029-binary-patterns_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/029-binary-patterns.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/029-binary-patterns_test.exs)
```

**Baseline observations.** Matching `<<1, 2, 65, 66, 67>>` as a big-endian 16-bit integer, two-byte binary and rest yields 258, `"AB"`, and `"C"`.

**Changed input or failure.** Little-endian interpretation yields 513; too-short input takes an explicit nonmatch branch instead of manufacturing missing bytes. A payload containing 255 remains valid binary data.

**Driver verification.** Assert integer interpretation, exact byte slices and short-input handling; compare the fixed slice with binary_part. No text operation may be used to count or slice arbitrary bytes. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Bit syntax expresses a binary layout directly. A pattern matches available data; it does not wait for future input. Endianness and units are part of the format contract.

**Explicit exclusions.** Frame loops, sockets, bit-level compression and a custom binary slicing library.

**Stop condition.** Header, payload, remainder, endianness and incomplete-layout behavior are verified.
