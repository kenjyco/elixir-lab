# 09 · Text units and binary layouts

What exactly is being counted or matched when a program handles text and bytes? The answer starts with choosing a **unit**. A storage limit, a Unicode code point, and a text-editing unit describe different facts about the same value. Likewise, two bytes can be an integer field or raw payload, depending on the layout we choose to interpret.

[Failures as values and interrupted evaluation](08-failure-contracts.md) distinguished a binary representation check from text validity. Now we will make that boundary concrete. We will also turn the construction-versus-pattern model from [Shapes, lists, and matching](02-shapes-and-matching.md) toward binary layouts, and reuse ordinary list counting and traversal from [Repetition as smaller problems](05-recursion-and-enum.md).

**Start each shell command from the `elixir-lab` repository root.** Each command enters `lab` in a subshell and puts build output outside the checkout.

## One value, three counting questions

A **bitstring** is a sequence of bits. A **binary** is a bitstring whose length is a multiple of eight, so it consists of whole bytes. Each byte has an integer value from 0 through 255. Elixir strings are valid UTF-8 encoded binaries: text is an interpretation of the bytes, not a separate runtime container that rules out arbitrary binary data.

**Unicode** assigns integer identifiers called **code points**. We write them with a `U+` prefix and hexadecimal digits. Each code point that can appear in valid **UTF-8** takes one to four bytes in that encoding. Because UTF-8 is variable-width, counting bytes need not count code points.

An **extended grapheme cluster** groups code points according to Unicode text-segmentation rules. For example, a combining acute accent after a base letter stays with that letter in the same cluster. `String.graphemes(text)` returns one binary per cluster and `String.length(text)` counts the clusters. Graphemes are useful units for user-facing text, though individual readers may perceive boundaries differently.

The [byte and grapheme counting example](../lab/examples/028-unicode.exs) contains this binding:

```elixir
combining = "e\u0301"
```

`\u0301` is a **Unicode escape**: the four hexadecimal digits specify the code point to insert after `e`. The escape inserts the accent, not a literal backslash and the following five symbols. The resulting sequence is U+0065 (`e`) followed by U+0301 (combining acute accent), not the single precomposed code point U+00E9 (`é`). The escape makes the distinction visible in source even when the two forms look alike in the terminal.

[The byte, code point, and grapheme counters](../lab/lib/lesson_028.ex) express the three questions directly:

```elixir
  def counts(text) do
    {byte_size(text), length(String.codepoints(text)), String.length(text)}
  end
```

Read `{bytes, codepoints, graphemes}` from left to right. `byte_size(text)` counts the bytes. `String.codepoints(text)` returns a **list of UTF-8 binaries**, one per code point, so the outer `length` counts list elements. `String.length(text)` counts graphemes in the original text.

This function's supported input is valid UTF-8, including empty text. It is not a validator. Its lack of a guard or an explicit validity check does not expand that supported domain, and String functions do not all reject invalid UTF-8 in the same way. Use `String.valid?/1` to check a binary separately when its source does not guarantee text.

> See official docs on: [`String`](https://hexdocs.pm/elixir/1.19.5/String.html), [`byte_size/1`](https://hexdocs.pm/elixir/1.19.5/Kernel.html#byte_size/1).

**Think it through.** The UTF-8 bytes for precomposed `"é"` are `195, 169`. For `combining`, the base letter uses byte `101` and the accent uses bytes `204, 129`. Predict the two `counts/1` tuples. Which count stays the same, and why? Also predict both boundary cases: ASCII `"cat"` (three separate letters, one byte each) and `""`.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/028-unicode.exs)
```

**Answer.** The two accent forms agree only on the grapheme count: the combining form encodes an extra code point that joins the base letter in one cluster. In `"cat"` all three counts happen to agree, and empty text has no units to count.

| Input | Exact UTF-8 bytes, in decimal | Bytes | Code points | Graphemes |
| --- | --- | ---: | ---: | ---: |
| `"cat"` | `99, 97, 116` | 3 | 3 | 3 |
| Precomposed `"é"` | `195, 169` | 2 | 1 | 1 |
| `"e\u0301"` | `101, 204, 129` | 3 | 2 | 1 |
| `""` | No bytes | 0 | 0 | 0 |

### A decomposition is not necessarily a list of integers

A **charlist** is a list of integer Unicode code points. `String.to_charlist(text)` converts a UTF-8 binary to that representation. The `~c"..."` **sigil** constructs a charlist directly; its quoted body supports escapes such as `\u0301`. For example, `~c"é"` is `[233]`, the decimal value of U+00E9 in a list, not the UTF-8 byte list `[195, 169]`.

In the assertions below, `<<...>>` with unmodified integer segments constructs a binary from eight-bit values: `<<101>>` is the one-byte binary for `"e"`. The test helper `refute expression` is the counterpart of `assert`: it requires a false or `nil` result, so `refute left == right` checks that the values are unequal.

**Think it through.** With `text` bound to `"e\u0301"`, why is `[101, 204, 129]` the wrong expected value for `String.to_charlist(text)`? Which operation returns binaries split by code point rather than integers, and where does it split these bytes? U+0301 is 769 in decimal.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/028-unicode_test.exs)
```

**Answer.** The charlist needs one integer per code point, so the accent contributes `769`, not two entries for its UTF-8 bytes. A code point integer can exceed 255 because it is not a byte. `String.codepoints/1` splits after `101` and keeps `204, 129` together as the accent's binary. `String.graphemes/1` keeps the entire combining sequence together. The [tests](../lab/test/028-unicode_test.exs) express that distinction in these consecutive assertions:

```elixir
    assert String.codepoints(text) == [<<101>>, <<204, 129>>]
    assert String.codepoints(text) == ["e", "\u0301"]
    assert String.graphemes(text) == [text]
    assert String.to_charlist(text) == [101, 769]
    assert ~c"e\u0301" == [101, 769]
    refute String.to_charlist(text) == [101, 204, 129]
```

The first two assertions describe the same pair of binaries using byte notation and string notation.

Charlists are useful when an API, notably some Erlang APIs, requires them. Ordinary Elixir text APIs generally use binaries. Converting to a charlist is a representation change, not a shortcut for obtaining UTF-8 bytes.

### Display does not choose the representation

On this runtime, the Unicode example displays the combining decompositions as `["e", "\x{301}"]` and `["e\x{301}"]`. Those are escaped inspection representations of the code point, not evidence that a literal backslash became part of the value. Rendering and escaping can make visual comparison misleading; compare exact values and counts instead.

The example passes `charlists: :as_lists` to `IO.inspect` to show integer elements rather than inferred `~c` notation. It also uses `binaries: :as_binaries` to expose bytes. These keyword options affect printing only. They do not convert or mutate the inspected values.

The tests report **`5 tests, 0 failures`**. In particular, they require the combining fixture's exact bytes and explicitly refute its equality with precomposed `é`. Equal grapheme counts do not imply equal binaries. This lesson neither normalizes the strings nor chooses a normalization policy.

The final example case makes the text boundary unavoidable: `<<255>>` is a one-byte binary, but `String.valid?(<<255>>)` is `false`. It is valid binary data and invalid UTF-8 text. The counting example takes valid UTF-8 text, so this input belongs only in the byte and validity checks.

`byte_size(text)` takes constant time. Counting graphemes requires traversing the text. Counting the elements of `String.codepoints(text)` also builds and then traverses a list. Use the byte count for a byte limit and the grapheme count for a limit expressed in grapheme clusters.

## Describe a binary layout, not an imagined string

The notation `<<...>>` constructs a **bitstring** from segments. `::` introduces a segment's type and options; `size(n)` specifies a count in that segment type's units. An integer segment's default unit is one bit: `<<1::size(1)>>` has one bit and is not a binary. With no modifiers, an integer segment defaults to eight bits, so the actual example binding constructs a binary:

```elixir
input = <<1, 2, 65, 66, 67>>
```

This constructs five bytes. The integer literals are already byte values; this notation does not UTF-8 encode them as Unicode code points. A literal `255` therefore produces the raw byte from the earlier counterexample.

In pattern position, the same angle brackets demand a layout and bind its fields. Hyphens join the options after `::`; they are not subtraction here. [The binary-layout parser](../lab/lib/lesson_029.ex) reads an unsigned, big-endian, 16-bit integer first. **Unsigned** means interpreting the bits as a nonnegative integer, with no sign bit. **Endianness** specifies which byte carries the most significant part of a multi-byte number: for a two-byte field, big-endian gives the first byte weight 256 and the second weight 1; little-endian reverses those weights.

The parser binds `payload_size = 2` before matching. The `^payload_size` pin uses that already-bound value in the size expression. The non-final payload needs an explicit size here; the final `::binary` can take the entire remainder without one. Multiply size by the segment type's unit to find its bit length:

| Segment | Default unit | Size used here | Total consumed |
| --- | --- | --- | --- |
| `integer-size(16)` | 1 bit | 16 | 16 bits = 2 bytes |
| `binary-size(^payload_size)` | 8 bits | 2 | 16 bits = 2 bytes |
| Final `remainder::binary` | 8 bits | All remaining bytes | Possibly zero bytes |

Here is the exact `case` block. The layout either matches and binds the three fields, or `_` catches the value and returns `:no_match`.

```elixir
    case input do
      <<header::unsigned-big-integer-size(16), payload::binary-size(^payload_size),
        remainder::binary>> ->
        {:ok, header, payload, remainder}

      _ ->
        :no_match
    end
```

> See official docs on: [bitstring syntax `<<...>>`](https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#%3C%3C%3E%3E/1).

For our five-byte input, the layout is:

| Zero-based byte offset | 0 | 1 | 2 | 3 | 4 |
| --- | --- | --- | --- | --- | --- |
| Byte value | 1 | 2 | 65 | 66 | 67 |
| Field | Header | Header | Payload | Payload | Remainder |

**The header is a number, not a payload length.** The payload is always two bytes because the independently bound size is 2. A later framing pattern can bind a length in an earlier segment and use that binding for a subsequent payload size. Here, even a zero header still requires two payload bytes.

## Available bytes match now—or they do not

**Think it through.** For `<<1, 2, 65, 66, 67>>`, predict the big-endian result tuple. Then predict what changes when `interpret_little/1` replaces `big` with `little` but keeps the same size for every field.

**Think it through.** Cut that input back to `<<1, 2, 65>>`, then try `<<1, 2, 65, 66>>`. Which input takes the fallback, and which leaves an empty remainder? For the shorter input, would a direct `=` requiring the layout behave like the `case` fallback?

Check your predictions with the [binary field and endianness example](../lab/examples/029-binary-patterns.exs) and [focused tests](../lab/test/029-binary-patterns_test.exs):

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/029-binary-patterns.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/029-binary-patterns_test.exs)
```

**Answer.** The big-endian result is `{:ok, 258, <<65, 66>>, <<67>>}` because `1 * 256 + 2 = 258`. Little-endian changes only the integer to 513 (`1 + 2 * 256`). Neither the payload bytes nor the remainder move; they can also be written as `"AB"` and `"C"`. A header of 258 still does not demand 258 payload bytes.

**Answer.** Three bytes fill the header but leave one required payload byte missing. All four short lengths, zero through three, take the `:no_match` branch in both interpretations. Exactly four bytes fill both fixed fields and leave `<<>>` as the remainder. The final segment can be empty; the payload cannot.

Matching inspects the bytes available now: it does not wait, pad, or retry. A failed `case` clause lets `_` return a normal rejection value, connecting to Chapter 08. A direct `=` demanding that same layout would raise `MatchError` on a short binary, following Chapter 02's required-match rule. The example's `:no_match` comes from the explicit branch, not a rescued exception or a numeric text parser. The `is_binary(input)` guards restrict these functions to binaries; they do not promise `:no_match` for every nonbinary term.

The changed payload `<<255, 0>>` still matches. The header remains 258, the payload remains exactly those two bytes, and the suffix remains separate. No part of `binary-size` decodes UTF-8. A successful layout match establishes field boundaries and integer interpretation, not text validity or compliance with a network protocol.

### One slice may need only one library call

The example also calls `binary_part(input, 2, 2)`. These arguments mean: start at zero-based **byte offset** 2, then take 2 bytes, returning a binary. For the baseline that is `<<65, 66>>`; for the arbitrary-byte case it is `<<255, 0>>`. It does not count graphemes or avoid splitting a UTF-8 encoding. Raw byte slicing is exactly the intended operation for this payload, but not a substitute for a text-aware slice.

Use a byte slice when the offset and length are all you need. Prefer a binary pattern when describing several fields and a remainder together. Neither requires a custom slicing library or String operations on arbitrary data. Requesting a slice outside the binary raises `ArgumentError`, unlike ElixirLab.BinaryFieldLayout's explicit `:no_match` policy. The tests use `assert_raise` to require that exception from the supplied function and report **`6 tests, 0 failures`**. They also check unsigned high-valued headers and header zero, confirming that header value never controls the fixed payload size.

> See official docs on: [`binary_part/3`](https://hexdocs.pm/elixir/1.19.5/Kernel.html#binary_part/3).

## Carry the units forward

Before counting, name the unit: bytes, code points, or graphemes. Before matching, name the layout: field sizes, units, signedness, endianness, and remainder policy. Before interpreting bytes as text, establish that the text contract applies. Display is evidence to interpret, not a replacement for any of those choices. Chapter 16 will reuse the same check: count the bytes available now, satisfy the required fields, and distinguish the bytes consumed from the remainder.

The next chapter, **Laziness, files, and bounded consumption**, asks when work and file I/O happen. We have used eager `Enum` traversal; next we will contrast it with lazy `Stream` construction and consumption, keeping the distinction between raw bytes and text in view.

---

[Previous: 08](08-failure-contracts.md) · [Course](README.md) · [Next: 10](10-streams-and-files.md)
