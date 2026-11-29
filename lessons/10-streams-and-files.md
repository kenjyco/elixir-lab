# 10 · Laziness, files, and bounded consumption

When does work happen, and what does consuming only a prefix actually bound? So far, `Enum.map` has visited its input before returning a list. If we need just two transformed values, taking two from that completed list cannot recover the work already spent on the rest. A lazy transformation changes **when traversal happens**. A file stream adds a second question: when is an external resource opened, and how long must it remain open?

We will keep three things separate: the **producer**, which supplies elements; the **consumer**, which requests and uses them; and the **retained state**, which must remain available as work proceeds. This connects [eager traversal](05-recursion-and-enum.md), [pipelines and accumulators](06-summaries-and-tests.md), [failure contracts](08-failure-contracts.md), and [byte versus text units](09-text-and-binaries.md).

**Every shell command below is invoked from the `elixir-lab` repository root.** Mix commands enter `lab/` in a subshell and place build output outside the checkout. All examples and tests exit successfully; deliberate file exceptions are handled inside them.

## A recipe is not a completed result

[ElixirLab.TraversalMarkers](../lab/lib/lesson_030.ex) exposes two ways to double a finite integer list. These are separate exact excerpts:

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

In `eager_double(numbers)`, `Enum.map` visits the numbers before it returns the list of doubles. In `lazy_double(numbers)`, `Stream.map` returns a lazy enumerable. It holds the recipe for transforming each element when a consumer asks for it. Construction alone never invokes this callback.

In [the example](../lab/examples/030-streams.exs), `numbers` is `[1, 2, 3, 4]`. The eager expression is:

```elixir
eager_prefix = numbers |> ElixirLab.TraversalMarkers.eager_double() |> Enum.take(2)
```

The first pipe turns the call into `ElixirLab.TraversalMarkers.eager_double(numbers)` and the second passes its result as the first argument to `Enum.take`. The pipe itself makes neither call lazy. For a positive amount, `Enum.take(enumerable, amount)` returns a list of at most that many leading elements; a zero amount returns `[]` without traversing.

The same example separates construction from consumption with `stream = ElixirLab.TraversalMarkers.lazy_double(numbers)` and `Enum.take(stream, 2)`. It then takes zero and takes two again from that same `stream`.

> See official docs on: [Enum.map/2](https://hexdocs.pm/elixir/1.19.5/Enum.html#map/2), [Stream.map/2](https://hexdocs.pm/elixir/1.19.5/Stream.html#map/2), [Enum.take/2](https://hexdocs.pm/elixir/1.19.5/Enum.html#take/2).

**Think it through.** Which `double:` markers belong to each step: the eager pipeline, stream construction, and each of the three takes on the stream? Does the final take start with `1`, resume at `3`, or reuse already doubled values without printing?

Run the example from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/030-streams.exs)
```

**Answer.** The eager pipeline completes the entire map before `Enum.take` sees a list. In the lazy pipeline, taking two requests and doubles the first two inputs, then halts without calling the callback for the third or fourth. Read the markers between the printed headings to separate the operations:

| Operation in this example | Doubling markers during that operation | Result |
| --- | --- | --- |
| Eager map | `1`, `2`, `3`, `4` | `[2, 4, 6, 8]` |
| Take two from its result | None | `[2, 4]` |
| Construct lazy map | None | A lazy enumerable |
| Take two from lazy map | `1`, `2` | `[2, 4]` |
| Take zero from the same stream | None | `[]` |
| Take two from the same stream again | `1`, `2` again | `[2, 4]` |

The repeated take is important. This list-backed stream is a reusable **recipe**, not a cache of transformed values and not a shared cursor advanced by the first take. Enumerating again starts from the beginning and repeats effects as well as arithmetic. Immutability does not make effectful callbacks run only once.

### An endless source needs a consumer that can stop

The same example finishes with this exact expression:

```elixir
increasing_prefix =
  Stream.iterate(1, fn number -> number + 1 end)
  |> Enum.take(3)
```

`Stream.iterate(start_value, next_fun)` emits the starting value, then generates each successive value by calling the one-argument function on the previous value. Here the sequence is `1, 2, 3, ...`, with no final element. The explicit positive take returns `[1, 2, 3]` and stops.

Do not replace that consumer with full collection or a negative take. Taking from the end requires reaching an end this source does not have. Laziness makes the source usable one element at a time; it does not make an infinite whole available as a finite result.

> See official docs on: [Stream.iterate/2](https://hexdocs.pm/elixir/1.19.5/Stream.html#iterate/2), [Enum.take/2](https://hexdocs.pm/elixir/1.19.5/Enum.html#take/2).

Nothing here starts background execution. The consumer causes work during enumeration. A lazy recipe is not a process, parallel computation, or an inherent speed guarantee. Nor has the source list vanished: the finite list-backed recipe still has its input available. We have avoided unused **transformations**, not proved that all input storage is bounded.

## Name a file independently of the caller's directory

A file path identifies an external resource. A bare relative path is interpreted using the current working directory—ambient state that may change depending on how a script is launched. `__DIR__` instead denotes the absolute directory of the **source file containing it**.

`Path.join(directory, name)` combines path components without checking whether the target exists. [ElixirLab.FixtureReader](../lab/lib/lesson_031.ex) uses it to locate a fixture before calling `File.read`, which reads the entire file as a binary on success:

> See official docs on: [__DIR__/0](https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#__DIR__/0), [Path.join/2](https://hexdocs.pm/elixir/1.19.5/Path.html#join/2).

```elixir
  def read_fixture(name) do
    directory = Path.join(__DIR__, "../examples/fixtures/031")
    File.read(Path.join(directory, name))
  end
```

Here `__DIR__` refers to `lab/lib/`, and `..` in the joined path leads to its parent. Joining path components neither validates the name nor opens the file. This helper is used with fixed fixture names; it is not a path validator.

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

> See official docs on: [File.read/1](https://hexdocs.pm/elixir/1.19.5/File.html#read/1), [File.read!/1](https://hexdocs.pm/elixir/1.19.5/File.html#read!/1).

The example calls `ElixirLab.FixtureReader.read_fixture("drinks.txt")` and `File.read!(drinks_path)` on [the LF fixture](../lab/examples/fixtures/031/drinks.txt), which stores `"tea\ncoffee\n"`. It repeats both reads for an empty fixture and a deliberately absent sibling. As Chapter 09 showed, a binary can contain arbitrary bytes; neither reader splits lines, removes terminators, or validates UTF-8.

**Think it through.** What does each call return for the LF fixture and for the empty one? Include the final LF when counting stored bytes. For the absent sibling, which call returns a value that the caller can branch on, and which interrupts evaluation?

Run from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/031-files.exs)
```

**Answer.** Both successful reads preserve exactly the same 11 bytes, including the final LF. The ordinary read wraps them in `{:ok, binary}`; the raising variant returns them directly:

```text
File.read result: {:ok, "tea\ncoffee\n"}
File.read! binary: "tea\ncoffee\n"
stored byte count: 11
```

`IO.inspect` displays a representation with escaped newlines here. `IO.puts(bytes)` renders the stored LF bytes and adds a display newline of its own, so the existing final LF produces a blank line afterward. That extra display newline is not a twelfth stored byte. The example checks that the binary remains unchanged after printing.

The changed cases distinguish absence from emptiness:

| Resource | `File.read(path)` | `File.read!(path)` |
| --- | --- | --- |
| Existing 11-byte fixture | `{:ok, "tea\ncoffee\n"}` | `"tea\ncoffee\n"` |
| [Empty fixture](../lab/examples/fixtures/031/empty.txt) | `{:ok, ""}` | `""` |
| Deliberately absent sibling | `{:error, :enoent}` | Raises `File.Error` |

Empty is successful data, not an error. `:enoent` is the missing-path reason here; it is not the meaning of every file error. Permission failures, for example, have other reasons. Choose the tuple-returning function when the caller should branch on an ordinary failure value; choose the raising contract when failure should interrupt normal evaluation. The example narrowly rescues its deliberate missing-file exception and displays `{:raised, File.Error}`—that tuple is the demonstration's representation, not a value returned by the failed read.

To try the same file reads with a different working directory, run this from the learner checkout root.

```sh
(cd examples && elixir -r ../lab/lib/lesson_031.ex ../lab/examples/031-files.exs)
```

The Mix command runs with `lab/` as its working directory. The second command selects the checkout’s top-level `examples/` directory, not `lab/examples/`. You can also replay from the checkout’s parent, starting at the repository root:

```sh
(cd .. && elixir -r elixir-lab/lab/lib/lesson_031.ex elixir-lab/lab/examples/031-files.exs)
```

This last spelling assumes the checkout is reachable from its parent as `elixir-lab/`; if you renamed it, substitute its directory name in both arguments. Neither direct invocation needs Mix: `-r` loads the self-contained module before Elixir evaluates the script. In all three invocations each source file’s `__DIR__` still points to its own directory, so the same fixtures are read and the same observations are printed.

For tiny whole inputs, `File.read(path)` is often the clearest solution. Its limit is equally clear: a successful read returns the **entire file as one binary**. If the desired result is a small prefix or a running summary of a large file, that interface retains more input than the task requires.

## A file stream supplies pieces when consumed

With the course’s Elixir 1.19.5 toolchain, `File.stream!(path, 2, [])` takes the file path first. The `2` requests chunks of up to two bytes. Passing `:line` in that position requests lines instead. The final `[]` uses the ordinary modes without any encoding or byte-transforming option.

[The file-stream example](../lab/examples/032-file-streams.exs) uses the two-byte setting on [six.bin](../lab/examples/fixtures/032/six.bin), exactly `abcdef` with no newline. It returns a `File.Stream`, whose `Enumerable` implementation is the mechanism allowing `Enum` to consume it. No custom traversal implementation is needed in our code.

Construction does **not** open this file. Each traversal that requests input opens it anew; there is no shared file position or cached read. An external file could change between traversals. `Enum.to_list(stream)` collects all emitted elements; `Enum.take(stream, 2)` collects a prefix measured in elements, not bytes.

> See official docs on: [File.stream!/3](https://hexdocs.pm/elixir/1.19.5/File.html#stream!/3), [Enum.take/2](https://hexdocs.pm/elixir/1.19.5/Enum.html#take/2).

**Think it through.** The example builds `stream = File.stream!(path, 2, [])` for `abcdef`, collects it, and then takes two from the same stream. Which binaries reach each consumer? What changes if the chunk size is four, or the input is empty? For `"tea\r\ncoffee\r\n"`, which mode preserves the original bytes: five-byte chunks or `:line`?

Run from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/032-file-streams.exs)
```

**Answer.** The take starts at the beginning again and receives two chunks, not two bytes. Byte mode preserves the original bytes; line mode can change them. Compare the exact elements:

| Source and mode | Exposed elements | Meaning |
| --- | --- | --- |
| `abcdef`, 2-byte chunks, full collection | `["ab", "cd", "ef"]` | Six bytes in three pieces |
| Same stream, take two | `["ab", "cd"]` | Two elements, four exposed bytes |
| `abcdef`, 4-byte chunks, full collection | `["abcd", "ef"]` | Final piece may be shorter |
| [Empty binary fixture](../lab/examples/fixtures/032/empty.bin), byte mode | `[]` | No chunks, not one empty chunk |
| [CRLF fixture](../lab/examples/fixtures/032/drinks-crlf.txt), 5-byte chunks | `["tea\r\n", "coffe", "e\r\n"]` | All 13 raw bytes preserved |
| Same CRLF fixture, `:line` | `["tea\n", "coffee\n"]` | CRLF normalized to LF; 11 emitted bytes |

A chunk is one emitted binary. A positive byte count bounds its size, not its Unicode units or line boundaries. The short final chunk is not padded. Conversely, `:line` emits lines including their LF terminators here, but normalizes CRLF. Thus line mode is not an exact-byte preservation strategy, and a very long line can require a very large element and buffer. Calling `Enum.to_list` makes every chunk visible in these tiny fixtures. On a large file, collecting a list this way would keep all the chunks.

[Chapter 17](17-incremental-decoding.md) consumes byte chunks in file order. Chunk boundaries describe delivery, not message boundaries: a parser may have to carry an unfinished suffix into the next chunk. A short chunk alone does not establish that a message is incomplete at EOF.

### A small result can require reading the entire input

[ElixirLab.FileByteTotal](../lab/lib/lesson_032.ex) computes a byte total without retaining a list of chunks:

```elixir
  def byte_total(path, chunk_size) when is_integer(chunk_size) and chunk_size > 0 do
    path
    |> File.stream!(chunk_size, [])
    |> Enum.reduce(0, fn chunk, total -> total + byte_size(chunk) end)
  end
```

The guard requires a positive integer chunk size. The pipe supplies `path` as the first argument to `File.stream!`, ahead of `chunk_size` and `[]`. As in Chapter 06, the reduce callback receives **element first, accumulator second**. Its invariant is: `total` counts the bytes in all chunks visited so far. Zero represents no visits; adding `byte_size(chunk)` preserves that meaning.

**Think it through.** With two-byte chunks from `abcdef`, what totals does the callback produce in order? If the chunk size changes to four, which part of the calculation changes, and must the consumer still reach the end?

**Answer.** The two-byte chunks yield totals `2`, `4`, then `6`; four-byte chunks yield `4`, then `6`. The empty fixture leaves the initial `0`, and raw CRLF input totals `13`. Changing chunk boundaries changes the steps, not the final total. This consumer traverses the **whole file**: bounded per-element size is not bounded total work.

Separate the retained states carefully. `Enum.take(stream, 2)` retains a two-element output list. `Enum.to_list(stream)` retains every emitted chunk. This reduction carries a scalar integer total rather than all chunks; the integer's representation can still grow with the total. With fixed chunk size, no references to old chunks kept by the caller, and the ordinary resource buffers, it avoids accumulating the whole logical input. None of that bounds an arbitrary callback that saves every chunk elsewhere, nor removes an already-retained whole-file input. These are logical retention distinctions, not measured physical-memory guarantees.

### Failure timing and resource lifetime belong to enumeration

The example uses `missing_stream = File.stream!(missing_path, 2, [])` for a deliberately absent `missing.bin`.

**Think it through.** At which step is the absent path first discovered: construction, `Enum.take(missing_stream, 0)`, or `Enum.take(missing_stream, 1)`? Explain what the consumer requests at each take.

**Answer.** Construction succeeds. Taking zero returns `[]` without opening the file; taking one requests input, so enumeration attempts to open it and raises `File.Error`. The example handles that one expected exception, so the shell command still succeeds. The bang does not mean opening must happen during construction, and successful construction does not promise that later I/O will succeed. Errors while reading can also interrupt enumeration and need not have the same exception class as an open failure.

For these path-backed streams, enumeration manages the file it opens; the consumer does not receive a handle it must close. Once the file is open, the stream runs its close callback on exhaustion, early halt, or an exception during ordinary consumption. Abrupt process death lies outside that callback guarantee.

> See official docs on: [Stream.resource/3](https://hexdocs.pm/elixir/1.19.5/Stream.html#resource/3), [File.Stream implementation](https://github.com/elixir-lang/elixir/blob/v1.19.5/lib/elixir/lib/file/stream.ex).

Normal local raw file streams use **read-ahead**. The file layer may already have buffered more bytes when `Enum.take(stream, 2)` returns `["ab", "cd"]`. Those chunks tell you which four bytes reached the consumer. They cannot tell you the exact physical read position.

## Check the observations, then choose the simpler interface

Run each focused test file from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/030-streams_test.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/031-files_test.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/032-file-streams_test.exs)
```

Expected summaries are **5**, **3**, and **7 tests**, respectively, all with **0 failures** and exit status `0`. Seeds, timing, and execution order are not fixed output.

[The stream tests](../lab/test/030-streams_test.exs) use `ExUnit.CaptureIO.capture_io` to run a zero-argument function and return its captured output binary. Assertions of returned values go inside that function; assertions of exact markers go outside. Nested captures distinguish silent construction from later consumption. [The file tests](../lab/test/031-files_test.exs) require exact bytes and the missing/empty distinction. [The file-stream tests](../lab/test/032-file-streams_test.exs) check repeated enumeration, short chunks, CRLF normalization, totals across several chunk sizes, and delayed missing-file failure. Expected exceptions use `assert_raise File.Error`, not incidental OS prose or stack traces.

Prefer ordinary `Enum` when all of a small input is needed, and `File.read` for tiny whole-file bytes. Reach for streams when delayed transformation, prefixes, or running summaries express the actual task. Always ask separately: **what produces elements, what stops consumption, and what remains retained?** Laziness answers when work is requested; it does not by itself answer caching, physical buffering, total work, or parallelism.

From here, choose either path, in either order. [Independent processes and owned state](11-processes-and-state.md) introduces an execution context that can act on its own. [Frames, remainders, and recursive progress](16-frames-and-remainders.md) uses binary patterns to find where one message ends and the next begins.

---

[Previous: 09](09-text-and-binaries.md) · [Course](README.md) · [Processes: 11](11-processes-and-state.md) · [Binary data: 16](16-frames-and-remainders.md)
