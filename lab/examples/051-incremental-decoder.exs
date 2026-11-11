# From lab/: MIX_BUILD_PATH=../../runs/mix-build mix run examples/051-incremental-decoder.exs
IO.puts("baseline: chunks <<3, c>> then <<a, t, 0>>")
initial = Lesson051.new()
{:ok, [], first} = Lesson051.feed(initial, <<3, "c">>)
IO.inspect({[], first}, binaries: :as_binaries)
{:ok, ["cat", ""], last} = Lesson051.feed(first, <<"at", 0>>)
IO.inspect({["cat", ""], last, Lesson051.finish(last)}, binaries: :as_binaries)

# Hand trace: pending <<>> + <<3, 99>> -> OTP needs 4 total bytes;
# emit [], keep <<3, 99>>. Next: <<3, 99>> <> <<97, 116, 0>>
# = <<3, 99, 97, 116, 0>>. Consume header+cat (4), then header+empty
# (1), keep <<>>. Conservation: first 0+2 = 0+2; second 2+3 = 4+1+0.
# The single-byte header is indivisible; boundaries before/after that byte
# cover its arrival. There is no multibyte-header split to demonstrate.
IO.puts("changed: every single split, with empty chunks, agrees with batch")
input = <<3, "cat", 0>>
{:ok, expected, <<>>} = Lesson050.decode(input)

Enum.each(0..byte_size(input), fn split ->
  <<left::binary-size(split), right::binary>> = input

  {payloads, state} =
    Enum.reduce([<<>>, left, <<>>, right, <<>>], {[], Lesson051.new()}, fn chunk, {seen, state} ->
      {:ok, emitted, next} = Lesson051.feed(state, chunk)
      {seen ++ emitted, next}
    end)

  true = payloads == expected
  :ok = Lesson051.finish(state)
  IO.inspect({split, payloads, state.pending}, binaries: :as_binaries)
end)

IO.puts("changed: unfinished EOF is not success")
{:ok, [], unfinished} = Lesson051.feed(Lesson051.new(), <<3, "ca">>)
IO.inspect(Lesson051.finish(unfinished), binaries: :as_binaries)

IO.puts("changed: policy rejection returns rejected bytes, not resumable state")

IO.inspect(Lesson051.feed(Lesson051.new(1), <<1, "A", 0, 2, "B">>),
  binaries: :as_binaries
)

IO.puts("changed: invalid caller policy raises separately")

try do
  Lesson051.new(-1)
rescue
  FunctionClauseError -> IO.puts("FunctionClauseError (invalid caller policy)")
end
