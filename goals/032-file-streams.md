# 032 · Consume a file in bounded pieces

**Outcome and question.** How can a caller consume part of a file without retaining the entire logical input?

**Prerequisites.** [029](029-binary-patterns.md), [030](030-streams.md), [031](031-files.md). File paths, binary byte sizes, lazy streams and finite consumers.

**Dispatch gate.** Core

**Language and library.** `File.stream!/3`, `Enum.take/2`, `Enum.reduce/3`; byte-chunk versus line mode; File.Stream Enumerable behavior.

**Permitted scope.** Use a six-byte fixture `abcdef` with `File.stream!(path, 2, [])` on Elixir 1.19.5, and compare line mode on a tiny CRLF text fixture. Explain protocol-backed enumeration only as the mechanism enabling Enum to consume a file stream.

**Expected artifacts.** `lab/lib/lesson_032.ex`, `lab/examples/032-file-streams.exs`, and `lab/test/032-file-streams_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021. Add only tiny fixtures under `lab/examples/fixtures/032/`. Use the installed argument order `(path, line_or_bytes, modes)`.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/032-file-streams.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/032-file-streams_test.exs)
```

**Baseline observations.** Byte enumeration yields `["ab", "cd", "ef"]`; taking two chunks yields `["ab", "cd"]`. Byte totals from a full reduction equal File.read byte_size.

**Changed input or failure.** With chunk size 4, chunks are `"abcd"` and `"ef"`; empty input yields none. Line mode normalizes CRLF to LF, so it is unsuitable for preserving arbitrary binary bytes.

**Driver verification.** Test chunk contents, final short chunk and byte totals. Check missing-file failure occurs during enumeration. Inspect docs for resource cleanup and avoid claiming take controls OS read-ahead or bounds an accumulator that keeps all chunks. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** A lazy producer plus bounded consumption limits exposed work, but raw reads may buffer ahead. Fixed-size byte chunks preserve bytes; line mode changes the unit and may normalize line endings.

**Explicit exclusions.** Custom Enumerable implementations, unbounded Enum.to_list on real input and frame decoding.

**Stop condition.** Byte and line contracts, partial consumption and resource-failure timing are demonstrated.
