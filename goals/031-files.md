# 031 · Read a small file through explicit IO contracts

**Outcome and question.** How can an example read input reproducibly without depending on the caller's working directory?

**Prerequisites.** [023](023-keywords.md), [026](026-exceptions.md), [028](028-unicode.md). Strings, ordinary errors, exceptions and keyword options.

**Dispatch gate.** Core

**Language and library.** `Path.join/2`, `__DIR__`, `File.read/1`, `File.read!/1`, `IO.inspect/1`; tagged file errors.

**Permitted scope.** Add a tiny text fixture next to the example and locate it relative to the source file. Separate reading bytes from interpreting lines. Explain __DIR__ as a source-location convenience.

**Expected artifacts.** `lab/lib/lesson_031.ex`, `lab/examples/031-files.exs`, and `lab/test/031-files_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021. Add only tiny, declared fixtures under `lab/examples/fixtures/031/`; tests use their own temporary paths when necessary. Replay from the parent directory without Mix using `(cd .. && elixir -r elixir-lab/lab/lib/lesson_031.ex elixir-lab/lab/examples/031-files.exs)`; keep this lesson module self-contained so that command works.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/031-files.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/031-files_test.exs)
```

**Baseline observations.** Read a fixture containing `tea\ncoffee\n`; the successful tuple contains those exact bytes and the raising variant returns the same binary.

**Changed input or failure.** Read a deliberately nonexistent sibling path: File.read returns `{:error, :enoent}` and File.read! raises File.Error. An empty fixture is a successful empty binary.

**Driver verification.** Run from the declared project command and from a different working directory with an explicit script path; assert identical bytes. Assert missing-path outcomes without depending on OS-specific error prose. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Paths identify resources and current directory is ambient state. File.read reads the entire file into memory; ordinary errors and raising variants serve different caller needs. Output formatting belongs to IO, not the data itself.

**Explicit exclusions.** User-file writes, recursive filesystem scans, persistence design and external data downloads.

**Stop condition.** Existing, missing and empty fixtures work reproducibly with clear resource paths.
