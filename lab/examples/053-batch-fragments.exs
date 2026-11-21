# Run from lab/: MIX_BUILD_PATH=../../runs/mix-build mix run examples/053-batch-fragments.exs
# See Lesson053 for the strong, unchecked known-valid complete-batch precondition.

IO.puts("Baseline: known-valid complete batch, sorted by byte offset")
fragments = [{4, <<0>>}, {0, <<3, "c">>}, {2, <<"at">>}]
batch = Lesson053.assemble_known_valid_batch(fragments)
IO.inspect(batch, label: "exact bytes", binaries: :as_binaries)
IO.inspect(Lesson050.decode(batch), label: "two ordered payloads")
true = batch == <<3, "cat", 0>>
true = Lesson050.decode(batch) == {:ok, ["cat", ""], <<>>}

IO.puts("Changed arrival order: reverse gives the same bytes")
reversed_batch = Lesson053.assemble_known_valid_batch(Enum.reverse(fragments))
IO.inspect(reversed_batch == batch, label: "same batch")
true = reversed_batch == batch

IO.puts("Changed bytes/boundaries: raw bytes, repeated payloads, split UTF-8")
# The first frame's payload is <<255, 0, 195, 169>>; 195,169 is the UTF-8
# encoding of é, but the fragment boundary splits those two bytes. There is
# also a boundary between the second frame's header and its payload. Neither
# boundary matters to assembly. Both occurrences of byte 255 must survive.
raw_fragments = [{8, <<0>>}, {4, <<169, 1>>}, {0, <<4, 255, 0, 195>>}, {6, <<255, 0>>}]
raw_batch = Lesson053.assemble_known_valid_batch(raw_fragments)
IO.inspect(raw_batch, label: "raw batch", binaries: :as_binaries)
IO.inspect(Lesson050.decode(raw_batch), label: "ordered raw payloads", binaries: :as_binaries)
true = raw_batch == <<4, 255, 0, 195, 169, 1, 255, 0, 0>>
true = Lesson050.decode(raw_batch) == {:ok, [<<255, 0, 195, 169>>, <<255>>, <<>>, <<>>], <<>>}

IO.puts("OUTSIDE CONTRACT: naive sort/join conceals a gap")
# Byte 1 is missing: the first fragment ends at exclusive offset 1, but the
# next starts at 2. Do NOT call the known-valid assembler with this input.
# Instead exhibit the naive operations directly: they discard the layout.
gapped = [{2, <<"A">>}, {0, <<1>>}]
ordered = Enum.sort_by(gapped, fn {offset, _payload} -> offset end)
payloads = Enum.map(ordered, fn {_offset, payload} -> payload end)
concealed_gap = IO.iodata_to_binary(payloads)
IO.inspect(gapped, label: "missing offset 1")
IO.inspect(concealed_gap, label: "misleading joined bytes", binaries: :as_binaries)
IO.inspect(Lesson050.decode(concealed_gap), label: "plausible frame is NOT coverage validation")
true = concealed_gap == <<1, "A">>
true = Lesson050.decode(concealed_gap) == {:ok, ["A"], <<>>}
# A successful frame decode cannot prove that fragment offsets covered a batch.
# Check each sorted offset against the end of the preceding bytes to detect gaps and overlaps.
