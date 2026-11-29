# From lab/: MIX_BUILD_PATH=../../runs/mix-build mix run examples/052-streamed-frames.exs
fixture = fn name -> Path.join([__DIR__, "fixtures/052", name]) end

IO.puts("baseline: full <<1, A, 0, 1, B>>; all chunk sizes count 3 messages / 2 payload bytes")

Enum.each([1, 2, 4, 5], fn size ->
  {:eof, summary, <<>>, :ok} = ElixirLab.FrameFileConsumer.full(fixture.("baseline.bin"), size)
  true = summary.messages == 3 and summary.payload_bytes == 2
  IO.inspect({size, summary, <<>>, :ok}, binaries: :as_binaries)
end)

IO.puts("changed: truncate last byte; EOF retains <<1>> and needs total frame size 2")

Enum.each([1, 2, 4], fn size ->
  result = ElixirLab.FrameFileConsumer.full(fixture.("truncated.bin"), size)
  {:eof, _, <<1>>, {:incomplete, <<1>>, 2}} = result
  IO.inspect({size, result}, binaries: :as_binaries)
end)

IO.puts("partial: accept exactly TWO payloads; no finish, even when chunk includes entire file")

Enum.each([1, 2, 4, 5], fn size ->
  {:partial, summary, discarded} = ElixirLab.FrameFileConsumer.first_two(fixture.("baseline.bin"), size)
  true = summary.messages == 2 and summary.payload_bytes == 1
  IO.inspect({size, summary, discarded}, binaries: :as_binaries)
end)

IO.puts("changed: arbitrary binary, CRLF preserved; third message and residual discarded on halt")
IO.inspect(ElixirLab.FrameFileConsumer.full(fixture.("binary.bin"), 2), binaries: :as_binaries)
IO.inspect(ElixirLab.FrameFileConsumer.first_two(fixture.("binary.bin"), 20), binaries: :as_binaries)

IO.puts("changed: empty input reaches EOF with zero callbacks for either consumer")
IO.inspect(ElixirLab.FrameFileConsumer.full(fixture.("empty.bin"), 2), binaries: :as_binaries)
IO.inspect(ElixirLab.FrameFileConsumer.first_two(fixture.("empty.bin"), 2), binaries: :as_binaries)

IO.puts("changed: missing file raises while enumerating, not an empty success")

try do
  ElixirLab.FrameFileConsumer.full(fixture.("missing.bin"), 2)
rescue
  File.Error -> IO.puts("File.Error (missing file during enumeration)")
end
