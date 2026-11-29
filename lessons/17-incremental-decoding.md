# 17 · Decode across chunk boundaries

What must survive when a chunk ends inside a frame—and who knows that input has ended? [Chapter 16](16-frames-and-remainders.md) decoded the complete frames available in one binary and returned an exact unfinished suffix. A file stream from [Chapter 10](10-streams-and-files.md) supplies several binaries instead. Its chunk boundaries describe delivery, not message boundaries. We need to connect those two contracts without treating every short delivery as a truncated file.

The answer is a small, explicit state machine: a value representing the unfinished encoded frame and its body-size policy. **State machine** here means operations that return a new state according to the current state and input. It does not mean a process or a mutable object. The caller passes each returned value into the next call.

We reuse [byte-oriented binary reasoning](09-text-and-binaries.md) and [summary accumulators](06-summaries-and-tests.md).

**Run the shell commands below from the `elixir-lab` repository root.** Each command enters `lab/` in a subshell before running Mix.

## Keep only what the next call needs

[The incremental decoder](../lab/lib/lesson_051.ex) adapts the existing [batch decoder](../lab/lib/lesson_050.ex), rather than implementing framing again. Start with `new`: the double backslash supplies a default argument, so `new()` calls the constructor with `0`. The `when` guard restricts `packet_size` to integers from 0 through 255. The constructor returns a map (`%{...}`) with an empty binary (`<<>>`) for `pending`:

```elixir
  def new(packet_size \\ 0)
      when is_integer(packet_size) and packet_size >= 0 and packet_size <= 255 do
    %{pending: <<>>, packet_size: packet_size}
  end
```

The default `0` means no additional body-size restriction; the one-byte header still limits a body to 255 bytes. A nonzero policy limits body bytes, not header-plus-body bytes. The map starts with no pending input. It has no completed-message history, file position, or closed flag.

`feed(state, chunk)` validates the state, then gives `ElixirLab.FrameBatchDecoder.decode(pending <> chunk, limit)` the saved suffix followed by the new bytes. The operator `<>` joins binaries in order; it does not interpret text. The batch decoder uses OTP framing: in `:erlang.decode_packet(1, bytes, packet_size: limit)`, `1` selects a one-byte length header, `bytes` is the encoded input, and `packet_size: limit` is shorthand for the options list `[packet_size: limit]`, with `limit` taken from the state.

> See official docs on: [Binary concatenation in Elixir 1.19.5](https://hexdocs.pm/elixir/1.19.5/Kernel.html#%3C%3E/2), [Packet framing and its options in OTP 28](https://www.erlang.org/docs/28/apps/erts/erlang.html#decode_packet/3).

The adapter matches the batch result with `case`. In the incomplete branch, `:binary.copy(suffix)` copies just the suffix, and `_total` binds a value the branch does not use:

```elixir
    case ElixirLab.FrameBatchDecoder.decode(pending <> chunk, limit) do
      {:ok, payloads, <<>>} ->
        {:ok, payloads, new(limit)}

      {:incomplete, payloads, suffix, _total} ->
        {:ok, payloads, %{pending: :binary.copy(suffix), packet_size: limit}}

      {:error, reason, payloads, rejected} ->
        {:error, reason, payloads, rejected}
    end
```

More bytes may arrive, so incompleteness is a successful *feed*: return all newly completed payloads and retain the encoded suffix for later. That suffix includes its header; saving only a partial body would lose the information needed to decode it. Completed messages leave through `payloads` and never enter the returned state.

This assumes **ordered, contiguous chunks**: the next chunk starts exactly where the previous one ended. Feeding a chunk twice duplicates input; omitting or reordering chunks changes the byte sequence. The decoder cannot repair any of those transport mistakes.

For every successful feed, the accounting rule is:

```text
old pending <> chunk = re-encoded newly emitted frames <> new pending
```

Re-encoding means placing a one-byte length before each payload. Even an empty body has a header, so counting only body bytes would miss some of the input consumed.

## Finishing is a question, not a mutation

An empty chunk says only “no additional bytes in this call.” It does not say “no more bytes will ever arrive.” Only the source's consumer knows it has reached end-of-input, or **EOF**. At that point it calls `finish(state)`:

```elixir
  def finish(%{pending: pending, packet_size: limit}) when is_binary(pending) do
    case validate!(pending, limit) do
      :empty -> :ok
      {:more, total} -> {:incomplete, pending, total}
    end
  end
```

This function validates and reports; it does not emit old messages again, mutate the map, or close the state. Calling it twice on the same state gives the same answer: finish is an EOF query, not an enforced lifecycle transition.

| Operation and condition | Result | Continuing state? |
| --- | --- | --- |
| Feed, all available frames complete | `{:ok, payloads, next}` | Empty pending |
| Feed, final frame unfinished | `{:ok, payloads, next}` | Only unfinished encoded suffix |
| Feed, header violates body policy | `{:error, reason, payloads, rejected}` | No returned resumable state |
| Finish, pending empty | `:ok` | Original state unchanged |
| Finish, pending nonempty | `{:incomplete, pending, total}` | Original state unchanged |

The finish hint counts the **total encoded frame size**, including its header, not the number of missing bytes. Rejection is different from waiting: earlier completed work survives, but a rejected tail may include later frames and is not a state to retry. More bytes cannot cure an oversized header. Invalid *caller policy* is separate from rejection of encoded input. A map shape alone is not sufficient either: the validator checks the policy and requires nonempty pending to be genuinely incomplete under that policy.

**Think it through.** In [the decoder example](../lab/examples/051-incremental-decoder.exs), start with `new()` and feed `<<3, "c">>` and then `<<"at", 0>>`. What is emitted and what stays pending after each call? What does finish report at the end? Predict whether splitting the same `<<3, "cat", 0>>` at any byte boundary, with empty chunks between pieces, changes the combined output or final pending. Then distinguish three cases: finish after feeding only `<<3, "ca">>`, feed `<<1, "A", 0, 2, "B">>` under policy 1, and call `new(-1)`.

**Think it through.** For the decoder tests, feed `<<1, "A", 0, 3, "ca">>` into a fresh state. If you call finish twice and then feed `<<"t">>` into that same saved state, which payloads come out on each feed? Can the saved state still have pending bytes after the new state is complete?

Run from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/051-incremental-decoder.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/051-incremental-decoder_test.exs)
```

**Answer.** The decoder example's first feed stops two bytes into a four-byte frame. The second feed completes `cat`, then consumes header 0 as an empty message. The resulting state finishes with `:ok`. The last row shows what an extra empty feed would do, as checked in the tests:

| Operation | Old pending | New chunk | Newly emitted bodies | New pending |
| --- | --- | --- | --- | --- |
| First feed | `<<>>` | `<<3, "c">>` | `[]` | `<<3, "c">>` |
| Second feed | `<<3, "c">>` | `<<"at", 0>>` | `["cat", ""]` | `<<>>` |
| Empty feed afterward | `<<>>` | `<<>>` | `[]` | `<<>>` |

The second feed accounts for `2 + 3 = (1 + 3) + (1 + 0) + 0` bytes. The example splits the input at positions 0 through 5; all six splits yield `["cat", ""]` and empty final pending. Each successful feed removes only complete frames from the front and preserves the unfinished bytes in order. The splits change delivery, not byte order. Inspection uses the option `binaries: :as_binaries`, so `cat` appears as `<<99, 97, 116>>`.

For `<<3, "ca">>`, finish reports `{:incomplete, <<3, "ca">>, 4}`: one byte is missing. Under policy 1, feeding `<<1, "A", 0, 2, "B">>` returns `{:error, :invalid, ["A", ""], <<2, "B">>}`. In contrast, `new(-1)` raises the `FunctionClauseError` that the example catches.

**Answer.** In the decoder tests, the first feed emits `["A", ""]`; both finish calls report `{:incomplete, <<3, "ca">>, 4}`. Feeding `<<"t">>` emits only `["cat"]` and returns a complete state. The saved map still represents the unfinished input; neither finish nor the next feed edits it. The baseline test separately checks the old map after a subsequent feed and verifies that empty feeds do not re-emit payloads.

The [eight tests](../lab/test/051-incremental-decoder_test.exs) pass with **0 failures**. They extend split checks to duplicate, empty, and arbitrary-byte bodies; compare byte-by-byte arrival with a whole chunk; and independently re-encode outputs to check conservation. These are concrete checks, not an exhaustive proof. The tests also reject forged pending `<<0>>` (already complete) and header 2 under limit 1 (already rejected) with `ArgumentError`; neither can masquerade as unfinished input.

## A small suffix is not a global memory bound

For this format, nonempty pending contains one header and fewer body bytes than the header declares. The maximum is therefore **255 logical bytes**: header 255 plus 254 of its body bytes. A full 256-byte frame would already have been emitted. With nonzero body limit `L`, pending is at most `min(L, 255)` bytes. Header 0 cannot remain incomplete: it is already a complete empty frame.

`byte_size(state.pending)` counts the bytes visible in the retained suffix. A slice can still reference a larger backing binary. The deliberate `:binary.copy(suffix)` creates a new binary for the small retained tail, detaching this state from that potentially large backing storage. The maximum-frame test checks both `byte_size(state.pending)` and `:binary.referenced_byte_size(state.pending)` equal 255; the latter diagnoses referenced backing size, not total application memory.

> See official docs on: [Copying a binary in OTP 28](https://www.erlang.org/docs/28/apps/stdlib/binary.html#copy/1), [Measuring referenced binary size in OTP 28](https://www.erlang.org/docs/28/apps/stdlib/binary.html#referenced_byte_size/1).

Detaching the suffix copies only its own bytes, at most 255 for type 1 and at most `L` under a positive body limit `L`. Returned payloads or rejected slices can still reference a larger backing binary. The caller can also keep earlier states and input chunks alive, so the size of the new pending state alone cannot bound total memory.

With byte-at-a-time arrival, successive concatenations can copy a growing prefix. If they actually copy prefixes of lengths 1, 2, …, `n`, the work sums to `n(n + 1)/2` bytes, quadratic in `n` for that sequence. Type 1 caps a complete frame at 256 bytes including its header. Collecting completed payloads and reversing the per-feed list takes separate work proportional to the number of frames emitted.

## Let the file consumer own EOF

[The chunked file consumer](../lab/lib/lesson_052.ex) connects file enumeration to feed and finish. In `File.stream!(path, chunk_size, [])`, `path` names the file, the positive integer `chunk_size` is the maximum bytes per delivered chunk, and `[]` is the empty modes list. For example, `File.stream!(path, 2, [])` delivers chunks of up to two bytes, preserving arbitrary binary input. Line mode can normalize CRLF to LF, which would change the bytes the decoder must frame.

> See official docs on: [File byte streams in Elixir 1.19.5](https://hexdocs.pm/elixir/1.19.5/File.html#stream!/3).

`full(path, chunk_size)` pipes the stream into `Enum.reduce/3`, which visits every delivered chunk and passes `{decoder_state, summary}` from one callback to the next. The `{:ok, payloads, next}` match requires a successful feed. The inner reduction uses `&accept/2`, a reference to the named two-argument helper as a function, to count newly emitted payloads:

```elixir
      |> Enum.reduce({ElixirLab.IncrementalFrameDecoder.new(), summary()}, fn chunk, {state, summary} ->
        {:ok, payloads, next} = ElixirLab.IncrementalFrameDecoder.feed(state, chunk)
        counted = consumed(summary, chunk)
        {next, Enum.reduce(payloads, counted, &accept/2)}
      end)
```

This consumer uses the default policy accepting all type-1 body lengths; a short final frame is not a feed error. The inner reduction updates counts instead of keeping a historical payload list.

The summary has four scalar counters: `messages`, `payload_bytes`, `consumed_chunks`, and `input_bytes`. Each call to `consumed(summary, chunk)` increments the latter two. For each emitted payload, the captured helper increments the first two. Their `%{summary | key: value}` syntax returns an updated map requiring those keys already to exist; it does not mutate the old map. After exhaustion, the private EOF helper returns:

```elixir
    {:eof, summary, state.pending, ElixirLab.IncrementalFrameDecoder.finish(state)}
```

Use these two inputs to trace both consumers: the five-byte [baseline fixture](../lab/examples/fixtures/052/baseline.bin) is `<<1, "A", 0, 1, "B">>`, and the four-byte [truncated fixture](../lab/examples/fixtures/052/truncated.bin) removes `B`, leaving `<<1, "A", 0, 1>>`. The `consumed_chunks` and `input_bytes` counters describe deliveries to the reducer, not OS reads. As Chapter 10 explained, local raw file streams use read-ahead.

## Stopping after two is deliberately partial

`first_two(path, chunk_size)` accepts exactly two payloads if available. Its call to `Enum.reduce_while` passes each chunk and the current accumulator to the callback, in that order. The callback returns `{:cont, acc}` to request another chunk or `{:halt, acc}` to stop. The reduction returns the last `acc` either way, so the consumer tags the halted accumulator to distinguish early stopping from exhaustion.

> See official docs on: [Continuing or halting a reduction in Elixir 1.19.5](https://hexdocs.pm/elixir/1.19.5/Enum.html#reduce_while/3).

Each callback first feeds the **whole delivered chunk**. It then walks the resulting payload list: while accepted messages are below two, it updates the accepted summary; afterward, it counts extra messages and their payload bytes as discarded. Finally:

```elixir
        if accepted.messages == 2 do
          {:halt, {:partial, accepted, discarded}}
        else
          {:cont, {next, accepted}}
        end
```

The outer result case returns `{:partial, ...}` directly. Only an exhausted running accumulator goes through the EOF helper. Thus halting **never calls finish**, even when the last delivered chunk happened to contain the entire physical file. “My demand is satisfied” and “I enumerated to EOF” are different evidence.

For a partial result, account for delivered input with accepted headers and bodies, discarded headers and bodies, and discarded residual. That accounting says nothing about later, undelivered bytes or file-layer read-ahead.

**Think it through.** Before running [the file example](../lab/examples/052-streamed-frames.exs), mark the baseline's delivery boundaries at sizes 1, 2, 4, and 5. For `full` and `first_two`, which counters change with size? At which sizes does the stopping chunk end with a complete header but no body byte, and at which sizes does it include a complete extra payload? Now remove `B`: for `full` at sizes 1, 2, and 4, what changes in the counters, residual, and finish result? Would enumerating a missing file be equivalent to enumerating an empty one?

**Think it through.** For the file tests, take that same truncated fixture and switch from `full` to `first_two` at chunk size 4. All four bytes fit in one chunk. Does the change of consumer affect the result tag or what the final `<<1>>` means? Could you use that result to resume the file traversal?

Run from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/052-streamed-frames.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/052-streamed-frames_test.exs)
```

**Answer.** In the file example, full consumption of the baseline yields three messages, two payload bytes, empty residual, and finish `:ok` at every size:

| Chunk size | Delivered callbacks | Input bytes |
| ---: | ---: | ---: |
| 1 | 5 | 5 |
| 2 | 3 | 5 |
| 4 | 2 | 5 |
| 5 | 1 | 5 |

Removing `B` leaves two complete messages and one payload byte. The example delivers four bytes in four, two, or one callbacks at sizes 1, 2, or 4. Each full traversal returns `:eof` with residual `<<1>>` and finish `{:incomplete, <<1>>, 2}`. EOF establishes that this enumeration will not supply the missing body byte.

For `first_two` on the baseline, the accepted summary always has two messages and one payload byte, but chunk size changes what else reaches the decoder:

| Chunk size | Callbacks | Input bytes delivered | Extra decoded messages / bytes | Discarded residual |
| ---: | ---: | ---: | --- | --- |
| 1 | 3 | 3 | 0 / 0 | `<<>>` |
| 2 | 2 | 4 | 0 / 0 | `<<1>>` |
| 4 | 1 | 4 | 0 / 0 | `<<1>>` |
| 5 | 1 | 5 | 1 / 1 (`B`) | `<<>>` |

At size 1, the next header has not reached the reducer; at sizes 2 and 4 it has. At size 5, decoding has already produced `B` before the consumer chooses its two. Halting cannot undo that work: `5 = 2 + 1 + 1 + 1 + 0` counts accepted headers and bodies, discarded headers and bodies, and discarded residual in that order. Extra payload contents are not retained and later chunks are not enumerated or counted. An empty file reaches EOF normally; a missing file raises `File.Error` during enumeration, which the example catches.

**Answer.** The file tests check that `first_two` on the truncated file at size 4 returns `:partial`: the two complete payloads satisfy demand before the consumer asks about EOF. All four bytes arrived in one callback, but `<<1>>` is reported only as discarded evidence, **not as resumable decoder state** or a saved file cursor. With `full`, the identical suffix belongs to an EOF result and finish diagnoses it as truncated.

The [eight tests](../lab/test/052-streamed-frames_test.exs) pass with **0 failures**. The example and tests also cover these boundaries:

- [binary.bin](../lab/examples/fixtures/052/binary.bin) is `<<4, 255, 0, 13, 10, 0, 1, 128, 3, 254>>`. Its first payload preserves raw CRLF bytes `13, 10` and invalid-UTF-8 byte 255. Full consumption at size 2 counts three messages and five payload bytes, leaving `<<3, 254>>` with total-size hint 4. Partial consumption at size 20 accepts two messages/four payload bytes and discards both the third payload and that unfinished tail—all ten bytes were delivered, yet the result remains partial.
- [empty.bin](../lab/examples/fixtures/052/empty.bin) invokes no chunk callbacks. Both consumers reach EOF with all counters zero and finish `:ok`.
- [one.bin](../lab/examples/fixtures/052/one.bin), `<<1, 255>>`, exhausts before two messages and returns EOF with one message/one payload byte. [one-incomplete.bin](../lab/examples/fixtures/052/one-incomplete.bin), `<<0, 2, 255>>`, exhausts with one empty message and finish `{:incomplete, <<2, 255>>, 3}`. At size 2 its three input bytes require two callbacks.
- The missing-file test distinguishes constructing a stream from enumerating it: `Enum.take(stream, 0)` needs no file input, but both consumers raise `File.Error` when they try to enumerate the missing file.

## Choose the boundary you actually need

Ordinary libraries supply the hard boundaries: OTP supplies framing; an immutable map carries unfinished input; `File.stream!` supplies byte chunks; `Enum` supplies full or stopping traversal. For tiny files needed all at once, `File.read` plus batch decoding is simpler. Streaming earns its place when the result is a running summary or deliberately partial consumption, not because a Stream name alone guarantees bounded memory.

Here no whole-file payload history accumulates. The persistent accumulator is counters plus a detached pending suffix, but each feed still temporarily produces a list of **all** payloads completed in that chunk, including discarded extras. Input, concatenation, file buffers, outputs and integer-counter growth remain costs. The tiny fixtures establish semantics, not speed or universal physical-memory bounds.

Once the file is open, exhausting the stream, halting after two payloads, or raising during ordinary consumption runs the file’s close callback. Abrupt process termination falls outside that cleanup guarantee.

> See official docs on: [File.Stream resource handling and read-ahead in Elixir 1.19.5](https://github.com/elixir-lang/elixir/blob/v1.19.5/lib/elixir/lib/file/stream.ex).

The review question now has two answers: only the incomplete encoded suffix and policy must survive ordered chunks; the consumer must explicitly decide when to ask about EOF. Chunk boundaries are not frame boundaries, and early stop is neither EOF nor a resumable cursor. Next, whole fragments may arrive out of order. Before decoding those bytes, we will need to establish their coverage and order—something successful framing alone cannot prove.

---

[Previous: 16](16-frames-and-remainders.md) · [Course](README.md) · [Next: 18](18-coverage-and-design.md)
