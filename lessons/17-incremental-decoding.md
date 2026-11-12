# 17 · Decode across chunk boundaries

What must survive when a chunk ends inside a frame—and who knows that input has ended? [Chapter 16](16-frames-and-remainders.md) decoded the complete frames available in one binary and returned an exact unfinished suffix. A file stream from [Chapter 10](10-streams-and-files.md) supplies several binaries instead. Its chunk boundaries describe delivery, not message boundaries. We need to connect those two contracts without treating every short delivery as a truncated file.

The answer is a small, explicit state machine: a value representing the unfinished encoded frame and its body-size policy. **State machine** here means operations that return a new state according to the current state and input. It does not mean a process or a mutable object. The caller passes each returned value into the next call.

The original specifications are [051: incremental decoding](../goals/051-incremental-decoder.md) and [052: streamed frames](../goals/052-streamed-frames.md). We reuse [byte-oriented binary reasoning](09-text-and-binaries.md) and [summary accumulators](06-summaries-and-tests.md). No source changes are needed.

**Every shell command below runs from the `elixir-lab` repository root.** Mix enters `lab/` in a subshell, with build output outside the checkout. All four commands succeed; intentional exceptions are handled in the example or asserted in tests.

## Keep only what the next call needs

[Lesson051](../lab/lib/lesson_051.ex) adapts the existing [batch decoder](../lab/lib/lesson_050.ex), rather than implementing framing again. Its constructor is:

```elixir
  def new(packet_size \\ 0)
      when is_integer(packet_size) and packet_size >= 0 and packet_size <= 255 do
    %{pending: <<>>, packet_size: packet_size}
  end
```

The default `0` means no additional body-size restriction; the one-byte header still limits a body to 255 bytes. A nonzero policy limits body bytes, not header-plus-body bytes. The map starts with no pending input. It has no completed-message history, file position, or closed flag.

`feed(state, chunk)` validates the state, concatenates `pending <> chunk`, and delegates to `Lesson050.decode/2`. The operator `<>` joins binaries in order; it does not interpret text. This is the actual decoding branch:

```elixir
    case Lesson050.decode(pending <> chunk, limit) do
      {:ok, payloads, <<>>} ->
        {:ok, payloads, new(limit)}

      {:incomplete, payloads, suffix, _total} ->
        {:ok, payloads, %{pending: :binary.copy(suffix), packet_size: limit}}

      {:error, reason, payloads, rejected} ->
        {:error, reason, payloads, rejected}
    end
```

The underscore in `_total` marks a bound value intentionally unused here. More bytes may arrive, so incompleteness is a successful *feed*: return all newly completed payloads and retain the encoded suffix for later. That suffix includes its header; saving only a partial body would lose the information needed to decode it. Completed messages leave through `payloads` and never enter the returned state.

This assumes **ordered, contiguous chunks**: the next chunk starts exactly where the previous one ended. Feeding a chunk twice duplicates input; omitting or reordering chunks changes the byte sequence. The decoder cannot repair any of those transport mistakes.

The baseline in [the example](../lab/examples/051-incremental-decoder.exs) gives a complete hand trace:

| Operation | Old pending | New chunk | Newly emitted bodies | New pending |
| --- | --- | --- | --- | --- |
| First feed | `<<>>` | `<<3, "c">>` | `[]` | `<<3, "c">>` |
| Second feed | `<<3, "c">>` | `<<"at", 0>>` | `["cat", ""]` | `<<>>` |
| Empty feed afterward | `<<>>` | `<<>>` | `[]` | `<<>>` |

Header 3 requires four total encoded bytes. The first call has only two. The second combines five bytes, completes `cat`, then consumes header 0 as an empty message. The empty message costs one encoded byte even though its payload contributes zero bytes.

For every successful feed, the accounting rule is:

```text
old pending <> chunk = re-encoded newly emitted frames <> new pending
```

Re-encoding means placing a one-byte length before each payload. In sizes, the second baseline feed is `2 + 3 = (1 + 3) + (1 + 0) + 0`. Counting only body bytes would overlook the empty message's progress.

## Finishing is a question, not a mutation

An empty chunk says only “no additional bytes in this call.” It does not say “no more bytes will ever arrive.” Only the source's consumer knows it has reached end-of-input, or **EOF**. It then calls `finish/1`:

```elixir
  def finish(%{pending: pending, packet_size: limit}) when is_binary(pending) do
    case validate!(pending, limit) do
      :empty -> :ok
      {:more, total} -> {:incomplete, pending, total}
    end
  end
```

This function validates and reports; it does not emit old messages again, mutate the map, or close the state. Calling it twice gives the same answer. The tests even finish an incomplete state and subsequently feed its missing byte. That is legal because finish is an explicit EOF query, not an enforced lifecycle transition.

| Operation and condition | Result | Continuing state? |
| --- | --- | --- |
| Feed, all available frames complete | `{:ok, payloads, next}` | Empty pending |
| Feed, final frame unfinished | `{:ok, payloads, next}` | Only unfinished encoded suffix |
| Feed, header violates body policy | `{:error, reason, payloads, rejected}` | No returned resumable state |
| Finish, pending empty | `:ok` | Original state unchanged |
| Finish, pending nonempty | `{:incomplete, pending, total}` | Original state unchanged |

For `<<3, "ca">>`, finish reports `{:incomplete, <<3, "ca">>, 4}`. The hint is the total frame size including its header, not four missing bytes. One byte is missing.

Rejection is different from waiting. Under policy 1, feeding `<<1, "A", 0, 2, "B">>` returns `{:error, :invalid, ["A", ""], <<2, "B">>}`. Earlier completed work survives, but the rejected tail is not an incomplete state to retry. It may include later frames, and more bytes cannot cure its oversized header.

Invalid *caller policy* is another boundary: `new(-1)` raises `FunctionClauseError`, rather than returning an encoded-input rejection. A map shape alone is not sufficient validity either. The private validator checks policy and requires nonempty pending to be genuinely incomplete under that policy. Forging pending `<<0>>` supplies an already-complete frame and raises `ArgumentError`; forging header 2 under limit 1 raises the same class. Neither may masquerade as unfinished input.

Run from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/051-incremental-decoder.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/051-incremental-decoder_test.exs)
```

The example prints the baseline, then splits `<<3, "cat", 0>>` at every position from 0 through 5. Each split, with empty chunks interspersed, produces `["cat", ""]` and empty final pending. Inspection uses raw binary display, so `cat` appears as `<<99, 97, 116>>`. It also prints the incomplete and rejection results above and catches the deliberate `FunctionClauseError`.

The [eight tests](../lab/test/051-incremental-decoder_test.exs) pass with **0 failures**. They extend split checks to duplicate, empty, and arbitrary-byte bodies; compare byte-by-byte arrival with a whole chunk; and independently re-encode outputs to check conservation. The baseline test verifies the old incomplete map still contains `<<3, "c">>` after the new state has become empty, and that empty feeds do not re-emit anything. The general reason split equivalence holds is that each successful feed removes only complete frames from the front and preserves every unfinished byte in order. The tests check concrete partitions of that invariant, not every possible input in existence.

## A small suffix is not a global memory bound

For this format, nonempty pending contains one header and fewer body bytes than the header declares. The maximum is therefore **255 logical bytes**: header 255 plus 254 of its body bytes. A full 256-byte frame would already have been emitted. With nonzero body limit `L`, pending is at most `min(L, 255)` bytes. Header 0 cannot remain incomplete: it is already a complete empty frame.

`byte_size/1` measures visible logical bytes. A slice can still reference a larger backing binary. The deliberate `:binary.copy(suffix)` creates a new binary for the small retained tail, detaching this state from that potentially large backing storage. The maximum-frame test checks both `byte_size(state.pending)` and `:binary.referenced_byte_size(state.pending)` equal 255; the latter diagnoses referenced backing size, not total application memory.

Copying has a cost and does not free a large binary still held elsewhere. Old states, input chunks, `pending <> chunk`, emitted payloads, the temporary batch list, rejected tails, and caller retention all remain separate costs. Concatenation can repeatedly copy a growing unfinished frame during byte-at-a-time arrival; the one-byte format caps the current frame's size, but that is no universal throughput promise. The useful guarantee is narrowly about what *this returned state retains*, not a claim of zero-copy or globally constant physical memory.

## Let the file consumer own EOF

[Lesson052](../lab/lib/lesson_052.ex) connects file enumeration to feed and finish. Installed Elixir 1.19.5 uses `File.stream!(path, byte_count, modes)`. A positive chunk size and `[]` modes preserve arbitrary binary bytes. Line mode would be wrong here: it can normalize CRLF to LF, changing both payload and framing bytes.

`full/2` carries `{decoder_state, summary}` through an ordinary `Enum.reduce/3`. Its source callback is:

```elixir
      |> Enum.reduce({Lesson051.new(), summary()}, fn chunk, {state, summary} ->
        {:ok, payloads, next} = Lesson051.feed(state, chunk)
        counted = consumed(summary, chunk)
        {next, Enum.reduce(payloads, counted, &accept/2)}
      end)
```

The pattern match requires a successful feed. This consumer uses the default policy accepting all type-1 body lengths; a short final frame is not a feed error. `&accept/2` captures the named two-argument helper as a function. The inner reduction visits each newly emitted payload, updating counts instead of keeping a historical payload list.

The summary has four scalar counters: `messages`, `payload_bytes`, `consumed_chunks`, and `input_bytes`. `consumed/2` runs inside each actual chunk callback and increments the latter two. `accept/2` increments the first two. Their `%{summary | key: value}` syntax returns an updated map requiring those keys already to exist; it does not mutate the old map. After exhaustion, the private EOF helper returns:

```elixir
    {:eof, summary, state.pending, Lesson051.finish(state)}
```

The five-byte [baseline fixture](../lab/examples/fixtures/052/baseline.bin) is `<<1, "A", 0, 1, "B">>`. Full consumption always yields three messages, two payload bytes, empty residual, and finish `:ok`:

| Chunk size | Delivered callbacks | Input bytes |
| ---: | ---: | ---: |
| 1 | 5 | 5 |
| 2 | 3 | 5 |
| 4 | 2 | 5 |
| 5 | 1 | 5 |

These are delivered chunks and bytes, not exact operating-system read counts. As Chapter 10 explained, local raw file streams use read-ahead.

The four-byte [truncated fixture](../lab/examples/fixtures/052/truncated.bin) removes `B`, leaving `<<1, "A", 0, 1>>`. Two complete messages contribute one payload byte; pending is `<<1>>`. Full consumption returns `:eof` with finish `{:incomplete, <<1>>, 2}`. EOF establishes that the remaining header will not receive its body from this enumeration; it does not silently accept truncation.

## Stopping after two is deliberately partial

`first_two/2` accepts exactly two payloads if available. It uses `Enum.reduce_while/3`, whose callback receives element then accumulator, like reduce. Its return must instead be `{:cont, acc}` to request another element or `{:halt, acc}` to stop. The function returns `acc` in either case, so the source tags the halted accumulator to distinguish early stopping from exhaustion.

Each callback first feeds the **whole delivered chunk**. It then walks the resulting payload list: while accepted messages are below two, it updates the accepted summary; afterward, it counts extra messages and their payload bytes as discarded. Finally:

```elixir
        if accepted.messages == 2 do
          {:halt, {:partial, accepted, discarded}}
        else
          {:cont, {next, accepted}}
        end
```

The outer result case returns `{:partial, ...}` directly. Only an exhausted running accumulator goes through the EOF helper. Thus halting **never calls finish**, even when the last delivered chunk happened to contain the entire physical file. “My demand is satisfied” and “I enumerated to EOF” are different evidence.

For the baseline, the accepted summary always has two messages and one payload byte, but delivery changes the discard evidence:

| Chunk size | Callbacks | Input bytes delivered | Extra decoded messages / bytes | Discarded residual |
| ---: | ---: | ---: | --- | --- |
| 1 | 3 | 3 | 0 / 0 | `<<>>` |
| 2 | 2 | 4 | 0 / 0 | `<<1>>` |
| 4 | 1 | 4 | 0 / 0 | `<<1>>` |
| 5 | 1 | 5 | 1 / 1 (`B`) | `<<>>` |

With chunk size 5, decoding already produced all three messages before the consumer chose its two. Halting cannot undo that work. With sizes 2 or 4, the next header was delivered too. Its residual is reported only as discarded evidence, **not as resumable decoder state**. Extra payload contents are not retained, and later chunks are never enumerated or accounted for. There is no saved file cursor from which to continue.

For each partial result, delivered input is accounted for by accepted headers and bodies, discarded headers and bodies, and discarded residual. At size 5: `5 = 2 + 1 + 1 + 1 + 0`. This equation says nothing about later, undelivered bytes or file-layer read-ahead.

Run from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/052-streamed-frames.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/052-streamed-frames_test.exs)
```

[The example](../lab/examples/052-streamed-frames.exs) prints both tables' results and the truncated EOF cases. The [eight tests](../lab/test/052-streamed-frames_test.exs) pass with **0 failures**, including these further boundaries:

- [binary.bin](../lab/examples/fixtures/052/binary.bin) is `<<4, 255, 0, 13, 10, 0, 1, 128, 3, 254>>`. Its first payload preserves raw CRLF bytes `13, 10` and invalid-UTF-8 byte 255. Full consumption at size 2 counts three messages and five payload bytes, leaving `<<3, 254>>` with total-size hint 4. Partial consumption at size 20 accepts two messages/four payload bytes and discards both the third payload and that unfinished tail—all ten bytes were delivered, yet the result remains partial.
- [empty.bin](../lab/examples/fixtures/052/empty.bin) invokes no chunk callbacks. Both consumers reach EOF with all counters zero and finish `:ok`.
- [one.bin](../lab/examples/fixtures/052/one.bin), `<<1, 255>>`, exhausts before two messages and returns EOF with one message/one payload byte. [one-incomplete.bin](../lab/examples/fixtures/052/one-incomplete.bin), `<<0, 2, 255>>`, exhausts with one empty message and finish `{:incomplete, <<2, 255>>, 3}`. At size 2 its three input bytes require two callbacks.
- A missing file raises `File.Error` during enumeration, not a successful empty summary. The example catches this intentional exception; tests assert the class rather than an incidental stack trace.

## Choose the boundary you actually need

Ordinary libraries supply the hard boundaries: OTP supplies framing; an immutable map carries unfinished input; `File.stream!` supplies byte chunks; `Enum` supplies full or stopping traversal. For tiny files needed all at once, `File.read` plus batch decoding is simpler. Streaming earns its place when the result is a running summary or deliberately partial consumption, not because a Stream name alone guarantees bounded memory.

Here no whole-file payload history accumulates. The persistent accumulator is counters plus a detached pending suffix, but each feed still temporarily produces a list of **all** payloads completed in that chunk, including discarded extras. Input, concatenation, file buffers, outputs and integer-counter growth remain costs. The tiny fixtures establish semantics, not speed or universal physical-memory bounds.

The installed [File.Stream implementation](https://github.com/elixir-lang/elixir/blob/v1.19.5/lib/elixir/lib/file/stream.ex) uses `Stream.resource/3` with file close as cleanup. As in Chapter 10, normal exhaustion, early halt, and exceptions after opening run cleanup; this is not an abrupt-process-kill guarantee or an exact physical-read-position promise. Versioned contracts for [File.stream!](https://hexdocs.pm/elixir/1.19.5/File.html#stream!/3), [reduce_while](https://hexdocs.pm/elixir/1.19.5/Enum.html#reduce_while/3), [binary concatenation](https://hexdocs.pm/elixir/1.19.5/Kernel.html#%3C%3E/2), [binary copy](https://www.erlang.org/docs/28/apps/stdlib/binary.html#copy/1), [referenced byte size](https://www.erlang.org/docs/28/apps/stdlib/binary.html#referenced_byte_size/1), and [decode_packet](https://www.erlang.org/docs/28/apps/erts/erlang.html#decode_packet/3) support these distinctions.

The review question now has two answers: only the incomplete encoded suffix and policy must survive ordered chunks; the consumer must explicitly decide when to ask about EOF. Chunk boundaries are not frame boundaries, and early stop is neither EOF nor a resumable cursor. Next, whole fragments may arrive out of order. Before decoding those bytes, we will need to establish their coverage and order—something successful framing alone cannot prove.

---

[Previous: 16](16-frames-and-remainders.md) · [Course](README.md) · [Next: 18](18-coverage-and-design.md)
