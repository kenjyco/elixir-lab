# Run from lab/: MIX_BUILD_PATH=../../runs/mix-build mix run examples/053-batch-fragments.exs
# See ElixirLab.KnownValidFragmentBatch for the strong, unchecked known-valid complete-batch precondition.

IO.puts("Baseline: known-valid complete batch, sorted by byte offset")
fragments = [{4, <<0>>}, {0, <<3, "c">>}, {2, <<"at">>}]
batch = ElixirLab.KnownValidFragmentBatch.assemble_known_valid_batch(fragments)
IO.inspect(batch, label: "exact bytes", binaries: :as_binaries)
IO.inspect(ElixirLab.FrameBatchDecoder.decode(batch), label: "two ordered payloads")
true = batch == <<3, "cat", 0>>
true = ElixirLab.FrameBatchDecoder.decode(batch) == {:ok, ["cat", ""], <<>>}

IO.puts("Changed arrival order: reverse gives the same bytes")
reversed_batch = ElixirLab.KnownValidFragmentBatch.assemble_known_valid_batch(Enum.reverse(fragments))
IO.inspect(reversed_batch == batch, label: "same batch")
true = reversed_batch == batch

IO.puts("Changed bytes/boundaries: raw bytes, repeated payloads, split UTF-8")
raw_fragments = [{8, <<0>>}, {4, <<169, 1>>}, {0, <<4, 255, 0, 195>>}, {6, <<255, 0>>}]
raw_batch = ElixirLab.KnownValidFragmentBatch.assemble_known_valid_batch(raw_fragments)
IO.inspect(raw_batch, label: "raw batch", binaries: :as_binaries)
IO.inspect(ElixirLab.FrameBatchDecoder.decode(raw_batch), label: "ordered raw payloads", binaries: :as_binaries)
true = raw_batch == <<4, 255, 0, 195, 169, 1, 255, 0, 0>>
true = ElixirLab.FrameBatchDecoder.decode(raw_batch) == {:ok, [<<255, 0, 195, 169>>, <<255>>, <<>>, <<>>], <<>>}

IO.puts("OUTSIDE CONTRACT: naive sort/join conceals a gap")
gapped = [{2, <<"A">>}, {0, <<1>>}]
ordered = Enum.sort_by(gapped, fn {offset, _payload} -> offset end)
payloads = Enum.map(ordered, fn {_offset, payload} -> payload end)
concealed_gap = IO.iodata_to_binary(payloads)
IO.inspect(gapped, label: "missing offset 1")
IO.inspect(concealed_gap, label: "misleading joined bytes", binaries: :as_binaries)
IO.inspect(ElixirLab.FrameBatchDecoder.decode(concealed_gap), label: "plausible frame is NOT coverage validation")
true = concealed_gap == <<1, "A">>
true = ElixirLab.FrameBatchDecoder.decode(concealed_gap) == {:ok, ["A"], <<>>}
