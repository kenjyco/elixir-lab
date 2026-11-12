# 16 · Frames, remainders, and recursive progress

How does decoding one message determine the exact input for the next? A binary may contain one message, several messages, or only the beginning of one. The useful answer is not just a decoded payload: it is a payload **and the exact bytes left over**. That remainder is the next problem to solve.

This chapter returns to the pure-function branch. It needs [binary layouts](09-text-and-binaries.md), [recursion and accumulators](05-recursion-and-enum.md), [explicit failure contracts](08-failure-contracts.md), and [repeatable tests](06-summaries-and-tests.md), not the process chapters. No process, socket, waiting operation, or hidden buffer is involved. Each call examines the binary supplied now and returns a value.

The original specifications are [047: one frame](../goals/047-one-frame.md), [048: OTP packet decoding](../goals/048-otp-packet.md), [049: two frames](../goals/049-two-frames.md), and [050: recursive batches](../goals/050-frame-recursion.md). We will connect them in that order: establish a layout, use the standard decoder, hand off one remainder explicitly, then repeat that handoff recursively.

**Every shell command below runs from the `elixir-lab` repository root.** The commands enter the existing Mix project in a subshell and keep build output outside the checkout. All four examples and four focused test commands exit successfully; expected argument exceptions are contained in tests.

## One byte declares the body, not the whole frame

A **frame** is one encoded message with a boundary described by its format. Our format has a one-byte unsigned integer header followed by that many payload bytes. The **payload**, or body, excludes the header. An unsigned byte can declare a length from 0 through 255.

Chapter 09 interpreted a *two-byte header as a value*, independently of a fixed two-byte payload. Here the header actually controls the payload size. For `<<3, "cat", 1, "x">>`, the first byte declares three body bytes. Those bytes are `99, 97, 116`; the remaining `1, 120` belong to something afterward. Text notation is convenient for this fixture, not a promise that all payloads are UTF-8.

Recall that `<<...>>` in pattern position describes segments. `::` introduces modifiers, joined by hyphens rather than subtraction. An integer's default size unit is one **bit**; a binary's is one **byte**. The complete-frame clause in [Lesson047](../lab/lib/lesson_047.ex) is below, with its internal explanatory comments omitted:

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

The [example](../lab/examples/047-one-frame.exs) and [tests](../lab/test/047-one-frame_test.exs) distinguish these cases:

| Input | Result | What the boundary means |
| --- | --- | --- |
| `<<3, "cat", 1, "x">>` | `{:ok, "cat", <<1, "x">>}` | Only the first frame is consumed |
| `<<0>>` | `{:ok, <<>>, <<>>}` | Header present; zero body bytes required |
| `<<>>` | `:incomplete` | Header absent |
| `<<3, "ca">>` | `:incomplete` | Header present; one body byte absent |
| `<<1, 255>>` | `{:ok, <<255>>, <<>>}` | Arbitrary binary data is a valid body |

The distinction between `<<0>>` and `<<>>` is essential: an empty message is not an absent message. The former consumes one byte even though its body has size zero.

Run from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/047-one-frame.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/047-one-frame_test.exs)
```

The example prints binaries as integer bytes using `binaries: :as_binaries`. Thus `"cat"` appears as `<<99, 97, 116>>`; this changes display, not representation. The tests report **`5 tests, 0 failures`**. They additionally verify the maximum: 255 body bytes fit behind header 255, while only 254 body bytes remain incomplete. Headers count separately from bodies.

## Use the runtime's framing contract

The pattern teaches the layout, but standard length-prefixed framing already has a standard solution: `:erlang.decode_packet/3`. Here `:erlang` is an atom naming an Erlang module. The dot calls an exported function just as it does with an Elixir module; `/3` means three arguments. No knowledge of processes or Erlang source syntax is needed.

The arguments are packet type, input binary, and options. Type `1` selects our one-byte length header, which is stripped from a successful result. `[]` supplies no options. [Lesson048](../lab/lib/lesson_048.ex) returns both results for comparison:

```elixir
  def compare(input) when is_binary(input) do
    %{
      otp: :erlang.decode_packet(1, input, []),
      teaching: Lesson047.take_frame(input)
    }
  end
```

This map is **not a replacement decoder API**. Its `:otp` and `:teaching` entries preserve the two original results. For actual framing, prefer calling OTP directly. Success agrees with the teaching pattern; incompleteness retains more information:

| Input | OTP result with `[]` | Teaching result |
| --- | --- | --- |
| `<<3, "cat">>` | `{:ok, "cat", <<>>}` | Same success |
| `<<3, "ca">>` | `{:more, 4}` | `:incomplete` |
| `<<>>` | `{:more, :undefined}` | `:incomplete` |
| `<<0>>` | `{:ok, <<>>, <<>>}` | Same success |
| `<<3, "cat", 1, "x">>` | `{:ok, "cat", <<1, "x">>}` | Same success |

The number in `{:more, total}` is the expected **total frame size, including the header**, not a missing-byte count. `<<3, "ca">>` already has three bytes; total 4 means one additional byte would finish it. Even `<<3>>` reports total 4. With no header, the decoder cannot know the length, so the total is `:undefined`. These are immediate return values: OTP does not save the supplied bytes or arrange a later retry.

Options are a keyword list, as introduced with Mix configuration in Chapter 06. `[packet_size: 2]` means `[{:packet_size, 2}]`. In a call, the final keyword argument can omit its surrounding brackets, as the [example](../lab/examples/048-otp-packet.exs) does:

```elixir
IO.inspect(:erlang.decode_packet(1, <<3>>, packet_size: 2),
  binaries: :as_binaries,
  label: "header already rejects"
)
```

The limit counts **body bytes**. This returns `{:error, :invalid}` immediately: header 3 already violates a limit of 2, even without body bytes. Adding those bytes would not cure the policy violation. By contrast, `<<2, "ca">>` succeeds under the same limit despite its *total* size of three bytes. Setting `packet_size: 0` disables the added size limit; it does not restrict bodies to zero bytes or expand the one-byte format beyond 255.

Run from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/048-otp-packet.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/048-otp-packet_test.exs)
```

The map entries have the values above; printed map layout is not a fixed output contract. The [tests](../lab/test/048-otp-packet_test.exs) report **`5 tests, 0 failures`**, covering agreement, total-size hints, absent headers, rejection, and maximum length. OTP supplies framing and limits already; the handwritten match supplies understanding, not evidence that a new parser is needed.

## The first rest is the second input

Before introducing a loop, [Lesson049](../lab/lib/lesson_049.ex) attempts exactly two frames. Its success tuple deliberately exposes both remainders:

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

The critical argument is `first_rest`, not `input`. Reusing the original input would revisit the same first header and body, rather than advance to the second message. Nothing in a successful decode marks the original binary as consumed. The caller advances only by passing the returned suffix.

For baseline `<<1, "A", 1, "B">>`, the handoff is exact:

| Call | Input bytes | Payload | Rest | Consumed bytes |
| --- | --- | --- | --- | ---: |
| First | `<<1, 65, 1, 66>>` | `<<65>>` | `<<1, 66>>` | 2 |
| Second | `<<1, 66>>` | `<<66>>` | `<<>>` | 2 |

Consumption is `byte_size(before) - byte_size(rest)`, equal to one header byte plus `byte_size(payload)`. Both calls consume two bytes, not one. For changed input `<<0, 1, "B", 9>>`, the first consumes one header byte and yields an empty body; the second consumes two bytes and leaves `<<9>>`. Exactly two frames were requested, so that final rest remains opaque—even if it might begin another frame.

An incomplete second frame must not erase a completed first one. Input `<<1, "A", 1>>` returns `{:incomplete, ["A"], <<1>>, 2}`. The result retains the **entire encoded unfinished frame**, header included, and a total-size hint for that frame alone. There is no partial payload pretending to be complete. If the first frame is incomplete, the completed list is `[]` and the retained bytes are the original input.

A subtler boundary is `<<0>>`: one complete empty message, but no second header. The result is `{:incomplete, [<<>>], <<>>, :undefined}` because the contract requests two messages. `<<0, 0>>` instead completes two empty messages. An empty suffix is not enough to decide success without knowing the caller's stopping policy.

Run the [trace example](../lab/examples/049-two-frames.exs) and [tests](../lab/test/049-two-frames_test.exs) from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/049-two-frames.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/049-two-frames_test.exs)
```

The example prints intermediate rest, final rest, and separate consumed/payload counts. The tests report **`4 tests, 0 failures`**. They also reconstruct each input from its header, body, and rest, checking exact byte conservation rather than only comparing payload text.

## Repeat the handoff, not the original problem

[Lesson050](../lab/lib/lesson_050.ex) generalizes the count: decode zero or more complete frames, stopping at empty input, incompleteness, or rejection. Its public entry begins:

```elixir
  def decode(input, packet_size \\ 0)
      when is_binary(input) and is_integer(packet_size) and packet_size >= 0 and
             packet_size <= 255 do
    collect(input, packet_size, [])
  end
```

The double backslash supplies default value `0`, defining both `decode/1` and `decode/2`. A one-argument call uses no added body limit; a two-argument call supplies one explicitly. The supported limit is deliberately restricted to integers from 0 through 255. A list input or a limit such as `-1`, `256`, or `1.0` has no matching public clause and raises `FunctionClauseError`. That programmer-contract failure is different from a valid call returning the decoder's `:invalid` rejection.

The private helper carries remaining bytes, the unchanged policy limit, and a reversed accumulator. As in Chapter 05, the invariant is: **the accumulator contains the completed prefix's payloads in reverse order**. Initially the prefix is empty.

The base case is a batch-policy decision:

```elixir
  defp collect(<<>>, _packet_size, reversed) do
    {:ok, Enum.reverse(reversed), <<>>}
  end
```

Unlike the exactly-two contract, this contract accepts zero frames. It intercepts empty input before calling OTP. There is no contradiction with OTP's `{:more, :undefined}`: a one-packet decoder asks whether a packet is present; the batch function decides that no remaining bytes means the batch is finished.

The recursive success branch passes `rest` onward and prepends the new payload. The following exact excerpt has its internal comments omitted:

```elixir
      {:ok, payload, rest} ->
        collect(rest, packet_size, [payload | reversed])
```

That call is in tail position, with no work waiting afterward. The decreasing measure is **remaining byte count**, not payload size. Every success satisfies:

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

Every other terminal path restores order too:

```elixir
      {:more, total} ->
        {:incomplete, Enum.reverse(reversed), remaining, total}

      {:error, reason} ->
        {:error, reason, Enum.reverse(reversed), remaining}
```

A successful step does not reverse; whichever terminal branch is reached reverses once. Both unsuccessful outcomes preserve the completed prefix **and the exact undecoded suffix**. Neither retries forever, discards a bad header to seek another boundary, nor pretends earlier successes were rolled back.

For `<<1, "A", 2, "B">>`, the result is `{:incomplete, ["A"], <<2, 66>>, 3}`: two completed encoded bytes plus two retained bytes account for all four input bytes. For `<<1, "A", 0, 2, "B">>` with limit 1, it is `{:error, :invalid, ["A", <<>>], <<2, 66>>}`. Three completed encoded bytes plus two retained bytes account for all five. The rejected header declares two body bytes against limit 1; its short body does not turn rejection into incompleteness. Any later bytes in a rejected suffix are retained as well, not decoded past the rejection.

Run the [batch example](../lab/examples/050-frame-recursion.exs) and [tests](../lab/test/050-frame-recursion_test.exs) from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/050-frame-recursion.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/050-frame-recursion_test.exs)
```

The example displays `{input, limit, result}` for the baseline and changed cases. The tests report **`5 tests, 0 failures`**. They verify zero, one, and several frames; ordered duplicates and empty bodies; exact incomplete/error tails; limits; and invalid caller arguments. Their independent OTP walk checks each step consumes at least a header and that completed encoded bytes plus retained bytes equal the original size.

## Carry the remainder contract forward

The installed Elixir 1.19.5 contracts for [bit syntax](https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#%3C%3C%3E%3E/1), [byte_size](https://hexdocs.pm/elixir/1.19.5/Kernel.html#byte_size/1), and [Enum.reverse](https://hexdocs.pm/elixir/1.19.5/Enum.html#reverse/1), together with the OTP 28.3.2 contract for [decode_packet](https://www.erlang.org/docs/28/apps/erts/erlang.html#decode_packet/3), support this model.

One decode recognizes one frame. Its rest is the exact next input. Total-size hints include the header; body limits do not. Empty bodies still make progress, and terminal results must restore accumulator order while preserving completed work and untouched tails. Ordinary recursion composes the standard decoder; no stateful decoder or custom collection is justified here.

These functions assume bytes already supplied in their intended order. Framing does not establish that fragments cover every required position, detect missing transport data on its own, or decide what end-of-input should mean. The next chapter turns to ordered chunks across calls: carrying an explicit unfinished suffix forward, then choosing an explicit end-of-input policy rather than silently treating a truncated frame as complete.

---

[Previous: 15](15-supervision-and-backpressure.md) · [Course](README.md) · [Next: 17](17-incremental-decoding.md)
