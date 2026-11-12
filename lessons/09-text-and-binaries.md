# 09 · Text units and binary layouts

What exactly is being counted or matched when a program handles text and bytes? The answer starts with choosing a **unit**. A storage limit, a Unicode code point, and a text-editing unit describe different facts about the same value. Likewise, two bytes can be an integer field or raw payload, depending on the layout we choose to interpret.

[Failures as values and interrupted evaluation](08-failure-contracts.md) distinguished a binary representation check from text validity. Now we will make that boundary concrete. We will also turn the construction-versus-pattern model from [Shapes, lists, and matching](02-shapes-and-matching.md) toward binary layouts, and reuse ordinary list counting and traversal from [Repetition as smaller problems](05-recursion-and-enum.md).

The original specifications are [028: Unicode](../goals/028-unicode.md) and [029: binary patterns](../goals/029-binary-patterns.md). **Every shell command below runs from the `elixir-lab` repository root.** The two existing examples and two focused test commands all exit successfully; expected exceptions are contained by tests. Build output stays outside the checkout.

## One value, three counting questions

A **binary** is a sequence of bytes, each consisting of eight bits. A byte has an integer value from 0 through 255. Elixir strings are UTF-8 encoded binaries: the text convention adds an interpretation to the underlying bytes, not a separate runtime container that prevents arbitrary data from appearing.

**Unicode** assigns integer identifiers called **code points**. We write these identifiers with a `U+` prefix and hexadecimal digits. A code point encoded as valid **UTF-8** occupies one to four bytes. It is variable-width, so counting bytes need not count code points.

An **extended grapheme cluster** groups code points according to Unicode text-segmentation rules. Elixir's `String.graphemes/1` returns these groups as binaries; `String.length/1` counts them. They are useful user-facing text units, but this is an algorithmic contract, not a universal claim about what every human perceives as one character.

The [Unicode example](../lab/examples/028-unicode.exs) deliberately uses four inputs:

| Input | Exact UTF-8 bytes, in decimal | Bytes | Code points | Graphemes |
| --- | --- | ---: | ---: | ---: |
| `"cat"` | `99, 97, 116` | 3 | 3 | 3 |
| Precomposed `"é"` | `195, 169` | 2 | 1 | 1 |
| `"e\u0301"` | `101, 204, 129` | 3 | 2 | 1 |
| `""` | No bytes | 0 | 0 | 0 |

ASCII `cat` is a tempting but insufficient model: all three counts happen to agree. Precomposed `é` is the single code point U+00E9, whose UTF-8 encoding takes two bytes. The combining form instead contains U+0065, the letter `e`, followed by U+0301, combining acute accent. Together those two code points form one grapheme here, occupying three bytes.

In the source, `\u0301` is a **Unicode escape**: the four hexadecimal digits specify the code point to insert into the string. It does not insert six literal characters consisting of a backslash, a letter, and digits. Keeping the escape in the fixture makes the intended sequence explicit even when the terminal renders the two accented forms similarly.

[Lesson028](../lab/lib/lesson_028.ex) expresses the three questions directly:

```elixir
  def counts(text) do
    {byte_size(text), length(String.codepoints(text)), String.length(text)}
  end
```

The tuple order is `{bytes, codepoints, graphemes}`. `byte_size/1` counts bytes for these binaries. `String.codepoints/1` returns a **list of UTF-8 binaries**, one per code point; the unqualified `length/1` then counts that list's elements. `String.length/1` instead counts graphemes in the text. The two functions named `length` are not interchangeable: one counts list cells, the other Unicode graphemes.

This function's supported input is valid UTF-8, including empty text. It is not a validator. Its lack of a guard or an explicit validity check does not expand that supported domain, and String functions do not all reject invalid UTF-8 in the same way. Check validity separately when the source of a binary does not guarantee text.

### A decomposition is not necessarily a list of integers

For the combining fixture, `String.codepoints/1` returns two binaries: `"e"` and `"\u0301"`. `String.graphemes/1` returns a one-element list containing the whole combining sequence. Neither operation promises integer output.

The test helper `refute expression` is the counterpart of `assert`: it requires a false or `nil` result, so `refute left == right` checks that the values are unequal.

The [tests](../lab/test/028-unicode_test.exs) fix the distinction with these consecutive assertions:

```elixir
    assert String.codepoints(text) == [<<101>>, <<204, 129>>]
    assert String.codepoints(text) == ["e", "\u0301"]
    assert String.graphemes(text) == [text]
    assert String.to_charlist(text) == [101, 769]
    assert ~c"e\u0301" == [101, 769]
    refute String.to_charlist(text) == [101, 204, 129]
```

Here `text` is the escaped combining fixture. We will decode the angle-bracket syntax shortly; each `<<...>>` in these assertions denotes the listed raw bytes. The first two assertions describe the same pair of binaries using byte notation and string notation.

A **charlist** is instead a list of integer Unicode code points. `String.to_charlist/1` converts a UTF-8 binary to that representation. The `~c"..."` **sigil** is literal notation for constructing such a list; the quoted body supports escapes such as `\u0301`. It is not binary-string notation. Thus `~c"é"` has the value `[233]`, not `[195, 169]`, and the combining charlist is `[101, 769]`, not a three-element byte list. A code point integer can exceed 255 because it is not a byte.

Charlists are useful when an API, notably some Erlang APIs, requires them. Ordinary Elixir text APIs generally use binaries. Converting to a charlist is a representation change, not a shortcut for obtaining UTF-8 bytes.

### Display does not choose the representation

Run the existing Unicode example and tests from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/028-unicode.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/028-unicode_test.exs)
```

The four count observations are `{3, 3, 3}`, `{2, 1, 1}`, `{3, 2, 1}`, and `{0, 0, 0}`. On this runtime, inspection displays the combining decompositions as `["e", "\x{301}"]` and `["e\x{301}"]`. Those are escaped inspection representations of the code point, not evidence that extra backslash characters became part of the value. Rendering and escaping can make visual comparison misleading; exact values and counts are the reliable observations.

The example passes `charlists: :as_lists` to `IO.inspect/2` to show integer elements rather than inferred `~c` notation. It also uses `binaries: :as_binaries` to expose bytes. These keyword options affect printing only. They do not convert or mutate the inspected values.

The tests report **`5 tests, 0 failures`**. In particular, they require the combining fixture's exact bytes and explicitly refute its equality with precomposed `é`. Equal grapheme counts do not imply equal binaries. This lesson neither normalizes the strings nor chooses a normalization policy.

The final example case makes the text boundary unavoidable: `<<255>>` is a one-byte binary, but `String.valid?(<<255>>)` is `false`. It is valid binary data and invalid UTF-8 text. The example does not pass it to `counts/1` and pretend that an arbitrary String result would establish a text contract.

For ordinary text, prefer the standard String functions over handwritten Unicode traversal. Use byte counts for byte-oriented limits and grapheme counts when that is the intended text unit. `byte_size/1` takes constant time; text segmentation requires traversing text, and `String.codepoints/1` additionally constructs a list that this counting implementation then traverses. That is a reason to choose the needed operation deliberately, not a benchmark claim about these small fixtures.

## Describe a binary layout, not an imagined string

The notation `<<...>>` constructs a **bitstring** from segments. A binary is the byte-aligned case used throughout our examples. Without modifiers, integer segments default to eight bits, so the actual example binding is:

```elixir
input = <<1, 2, 65, 66, 67>>
```

This constructs five bytes. The integer literals are already byte values; this notation does not UTF-8 encode them as Unicode code points. A literal `255` therefore produces the raw byte from the earlier counterexample.

In pattern position, the same angle brackets demand a layout and bind its fields. `::` introduces a segment's type and options. Hyphens join those options; they are not subtraction here. [Lesson029](../lab/lib/lesson_029.ex) sets `payload_size = 2` before this exact `case` block:

```elixir
    case input do
      <<header::unsigned-big-integer-size(16), payload::binary-size(^payload_size),
        remainder::binary>> ->
        {:ok, header, payload, remainder}

      _ ->
        :no_match
    end
```

Read the first segment as an unsigned, big-endian, 16-bit integer. **Unsigned** means matching interprets all bits as a nonnegative integer rather than reserving the highest bit as a sign. **Endianness** specifies which byte carries the most significant part of a multi-byte number. Big-endian puts that part first; little-endian puts the least significant byte first.

Sizes depend on segment type:

| Segment | Default unit | Size used here | Total consumed |
| --- | --- | --- | --- |
| `integer-size(16)` | 1 bit | 16 | 16 bits = 2 bytes |
| `binary-size(^payload_size)` | 8 bits | 2 | 16 bits = 2 bytes |
| Final `remainder::binary` | 8 bits | All remaining bytes | Possibly zero bytes |

The effective bit length is size multiplied by unit. Do not read both sizes as bits or both as bytes. The `^payload_size` pin uses the value already bound before the pattern, rather than introducing a new size binding. The non-final binary payload needs an explicit size; the final `::binary` can take the entire remainder without one.

For our five-byte input, the layout is:

| Zero-based byte offset | 0 | 1 | 2 | 3 | 4 |
| --- | --- | --- | --- | --- | --- |
| Byte value | 1 | 2 | 65 | 66 | 67 |
| Field | Header | Header | Payload | Payload | Remainder |

Big-endian interpretation computes `1 * 256 + 2 = 258`. `interpret_little/1` uses the same pattern with `little` replacing `big`, computing `1 + 2 * 256 = 513`. Both return payload `<<65, 66>>` and remainder `<<67>>`, which also represent the text `"AB"` and `"C"`. Endianness changes the header's integer interpretation, not the positions or order of payload bytes.

Most importantly, **the header is a number, not a payload length**. The payload is always two bytes because the independently bound size is 2. A later framing pattern can bind a length in an earlier segment and use that binding for a subsequent payload size. This pattern does not do so. Even header zero still requires two payload bytes; header 258 does not demand 258 bytes.

## Available bytes match now—or they do not

Run the [binary example](../lab/examples/029-binary-patterns.exs) and [focused tests](../lab/test/029-binary-patterns_test.exs) from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/029-binary-patterns.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/029-binary-patterns_test.exs)
```

The baseline result is `{:ok, 258, <<65, 66>>, <<67>>}`; the little-endian result changes only 258 to 513. The example then tries binaries of lengths zero, one, two, and three. Each produces `:no_match` in both interpretations. Two bytes would fill the header, but not the payload. Three would still leave one required payload byte missing.

Matching does not wait for future input, pad missing bytes, or retry later. The first `case` clause simply does not match the current value; `_` selects the fallback. Exactly four bytes satisfy both fixed fields and leave `<<>>` as the remainder. The final binary segment accepts emptiness; the fixed payload does not become optional.

This is a normal returned rejection, connecting to Chapter 08. A direct `=` demanding that same binary layout would raise `MatchError` on a short binary, following Chapter 02's required-match rule. `:no_match` here comes from our explicit branch, not from an exception being rescued or a numeric text parser being invoked. The guarded public functions support binaries; they do not promise `:no_match` for every nonbinary term.

The changed payload `<<255, 0>>` still matches. The header remains 258, the payload remains exactly those two bytes, and the suffix remains separate. No part of `binary-size` decodes UTF-8. A successful layout match establishes field boundaries and integer interpretation, not text validity or compliance with a network protocol.

### One slice may need only one library call

The example also calls `binary_part(input, 2, 2)`. These arguments mean: start at zero-based **byte offset** 2, then take 2 bytes, returning a binary. For the baseline that is `<<65, 66>>`; for the arbitrary-byte case it is `<<255, 0>>`. It does not count graphemes or avoid splitting a UTF-8 encoding. Raw byte slicing is exactly the intended operation for this payload, but not a substitute for a text-aware slice.

Use `binary_part/3` when a known byte slice is all you need. Prefer a binary pattern when describing several fields and a remainder together. Neither requires a custom slicing library or String operations on arbitrary data. A requested `binary_part/3` range outside these inputs raises `ArgumentError`, unlike Lesson029's explicit `:no_match` policy. The tests contain those expected exceptions and report **`6 tests, 0 failures`**. They also check unsigned high-valued headers and header zero, confirming that header value never controls the fixed payload size.

## Carry the units forward

The installed Elixir 1.19.5 contracts for [String](https://hexdocs.pm/elixir/1.19.5/String.html), [byte_size](https://hexdocs.pm/elixir/1.19.5/Kernel.html#byte_size/1), [bit syntax](https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#%3C%3C%3E%3E/1), and [binary_part](https://hexdocs.pm/elixir/1.19.5/Kernel.html#binary_part/3) support these distinctions. The concrete examples establish the fixture observations, not a universal normalization or display policy.

Before counting, name the unit: bytes, code points, or graphemes. Before matching, name the layout: field sizes, units, signedness, endianness, and remainder policy. Before interpreting bytes as text, establish that the text contract applies. Display is evidence to interpret, not a replacement for any of those choices.

The next chapter, **Laziness, files, and bounded consumption**, asks when work and file I/O happen. We have used eager `Enum` traversal; next we will contrast it with lazy `Stream` construction and consumption, keeping the distinction between raw bytes and text in view.

---

[Previous: 08](08-failure-contracts.md) · [Course](README.md) · [Next: 10](10-streams-and-files.md)
