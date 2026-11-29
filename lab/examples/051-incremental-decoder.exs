# From lab/: MIX_BUILD_PATH=../../runs/mix-build mix run examples/051-incremental-decoder.exs
alias ElixirLab.IncrementalFrameDecoder

IO.puts("baseline: chunks <<3, c>> then <<a, t, 0>>")
initial = IncrementalFrameDecoder.new()
{:ok, [], first} = IncrementalFrameDecoder.feed(initial, <<3, "c">>)
IO.inspect({[], first}, binaries: :as_binaries)
{:ok, ["cat", ""], last} = IncrementalFrameDecoder.feed(first, <<"at", 0>>)
IO.inspect({["cat", ""], last, IncrementalFrameDecoder.finish(last)}, binaries: :as_binaries)

IO.puts("changed: every single split, with empty chunks, agrees with batch")
input = <<3, "cat", 0>>
{:ok, expected, <<>>} = ElixirLab.FrameBatchDecoder.decode(input)

Enum.each(0..byte_size(input), fn split ->
  <<left::binary-size(split), right::binary>> = input

  {payloads, state} =
    Enum.reduce([<<>>, left, <<>>, right, <<>>], {[], IncrementalFrameDecoder.new()}, fn chunk, {seen, state} ->
      {:ok, emitted, next} = IncrementalFrameDecoder.feed(state, chunk)
      {seen ++ emitted, next}
    end)

  true = payloads == expected
  :ok = IncrementalFrameDecoder.finish(state)
  IO.inspect({split, payloads, state.pending}, binaries: :as_binaries)
end)

IO.puts("changed: unfinished EOF is not success")
{:ok, [], unfinished} = IncrementalFrameDecoder.feed(IncrementalFrameDecoder.new(), <<3, "ca">>)
IO.inspect(IncrementalFrameDecoder.finish(unfinished), binaries: :as_binaries)

IO.puts("changed: policy rejection returns rejected bytes, not resumable state")

IO.inspect(IncrementalFrameDecoder.feed(IncrementalFrameDecoder.new(1), <<1, "A", 0, 2, "B">>),
  binaries: :as_binaries
)

IO.puts("changed: invalid caller policy raises separately")

try do
  IncrementalFrameDecoder.new(-1)
rescue
  FunctionClauseError -> IO.puts("FunctionClauseError (invalid caller policy)")
end
