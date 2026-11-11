# From the repository root:
# (cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/029-binary-patterns.exs)
# See Lesson029 for the fixed layout and bit-syntax explanation.
# <<byte, ...>> constructs bytes using default 8-bit integer segments.
# binaries: :as_binaries (as in Goal 028) forces byte notation for display;
# this keyword option changes printing only, not the returned binary values.

IO.puts("Baseline: big-endian header, two payload bytes, remainder")
input = <<1, 2, 65, 66, 67>>
IO.inspect(Lesson029.interpret_big(input), binaries: :as_binaries, label: "big")
# {:ok, 258, <<65, 66>>, <<67>>}: payload "AB", remainder "C".
IO.inspect(binary_part(input, 2, 2), binaries: :as_binaries, label: "fixed byte slice")
# binary_part uses zero-based BYTE offsets: skip 2 bytes, take 2 bytes.
# An out-of-bounds range raises ArgumentError; it does not pad or wait.

IO.puts("Changed interpretation: little-endian, identical slices")
IO.inspect(Lesson029.interpret_little(input), binaries: :as_binaries, label: "little")
# 1 * 256 + 2 = 258 big; 1 + 2 * 256 = 513 little.

IO.puts("Changed input: each shorter-than-four-byte binary cannot match")
Enum.each([<<>>, <<1>>, <<1, 2>>, <<1, 2, 65>>], fn short ->
  IO.inspect({short, Lesson029.interpret_big(short), Lesson029.interpret_little(short)},
    binaries: :as_binaries,
    label: "input, big, little"
  )
end)

IO.puts("Boundary: exactly four bytes leave an empty remainder")
IO.inspect(Lesson029.interpret_big(<<1, 2, 65, 66>>),
  binaries: :as_binaries,
  label: "no remainder"
)

IO.puts("Changed payload: arbitrary bytes, not UTF-8 text")
input = <<1, 2, 255, 0, 67>>
{:ok, header, payload, remainder} = Lesson029.interpret_big(input)
IO.inspect({header, payload, remainder}, binaries: :as_binaries, label: "fields")
IO.inspect(payload == binary_part(input, 2, 2), label: "same byte slice?")
# <<255, 0>> is valid binary data even though it is invalid UTF-8.
# The header remains 258; it never controls the fixed two-byte payload size.
