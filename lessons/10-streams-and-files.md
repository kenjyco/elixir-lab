# 10 · Laziness, files, and bounded consumption

When does work happen, and what does consuming only a prefix actually bound? So far, `Enum.map/2` has visited its input before returning a list. If we need just two transformed values, taking two from that completed list cannot recover the work already spent on the rest. A lazy transformation changes **when traversal happens**. A file stream adds a second question: when is an external resource opened, and how long must it remain open?

We will keep three things separate: the **producer**, which supplies elements; the **consumer**, which requests and uses them; and the **retained state**, which must remain available as work proceeds. This connects [eager traversal](05-recursion-and-enum.md), [pipelines and accumulators](06-summaries-and-tests.md), [failure contracts](08-failure-contracts.md), and [byte versus text units](09-text-and-binaries.md).

**Every shell command below is invoked from the `elixir-lab` repository root.** Mix commands enter `lab/` in a subshell and place build output outside the checkout. All examples and tests exit successfully; deliberate file exceptions are handled inside them.

## A recipe is not a completed result

[Lesson030](../lab/lib/lesson_030.ex) exposes two ways to double a finite integer list. These are separate exact excerpts:

```elixir
  def eager_double(numbers) do
    Enum.map(numbers, fn number -> marked_double(number) end)
  end
```

```elixir
  def lazy_double(numbers) do
    Stream.map(numbers, fn number -> marked_double(number) end)
  end
```

Both callbacks call the same private helper:

```elixir
  defp marked_double(number) do
    IO.inspect(number, label: "double")
    number * 2
  end
```

The keyword option `label: "double"` makes inspection print a marker such as `double: 1`. The helper then returns the multiplication, not the inspected input. These markers make **callback invocation** observable; they are not measurements of speed or memory.

`Enum.map/2` traverses now and returns the transformed list. `Stream.map/2` constructs a lazy enumerable: a description of how to transform elements **when enumerated**. Construction does not invoke this callback. An enumerable is something ordinary `Enum` functions can traverse; it need not already contain a completed result list.

In [the example](../lab/examples/030-streams.exs), `numbers` is `[1, 2, 3, 4]`. The eager expression is:

```elixir
eager_prefix = numbers |> Lesson030.eager_double() |> Enum.take(2)
```

Recall that `|>` inserts the left value as the next call's first argument. It does not introduce laziness. `eager_double/1` first produces `[2, 4, 6, 8]`, invoking all four callbacks. Only then does `Enum.take/2` receive that list and return `[2, 4]`.

For a positive amount, `Enum.take(enumerable, amount)` returns a list containing at most that many leading elements. With the lazy map, this consumer drives the transformations: request the first element, double `1`; request the second, double `2`; then halt. The third and fourth doubling callbacks are unnecessary and do not run.

| Operation in this example | Doubling markers during that operation | Result |
| --- | --- | --- |
| Eager map | `1`, `2`, `3`, `4` | `[2, 4, 6, 8]` |
| Take two from its result | None | `[2, 4]` |
| Construct lazy map | None | A lazy enumerable |
| Take two from lazy map | `1`, `2` | `[2, 4]` |
| Take zero from the same stream | None | `[]` |
| Take two from the same stream again | `1`, `2` again | `[2, 4]` |

The repeated take is important. This list-backed stream is a reusable **recipe**, not a cache of transformed values and not a shared cursor advanced by the first take. Enumerating again starts from the beginning and repeats effects as well as arithmetic. Immutability does not make effectful callbacks run only once.

Run the example from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/030-streams.exs)
```

Watch the boundaries between the printed headings. All four eager markers precede `eager result: [2, 4]`. No markers appear between lazy construction and `Construction finished: no double markers`. The first lazy take prints two markers, zero take prints none, and repeated take prints the first two again.

### An endless source needs a consumer that can stop

The same example finishes with this exact expression:

```elixir
increasing_prefix =
  Stream.iterate(1, fn number -> number + 1 end)
  |> Enum.take(3)
```

`Stream.iterate(start_value, next_fun)` emits the starting value, then generates each successive value by calling the one-argument function on the previous value. Here the sequence is `1, 2, 3, ...`, with no final element. The explicit positive take returns `[1, 2, 3]` and stops.

Do not replace that consumer with full collection or a negative take. Taking from the end requires reaching an end this source does not have. Laziness makes the source usable one element at a time; it does not make an infinite whole available as a finite result.

Nothing here starts background execution. The consumer causes work during enumeration. A lazy recipe is not a process, parallel computation, or an inherent speed guarantee. Nor has the source list vanished: the finite list-backed recipe still has its input available. We have avoided unused **transformations**, not proved that all input storage is bounded.

## Name a file independently of the caller's directory

A file path identifies an external resource. A bare relative path is interpreted using the current working directory—ambient state that may change depending on how a script is launched. `__DIR__` instead denotes the absolute directory of the **source file containing it**.

[Lesson031](../lab/lib/lesson_031.ex) contains:

```elixir
  def read_fixture(name) do
    directory = Path.join(__DIR__, "../examples/fixtures/031")
    File.read(Path.join(directory, name))
  end
```

Here `__DIR__` refers to `lab/lib/`, and `..` in the joined path leads to its parent. `Path.join/2` combines path components; it neither validates a fixture name nor opens a file. This helper accepts the fixed fixture names used by the lesson, not arbitrary untrusted paths under a new validation policy.

The [example](../lab/examples/031-files.exs) constructs paths from its own directory instead:

```elixir
directory = Path.join(__DIR__, "fixtures/031")
drinks_path = Path.join(directory, "drinks.txt")
empty_path = Path.join(directory, "empty.txt")
missing_path = Path.join(directory, "missing.txt")
```

These two source locations lead to the same fixtures. Neither path construction establishes that the target exists. The file operation supplies that evidence.

### Whole-file bytes, with two failure contracts

`File.read(path)` eagerly reads the entire file and returns `{:ok, binary}` or `{:error, reason}`. `File.read!(path)` returns the binary directly on success and raises `File.Error` on failure. The trailing `!` is part of the function's name, following a naming convention for a raising variant; it is not magic exception syntax.

For [the LF fixture](../lab/examples/fixtures/031/drinks.txt), both successful readers preserve exactly `"tea\ncoffee\n"`: 11 bytes, including the final LF. Reading does not split lines, remove terminators, validate UTF-8, or establish that arbitrary files are text. As Chapter 09 showed, a binary can contain arbitrary bytes.

Run from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/031-files.exs)
```

The opening observations are:

```text
File.read result: {:ok, "tea\ncoffee\n"}
File.read! binary: "tea\ncoffee\n"
stored byte count: 11
```

`IO.inspect` displays a representation with escaped newlines here. `IO.puts(bytes)` renders the stored LF bytes and adds a display newline of its own, so the existing final LF produces a blank line afterward. That extra display newline is not a twelfth stored byte. The example checks that the binary remains unchanged after printing.

The changed cases distinguish absence from emptiness:

| Resource | `File.read/1` | `File.read!/1` |
| --- | --- | --- |
| Existing 11-byte fixture | `{:ok, "tea\ncoffee\n"}` | `"tea\ncoffee\n"` |
| [Empty fixture](../lab/examples/fixtures/031/empty.txt) | `{:ok, ""}` | `""` |
| Deliberately absent sibling | `{:error, :enoent}` | Raises `File.Error` |

Empty is successful data, not an error. `:enoent` is the missing-path reason here; it is not the meaning of every file error. Permission failures, for example, have other reasons. Choose the tuple-returning function when the caller should branch on an ordinary failure value; choose the raising contract when failure should interrupt normal evaluation. The example narrowly rescues its deliberate missing-file exception and displays `{:raised, File.Error}`—that tuple is the demonstration's representation, not a return value from `File.read!/1`.

To try the same file reads with a different working directory, run this from the learner checkout root.

```sh
(cd examples && elixir -r ../lab/lib/lesson_031.ex ../lab/examples/031-files.exs)
```

The ordinary Mix command runs with `lab/` as its working directory. This subshell selects the checkout’s top-level `examples/` directory. From there, `-r` loads the module before Elixir evaluates the script. Each source file’s `__DIR__` still points to its own directory, so both commands read the same fixtures and print the same observations.

For tiny whole inputs, `File.read/1` is often the clearest solution. Its limit is equally clear: a successful read returns the **entire file as one binary**. If the desired result is a small prefix or a running summary of a large file, that interface retains more input than the task requires.

## A file stream supplies pieces when consumed

In installed Elixir 1.19.5, the argument order is **`File.stream!(path, line_or_bytes, modes)`**. The second argument chooses lines or a positive number of bytes; the third supplies file modes. In this lesson, `[]` uses the ordinary modes without an encoding or byte-transforming option.

[The file-stream example](../lab/examples/032-file-streams.exs) builds `File.stream!(path, 2, [])` for [six.bin](../lab/examples/fixtures/032/six.bin), exactly `abcdef` with no newline. It returns a `File.Stream`, whose `Enumerable` implementation is the mechanism allowing `Enum` to consume it. No custom traversal implementation is needed in our code.

Construction does **not** open this file. Each enumeration opens it anew. Consequently, collecting the stream once and taking two afterward are two independent enumerations, not continuation from a saved file position. They are not cached reads either; in general, an external file could change between enumerations.

Run from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/032-file-streams.exs)
```

The following observations separate the units and consumers:

| Source and mode | Exposed elements | Meaning |
| --- | --- | --- |
| `abcdef`, 2-byte chunks, full collection | `["ab", "cd", "ef"]` | Six bytes in three pieces |
| Same stream, take two | `["ab", "cd"]` | Two elements, four exposed bytes |
| `abcdef`, 4-byte chunks, full collection | `["abcd", "ef"]` | Final piece may be shorter |
| [Empty binary fixture](../lab/examples/fixtures/032/empty.bin), byte mode | `[]` | No chunks, not one empty chunk |
| [CRLF fixture](../lab/examples/fixtures/032/drinks-crlf.txt), 5-byte chunks | `["tea\r\n", "coffe", "e\r\n"]` | All 13 raw bytes preserved |
| Same CRLF fixture, `:line` | `["tea\n", "coffee\n"]` | CRLF normalized to LF; 11 emitted bytes |

A chunk is one emitted binary. A positive byte count bounds its size, not its Unicode units or line boundaries. The short final chunk is not padded. Conversely, `:line` emits lines including their LF terminators here, but normalizes CRLF. Thus line mode is not an exact-byte preservation strategy, and a very long line can require a very large element and buffer. The example's `Enum.to_list/1` calls deliberately collect only declared tiny fixtures to expose exact contents; they are not recipes for bounded retention on real large input.

### A small result can require reading the entire input

[Lesson032](../lab/lib/lesson_032.ex) computes a byte total without retaining a list of chunks:

```elixir
  def byte_total(path, chunk_size) when is_integer(chunk_size) and chunk_size > 0 do
    path
    |> File.stream!(chunk_size, [])
    |> Enum.reduce(0, fn chunk, total -> total + byte_size(chunk) end)
  end
```

The guard requires a positive integer chunk size. The pipe supplies `path` as the first stream argument, preserving the installed argument order. As in Chapter 06, the reduce callback receives **element first, accumulator second**. Its invariant is: `total` counts the bytes in all chunks visited so far. Zero represents no visits; adding `byte_size(chunk)` preserves that meaning.

The six-byte fixture reduces to `6`, the empty fixture to `0`, and raw CRLF input to `13`. Changing chunk boundaries does not change these totals. But this consumer traverses the **whole file**: bounded per-element size is not bounded total work.

Separate the retained states carefully. `Enum.take(stream, 2)` retains a two-element output list. `Enum.to_list(stream)` retains every emitted chunk. This reduction carries a scalar integer total rather than all chunks; the integer's representation can still grow with the total. With fixed chunk size, no references to old chunks kept by the caller, and the ordinary resource buffers, it avoids accumulating the whole logical input. None of that bounds an arbitrary callback that saves every chunk elsewhere, nor removes an already-retained whole-file input. These are logical retention distinctions, not measured physical-memory guarantees.

### Failure timing and resource lifetime belong to enumeration

The example constructs a stream for a deliberately absent `missing.bin`. Construction succeeds. `Enum.take(missing_stream, 0)` returns `[]` without opening it; `Enum.take(missing_stream, 1)` attempts to open it and raises `File.Error`. The example handles that one expected exception, so the shell command still succeeds. The bang does not mean opening must happen during construction. Nor does successful construction promise that later I/O will succeed. Errors while reading can also interrupt enumeration and need not have the same exception class as an open failure.

The installed [File.Stream implementation](https://github.com/elixir-lang/elixir/blob/v1.19.5/lib/elixir/lib/file/stream.ex) explains cleanup, beyond what chunk-output tests establish. Its constructor builds stream data and modes. Its enumeration path uses `Stream.resource/3`: a lazy start function opens the file, a next function reads pieces, and `:file.close/1` is the cleanup callback. Once the resource has been opened for this ordinary enumeration, completion, an early halt such as positive take, or an exception during consumption runs cleanup. This is not a guarantee about abrupt process death or every possible descriptor condition. Our tests of returned chunks do not independently prove those operating-system conditions.

Finally, normal local raw streams use **read-ahead**: the underlying file layer may buffer bytes beyond those currently exposed to the consumer. Taking two 2-byte chunks bounds the returned elements to `"ab"` and `"cd"`; it does not prove exactly four bytes were read by the operating system or that an underlying cursor advanced exactly four bytes. Logical demand and physical I/O are different boundaries.

## Check the observations, then choose the simpler interface

Run each focused test file from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/030-streams_test.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/031-files_test.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/032-file-streams_test.exs)
```

Expected summaries are **5**, **3**, and **7 tests**, respectively, all with **0 failures** and exit status `0`. Seeds, timing, and execution order are not fixed output.

[The stream tests](../lab/test/030-streams_test.exs) use `ExUnit.CaptureIO.capture_io/1` to run a zero-argument function and return its captured output binary. Assertions of returned values go inside that function; assertions of exact markers go outside. Nested captures distinguish silent construction from later consumption. [The file tests](../lab/test/031-files_test.exs) require exact bytes and the missing/empty distinction. [The file-stream tests](../lab/test/032-file-streams_test.exs) check repeated enumeration, short chunks, CRLF normalization, totals across several chunk sizes, and delayed missing-file failure. Expected exceptions use `assert_raise File.Error`, not incidental OS prose or stack traces.

The versioned contracts for [Stream.map](https://hexdocs.pm/elixir/1.19.5/Stream.html#map/2), [Stream.iterate](https://hexdocs.pm/elixir/1.19.5/Stream.html#iterate/2), [Enum.take](https://hexdocs.pm/elixir/1.19.5/Enum.html#take/2), [File.read](https://hexdocs.pm/elixir/1.19.5/File.html#read/1), [File.stream!](https://hexdocs.pm/elixir/1.19.5/File.html#stream!/3), and [Stream.resource](https://hexdocs.pm/elixir/1.19.5/Stream.html#resource/3) support the library boundaries behind those observations.

Prefer ordinary `Enum` when all of a small input is needed, and `File.read` for tiny whole-file bytes. Reach for streams when delayed transformation, prefixes, or running summaries express the actual task. Always ask separately: **what produces elements, what stops consumption, and what remains retained?** Laziness answers when work is requested; it does not by itself answer caching, physical buffering, total work, or parallelism.

From here, choose either path, in either order. [Independent processes and owned state](11-processes-and-state.md) introduces an execution context that can act on its own. [Frames, remainders, and recursive progress](16-frames-and-remainders.md) uses binary patterns to find where one message ends and the next begins.

---

[Previous: 09](09-text-and-binaries.md) · [Course](README.md) · [Processes: 11](11-processes-and-state.md) · [Binary data: 16](16-frames-and-remainders.md)
