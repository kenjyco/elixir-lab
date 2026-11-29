# From the repository root:
# (cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/029-binary-patterns.exs)

IO.puts("Baseline: big-endian header, two payload bytes, remainder")
input = <<1, 2, 65, 66, 67>>
IO.inspect(ElixirLab.BinaryFieldLayout.interpret_big(input), binaries: :as_binaries, label: "big")
IO.inspect(binary_part(input, 2, 2), binaries: :as_binaries, label: "fixed byte slice")

IO.puts("Changed interpretation: little-endian, identical slices")
IO.inspect(ElixirLab.BinaryFieldLayout.interpret_little(input), binaries: :as_binaries, label: "little")

IO.puts("Changed input: each shorter-than-four-byte binary cannot match")
Enum.each([<<>>, <<1>>, <<1, 2>>, <<1, 2, 65>>], fn short ->
  IO.inspect({short, ElixirLab.BinaryFieldLayout.interpret_big(short), ElixirLab.BinaryFieldLayout.interpret_little(short)},
    binaries: :as_binaries,
    label: "input, big, little"
  )
end)

IO.puts("Boundary: exactly four bytes leave an empty remainder")
IO.inspect(ElixirLab.BinaryFieldLayout.interpret_big(<<1, 2, 65, 66>>),
  binaries: :as_binaries,
  label: "no remainder"
)

IO.puts("Changed payload: arbitrary bytes, not UTF-8 text")
input = <<1, 2, 255, 0, 67>>
{:ok, header, payload, remainder} = ElixirLab.BinaryFieldLayout.interpret_big(input)
IO.inspect({header, payload, remainder}, binaries: :as_binaries, label: "fields")
IO.inspect(payload == binary_part(input, 2, 2), label: "same byte slice?")
