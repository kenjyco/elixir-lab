# From the repository root:
# (cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/032-file-streams.exs)
# Declared fixtures: six.bin = exactly abcdef (6 bytes, no newline),
# empty.bin = zero bytes, drinks-crlf.txt = exactly tea\r\ncoffee\r\n (13 bytes).
# __DIR__ anchors paths to this source, not the caller's working directory.
# See Lesson032 for streaming contracts, cleanup and memory limitations.
directory = Path.join(__DIR__, "fixtures/032")
path = Path.join(directory, "six.bin")
empty_path = Path.join(directory, "empty.bin")
text_path = Path.join(directory, "drinks-crlf.txt")

IO.puts("Baseline: six bytes in two-byte chunks")
stream = File.stream!(path, 2, [])
# Full collection below is ONLY for these declared tiny fixtures, to show
# exact chunks. It retains every chunk and is not a production memory bound.
IO.inspect(Enum.to_list(stream), label: "all fixture chunks")
# Enum.take(stream, n) returns at most n leading elements as a list, then halts.
IO.inspect(Enum.take(stream, 2), label: "take two")
# A new enumeration starts at the beginning and reopens the file.
IO.inspect(Lesson032.byte_total(path, 2), label: "reduced byte total")
# File.read! is an eager reference check ONLY on this six-byte fixture.
IO.inspect(Lesson032.byte_total(path, 2) == byte_size(File.read!(path)),
  label: "matches fixture byte_size?"
)

IO.puts("Changed: four-byte chunks and empty input")
IO.inspect(path |> File.stream!(4, []) |> Enum.to_list(), label: "final short chunk")
IO.inspect(empty_path |> File.stream!(2, []) |> Enum.to_list(), label: "empty chunks")
IO.inspect(Lesson032.byte_total(empty_path, 2), label: "empty total")

IO.puts("Changed: CRLF text, lines versus raw bytes")
# :line emits lines including their LF terminators, normalizing CRLF to LF.
IO.inspect(text_path |> File.stream!(:line, []) |> Enum.to_list(), label: "lines")
# Five-byte chunks deliberately put tea's full CRLF in the first chunk.
IO.inspect(text_path |> File.stream!(5, []) |> Enum.to_list(), label: "raw chunks")
IO.inspect(Lesson032.byte_total(text_path, 5), label: "raw byte total")

IO.puts("Changed: missing file, construction versus consumption")
missing_path = Path.join(directory, "missing.bin")
missing_stream = File.stream!(missing_path, 2, [])
IO.puts("Missing-file stream constructed without opening")
IO.inspect(Enum.take(missing_stream, 0), label: "take zero")
# Rescue only this deliberate failure; print the class, not OS-specific prose.
failure =
  try do
    Enum.take(missing_stream, 1)
  rescue
    File.Error -> {:raised, File.Error}
  end

IO.inspect(failure, label: "take one")
