cases = [
  {"Baseline: A then B", <<1, "A", 1, "B">>},
  {"Changed: empty then B, trailing 9", <<0, 1, "B", 9>>},
  {"Changed: missing second body", <<1, "A", 1>>},
  {"Changed: arbitrary bytes, not UTF-8", <<2, 255, 128, 1, 0, 254, 0>>},
  {"Changed: absent second header", <<0>>},
  {"Changed: unfinished first frame", <<2, 255>>},
  {"Changed: absent first header", <<>>}
]

Enum.each(cases, fn {label, input} ->
  IO.puts(label)
  IO.inspect(input, binaries: :as_binaries, label: "input")
  result = ElixirLab.TwoFrameTrace.take_two(input)
  IO.inspect(result, binaries: :as_binaries, label: "result")

  case result do
    {:ok, [first, second], first_rest, final_rest} ->
      IO.inspect(first_rest, binaries: :as_binaries, label: "first rest = second input")
      IO.inspect(final_rest, binaries: :as_binaries, label: "final exact rest")

      IO.inspect(
        {byte_size(input) - byte_size(first_rest), byte_size(first_rest) - byte_size(final_rest)},
        label: "bytes consumed by first and second (headers included)"
      )

      IO.inspect({byte_size(first), byte_size(second)}, label: "payload byte counts")

    {:incomplete, completed, remaining, total} ->
      IO.inspect(completed, binaries: :as_binaries, label: "completed payloads retained")
      IO.inspect(remaining, binaries: :as_binaries, label: "unfinished bytes retained")
      IO.inspect(total, label: "unfinished frame total-size hint")
      IO.inspect(byte_size(input) - byte_size(remaining), label: "completed bytes consumed")
  end
end)
