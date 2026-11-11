# From lab/: MIX_BUILD_PATH=../../runs/mix-build mix run examples/052-streamed-frames.exs
fixture = fn name -> Path.join([__DIR__, "fixtures/052", name]) end

IO.puts("baseline: full <<1, A, 0, 1, B>>; all chunk sizes count 3 messages / 2 payload bytes")

Enum.each([1, 2, 4, 5], fn size ->
  {:eof, summary, <<>>, :ok} = Lesson052.full(fixture.("baseline.bin"), size)
  true = summary.messages == 3 and summary.payload_bytes == 2
  IO.inspect({size, summary, <<>>, :ok}, binaries: :as_binaries)
end)

IO.puts("changed: truncate last byte; EOF retains <<1>> and needs total frame size 2")

Enum.each([1, 2, 4], fn size ->
  result = Lesson052.full(fixture.("truncated.bin"), size)
  {:eof, _, <<1>>, {:incomplete, <<1>>, 2}} = result
  IO.inspect({size, result}, binaries: :as_binaries)
end)

IO.puts("partial: accept exactly TWO payloads; no finish, even when chunk includes entire file")

Enum.each([1, 2, 4, 5], fn size ->
  {:partial, summary, discarded} = Lesson052.first_two(fixture.("baseline.bin"), size)
  true = summary.messages == 2 and summary.payload_bytes == 1
  IO.inspect({size, summary, discarded}, binaries: :as_binaries)
end)

# Size 1: three callbacks deliver <<1>>, <<A>>, <<0>>; stop with 3 input bytes.
# Size 2: two callbacks deliver <<1,A>>, <<0,1>>; discard residual <<1>>.
# Size 4: one callback delivers the same four bytes, with the same residual.
# Size 5: one callback decodes all three frames; accept A and empty, discard B.
# In each partial result, input_bytes = accepted headers + accepted payload
# bytes + discarded headers + discarded payload bytes + discarded residual.
# We never seek backward or resume. Counts describe callbacks, not OS reads.

IO.puts("changed: arbitrary binary, CRLF preserved; third message and residual discarded on halt")
IO.inspect(Lesson052.full(fixture.("binary.bin"), 2), binaries: :as_binaries)
IO.inspect(Lesson052.first_two(fixture.("binary.bin"), 20), binaries: :as_binaries)

IO.puts("changed: empty input reaches EOF with zero callbacks for either consumer")
IO.inspect(Lesson052.full(fixture.("empty.bin"), 2), binaries: :as_binaries)
IO.inspect(Lesson052.first_two(fixture.("empty.bin"), 2), binaries: :as_binaries)

IO.puts("changed: missing file raises while enumerating, not an empty success")

try do
  Lesson052.full(fixture.("missing.bin"), 2)
rescue
  File.Error -> IO.puts("File.Error (missing file during enumeration)")
end
