# 16 · Frames, remainders, and recursive progress

How does decoding one message determine the exact input for the next? A binary may contain one message, several messages, or only the beginning of one. The useful answer is not just a decoded payload: it is a payload **and the exact bytes left over**. That remainder is the next problem to solve.

This chapter returns to the pure-function branch. It needs [binary layouts](09-text-and-binaries.md), [recursion and accumulators](05-recursion-and-enum.md), [explicit failure contracts](08-failure-contracts.md), and [repeatable tests](06-summaries-and-tests.md), not the process chapters. No process, socket, waiting operation, or hidden buffer is involved. Each call examines the binary supplied now and returns a value.

First, match the length header and extract one payload. Compare that result with the Erlang/OTP (Open Telecom Platform) packet decoder, pass the exact leftover bytes to a second decode, then repeat the handoff recursively across a batch.

**Run the commands below from the `elixir-lab` repository root.** Each command enters `lab/`, where the Mix project lives.

## One byte declares the body, not the whole frame

A **frame** is one encoded message with a boundary described by its format. Our format has a one-byte unsigned integer header followed by that many payload bytes. The **payload**, or body, excludes the header. An unsigned byte can declare a length from 0 through 255.

Chapter 09 interpreted a *two-byte header as a value*, independently of a fixed two-byte payload. Here the header actually controls the payload size. As a hand trace, consider `<<1, 65, 9>>`. The header asks for one body byte, so `65` belongs to this message and `9` remains available for the next call. A string literal inside a binary contributes its UTF-8 bytes directly. For example, `<<2, "hi", 0>>` builds the same bytes as `<<2, 104, 105, 0>>`. The programmer supplied the length byte `2`. Writing `"hi"` inserts just its two bytes.

Recall that `<<...>>` in pattern position describes segments. `::` introduces modifiers, joined by hyphens rather than subtraction. An integer's default size unit is one **bit**; a binary's is one **byte**. Here is the complete-frame clause in [ElixirLab.LengthPrefixedFrame](../lab/lib/lesson_047.ex):

```elixir
  def take_frame(
        <<length::unsigned-integer-size(8), payload::binary-size(length), remainder::binary>>
      ) do
    {:ok, payload, remainder}
  end
```

The first segment matches eight bits and binds their unsigned integer interpretation to `length`. The next segment takes exactly `length` bytes. This size uses a variable bound **earlier in the same binary pattern**; there is no pin. Chapter 09's `^payload_size` instead referred to a value bound outside its pattern. The final unsized `remainder::binary` takes every remaining byte, including none.

Successful matching returns three pieces of information: a success tag, the body with its header removed, and the untouched suffix. The function does not interpret that suffix or mutate the caller's binary. Its next clause handles supported binary inputs that did not match:

```elixir
  def take_frame(input) when is_binary(input), do: :incomplete
```

Ordered clause selection tries the complete layout first. A short body does not match it; the fallback returns `:incomplete`. Matching neither waits nor pads missing bytes. Nonbinary arguments are outside this function's contract, not another spelling of incomplete input.

> See official docs on: [Binary construction and matching (Elixir 1.19.5)](https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#%3C%3C%3E%3E/1), [Counting bytes with `byte_size/1`](https://hexdocs.pm/elixir/1.19.5/Kernel.html#byte_size/1).

**Think it through.** Trace `take_frame` on `<<3, "cat", 1, "x">>`: where does the payload end, and exactly what is left? Then predict which of `<<0>>`, `<<>>`, and `<<3, "ca">>` match the first clause. For `<<1, 255>>`, what is the payload and how many bytes does it contain?

Check your predictions with the [example](../lab/examples/047-one-frame.exs) and [tests](../lab/test/047-one-frame_test.exs):

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/047-one-frame.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/047-one-frame_test.exs)
```

**Answer.** The header sets the boundary; bytes past it belong to the remainder, whether or not they form another message.

| Input | Result | What the boundary means |
| --- | --- | --- |
| `<<3, "cat", 1, "x">>` | `{:ok, "cat", <<1, "x">>}` | Only the first frame is consumed |
| `<<0>>` | `{:ok, <<>>, <<>>}` | Header present; zero body bytes required |
| `<<>>` | `:incomplete` | Header absent |
| `<<3, "ca">>` | `:incomplete` | Header present; one body byte absent |
| `<<1, 255>>` | `{:ok, <<255>>, <<>>}` | Arbitrary binary data is a valid body |

The distinction between `<<0>>` and `<<>>` is essential: an empty message is not an absent message. The former consumes one byte even though its body has size zero.

The example prints binaries as integer bytes using `binaries: :as_binaries`. Thus `"cat"` appears as `<<99, 97, 116>>`; this changes display, not representation. The tests report **`5 tests, 0 failures`**. They additionally verify the maximum: 255 body bytes fit behind header 255, while only 254 body bytes remain incomplete. Headers count separately from bodies.

## Use the runtime's framing contract

Look at `:erlang.decode_packet(1, input, [])`. The atom `:erlang` names the Erlang module and the dot selects its `decode_packet` function. The `1` selects framing with a one-byte length header, `input` supplies the bytes, and `[]` supplies no additional options.

[ElixirLab.PacketComparison](../lab/lib/lesson_048.ex) returns both decoders’ results for comparison:

```elixir
  def compare(input) when is_binary(input) do
    %{
      otp: :erlang.decode_packet(1, input, []),
      teaching: ElixirLab.LengthPrefixedFrame.take_frame(input)
    }
  end
```

This map is **not a replacement decoder API**. Its `:otp` and `:teaching` entries preserve the two original results. OTP 28's type-1 decoder uses the same one-byte body-length prefix as the teaching match. It returns `{:ok, payload, rest}` for one complete frame, `{:more, total}` when it cannot finish a frame from these bytes, or `{:error, :invalid}` if the configured limit rejects it.

Options are a keyword list, as introduced with Mix configuration in Chapter 06. `[packet_size: 2]` means `[{:packet_size, 2}]`. In a call, the final keyword argument can omit its surrounding brackets in the [complete example](../lab/examples/048-otp-packet.exs).

> See official docs on: [Packet types, return values, and `packet_size` (Erlang/OTP 28)](https://www.erlang.org/docs/28/apps/erts/erlang.html#decode_packet/3), [Counting bytes with `byte_size/1` (Elixir 1.19.5)](https://hexdocs.pm/elixir/1.19.5/Kernel.html#byte_size/1).

**Think it through.** Compare the results for `<<3, "cat">>`, `<<3, "ca">>`, `<<0>>`, and `<<>>`. Which inputs reveal a total frame size, and how many bytes are actually missing from `<<3, "ca">>`? For `<<3, "cat", 1, "x">>` and `<<1, 255, 128, 0>>`, mark exactly where the rest begins. Then predict what limit 2 does to `<<3, "cat">>`, `<<3>>`, and `<<2, "ca">>`. Does changing the limit to 0 let `<<3, "cat">>` through?

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/048-otp-packet.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/048-otp-packet_test.exs)
```

**Answer.** Success agrees with the teaching pattern; OTP reports more about incomplete input:

The runner exposes the header-only result with this call:

```elixir
IO.inspect(:erlang.decode_packet(1, <<3>>, packet_size: 2),
  binaries: :as_binaries,
  label: "header already rejects"
)
```

| Input | OTP result with `[]` | Teaching result |
| --- | --- | --- |
| `<<3, "cat">>` | `{:ok, "cat", <<>>}` | Same success |
| `<<3, "ca">>` | `{:more, 4}` | `:incomplete` |
| `<<>>` | `{:more, :undefined}` | `:incomplete` |
| `<<0>>` | `{:ok, <<>>, <<>>}` | Same success |
| `<<3, "cat", 1, "x">>` | `{:ok, "cat", <<1, "x">>}` | Same success |
| `<<1, 255, 128, 0>>` | `{:ok, <<255>>, <<128, 0>>}` | Same success |

The number in `{:more, total}` is the expected **total frame size, including the header**, not a missing-byte count. `<<3, "ca">>` already has three bytes; total 4 means one additional byte would finish it. Even `<<3>>` reports total 4. With no header, the decoder cannot know the length, so the total is `:undefined`. These are immediate return values: OTP does not save the supplied bytes or arrange a later retry.

The limit counts **body bytes**. With `packet_size: 2`, both `<<3, "cat">>` and `<<3>>` return `{:error, :invalid}`: the header already declares too large a body. Adding bytes cannot cure that violation. By contrast, `<<2, "ca">>` succeeds under the same limit despite its *total* size of three bytes. Setting `packet_size: 0` disables the added size limit, so the complete `"cat"` frame succeeds. Zero does not restrict bodies to zero bytes or expand the one-byte format beyond 255.

The map entries have the values above; printed map layout is not a fixed output contract. The [tests](../lab/test/048-otp-packet_test.exs) report **`5 tests, 0 failures`**, covering agreement, total-size hints, absent headers, rejection, and maximum length. OTP supplies framing and limits already; the handwritten match supplies understanding, not evidence that a new parser is needed.

## The first rest is the second input

Before introducing a loop, [ElixirLab.TwoFrameTrace](../lab/lib/lesson_049.ex) attempts exactly two frames. Its success tuple deliberately exposes both remainders:

```text
{:ok, [first, second], first_rest, final_rest}
```

Inside the first success branch, the source makes this second call:

```elixir
        case :erlang.decode_packet(1, first_rest, []) do
          {:ok, second, final_rest} ->
            {:ok, [first, second], first_rest, final_rest}

          {:more, total} ->
            {:incomplete, [first], first_rest, total}
        end
```

The `case` matches the decoder's return tuple: `:ok` binds a payload and suffix, while `:more` supplies a size hint but no new payload. With type 1, binary input, and `[]`, there is no added limit to reject any of the 256 possible headers.

> See official docs on: [The decoder's payload and rest (Erlang/OTP 28)](https://www.erlang.org/docs/28/apps/erts/erlang.html#decode_packet/3), [Measuring binary lengths (Elixir 1.19.5)](https://hexdocs.pm/elixir/1.19.5/Kernel.html#byte_size/1).

**Think it through.** For `<<1, "A", 1, "B">>` and `<<0, 1, "B", 9>>`, write the second call's exact input and the final rest. Count both the payload bytes and the bytes consumed by each call. Try the same trace on `<<2, 255, 128, 1, 0, 254, 0>>`. For `<<1, "A", 1>>`, `<<0>>`, `<<2, 255>>`, and `<<>>`, predict which payloads are kept, which bytes are still pending, and what the hint says. What would go wrong if the second call used `input` instead of `first_rest`?

Run the [trace example](../lab/examples/049-two-frames.exs) and [tests](../lab/test/049-two-frames_test.exs):

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/049-two-frames.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/049-two-frames_test.exs)
```

**Answer.** The critical argument is `first_rest`, not `input`. Reusing the original input would revisit the same header and body and, in the baseline, report `"A"` twice. Nothing in a successful decode marks the original binary as consumed. The caller advances only by passing the returned suffix.

For baseline `<<1, "A", 1, "B">>`, the handoff is exact:

| Call | Input bytes | Payload | Rest | Consumed bytes |
| --- | --- | --- | --- | ---: |
| First | `<<1, 65, 1, 66>>` | `<<65>>` | `<<1, 66>>` | 2 |
| Second | `<<1, 66>>` | `<<66>>` | `<<>>` | 2 |

Consumption is `byte_size(before) - byte_size(rest)`, equal to one header byte plus `byte_size(payload)`. Both calls consume two bytes, not one. For changed input `<<0, 1, "B", 9>>`, the first consumes one header byte and yields an empty body; the second consumes two bytes and leaves `<<9>>`. Exactly two frames were requested, so that final rest remains opaque—even if it might begin another frame. The arbitrary-byte case follows the same rule: the first call consumes three bytes and hands off `<<1, 0, 254, 0>>`; the second consumes two and leaves `<<254, 0>>`.

An incomplete second frame must not erase a completed first one. Input `<<1, "A", 1>>` returns `{:incomplete, ["A"], <<1>>, 2}`. The result retains the **entire encoded unfinished frame**, header included, and a total-size hint for that frame alone. There is no partial payload pretending to be complete. If the first frame is incomplete, nothing is consumed: the completed list is `[]` and the retained bytes are the original input. `<<2, 255>>` gives a total-size hint of `3`; `<<>>` has no header and gives `:undefined`.

A subtler boundary is `<<0>>`: one complete empty message, but no second header. The result is `{:incomplete, [<<>>], <<>>, :undefined}` because the contract requests two messages. `<<0, 0>>` instead completes two empty messages. An empty suffix is not enough to decide success without knowing the caller's stopping policy.

The example prints intermediate rest, final rest, and separate consumed/payload counts. The tests report **`4 tests, 0 failures`**. They also reconstruct each input from its header, body, and rest, checking exact byte conservation rather than only comparing payload text.

## Repeat the handoff, not the original problem

[ElixirLab.FrameBatchDecoder](../lab/lib/lesson_050.ex) generalizes the count: decode zero or more complete frames, stopping at empty input, incompleteness, or rejection. In the function head, `packet_size \\ 0` gives the second argument a default. Calling `decode(input)` uses `0`, which adds no body limit. Calling `decode(input, 2)` supplies a two-byte body limit.

```elixir
  def decode(input, packet_size \\ 0)
      when is_binary(input) and is_integer(packet_size) and packet_size >= 0 and
             packet_size <= 255 do
    collect(input, packet_size, [])
  end
```

The supported limit is deliberately restricted to integers from 0 through 255. A list input or a limit such as `-1`, `256`, or `1.0` has no matching public clause and raises `FunctionClauseError`. That programmer-contract failure is different from a valid call returning the decoder's `:invalid` rejection.

The private helper carries remaining bytes, the unchanged policy limit, and a reversed accumulator. As in Chapter 05, the invariant is: **the accumulator contains the completed prefix's payloads in reverse order**. Initially the prefix is empty.

The base case is a batch-policy decision:

```elixir
  defp collect(<<>>, _packet_size, reversed) do
    {:ok, Enum.reverse(reversed), <<>>}
  end
```

Unlike the exactly-two contract, this contract accepts zero frames. It intercepts empty input before calling OTP. There is no contradiction with OTP's `{:more, :undefined}`: a one-packet decoder asks whether a packet is present; the batch function decides that no remaining bytes means the batch is finished.

For nonempty input, `collect` calls `:erlang.decode_packet(1, remaining, packet_size: packet_size)`. On `{:ok, payload, rest}`, the success branch makes this call (`[head | tail]` puts one item at the front of a list):

```elixir
        collect(rest, packet_size, [payload | reversed])
```

That call is in tail position, with no work waiting afterward. When OTP cannot return a complete frame, these branches return instead of recursing:

```elixir
      {:more, total} ->
        {:incomplete, Enum.reverse(reversed), remaining, total}

      {:error, reason} ->
        {:error, reason, Enum.reverse(reversed), remaining}
```

> See official docs on: [Packet decoding and rejection (Erlang/OTP 28)](https://www.erlang.org/docs/28/apps/erts/erlang.html#decode_packet/3), [Reversing a list with `Enum.reverse/1` (Elixir 1.19.5)](https://hexdocs.pm/elixir/1.19.5/Enum.html#reverse/1).

**Think it through.** Step through `<<1, "A", 0, 1, "B">>` with limit 0. After each success, write the remaining bytes and the reversed accumulator. Why does the empty payload still advance the loop? Which branch finishes `<<>>` or a single frame `<<2, 255, 128>>`? Compare `<<1, "A", 2, "B">>` at limit 0 with `<<1, "A", 0, 2, "B">>` at limit 1: which payloads and bytes survive each stop? Without running it, predict what changes if you raise that last limit from 1 to 2 without changing the bytes.

Run the [batch example](../lab/examples/050-frame-recursion.exs) and [tests](../lab/test/050-frame-recursion_test.exs):

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/050-frame-recursion.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/050-frame-recursion_test.exs)
```

**Answer.** Empty input reaches the base case with no payloads. The single binary frame reaches the same base case after collecting `<<255, 128>>`. The decreasing measure is **remaining byte count**, not payload size. Every success satisfies:

```text
byte_size(rest) = byte_size(remaining) - 1 - byte_size(payload)
```

Thus remaining bytes strictly decrease even for an empty payload. For the actual baseline, the trace is:

| Remaining bytes | Reversed completed payloads |
| --- | --- |
| `<<1, 65, 0, 1, 66>>` | `[]` |
| `<<0, 1, 66>>` | `["A"]` |
| `<<1, 66>>` | `[<<>>, "A"]` |
| `<<>>` | `["B", <<>>, "A"]` |

Sizes decrease `5 → 3 → 2 → 0`. The base case reverses once to return `["A", <<>>, "B"]`. Order and duplicate occurrences survive; this is not sorting or set conversion. With a finite supplied binary, successes cannot continue forever. This establishes progress, not a speed or physical-memory benchmark: the function still collects all completed payloads and constructs a result list.

A successful step does not reverse; whichever terminal branch is reached reverses once. Both unsuccessful outcomes preserve the completed prefix **and the exact undecoded suffix**. Neither retries forever, discards a bad header to seek another boundary, nor pretends earlier successes were rolled back.

For `<<1, "A", 2, "B">>`, the result is `{:incomplete, ["A"], <<2, 66>>, 3}`: two completed encoded bytes plus two retained bytes account for all four input bytes. For `<<1, "A", 0, 2, "B">>` with limit 1, it is `{:error, :invalid, ["A", <<>>], <<2, 66>>}`. Three completed encoded bytes plus two retained bytes account for all five. The rejected header declares two body bytes against limit 1; its short body does not turn rejection into incompleteness. Any later bytes in a rejected suffix are retained as well, not decoded past the rejection.

For the limit-2 prediction, the header now fits the policy, but the body is still one byte short. The same completed payloads and exact undecoded bytes would be returned as `{:incomplete, ["A", <<>>], <<2, 66>>, 3}`. Changing the limit does not supply the missing byte.

The example displays `{input, limit, result}` for the baseline and changed cases. The tests report **`5 tests, 0 failures`**. They verify zero, one, and several frames; ordered duplicates and empty bodies; exact incomplete/error tails; limits; and invalid caller arguments. Their independent OTP walk checks each step consumes at least a header and that completed encoded bytes plus retained bytes equal the original size.

## Carry the remainder contract forward

One decode recognizes one frame. Its rest is the exact next input. Total-size hints include the header; body limits do not. Empty bodies still make progress, and terminal results must restore accumulator order while preserving completed work and untouched tails. OTP recognizes one frame at a time; the recursive caller decides when the batch is finished and what to return when it cannot continue.

These functions assume bytes already supplied in their intended order. Framing does not establish that fragments cover every required position, detect missing transport data on its own, or decide what end-of-input should mean. The next chapter turns to ordered chunks across calls: carrying an explicit unfinished suffix forward, then choosing an explicit end-of-input policy rather than silently treating a truncated frame as complete.

---

[Chapter 10 branch point](10-streams-and-files.md) · [Previous in numerical order: 15](15-supervision-and-backpressure.md) · [Course](README.md) · [Next: 17](17-incremental-decoding.md)
