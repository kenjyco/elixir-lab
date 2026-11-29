# Run from lab/: MIX_BUILD_PATH=../../runs/mix-build mix run examples/054-validate-fragments.exs
IO.puts("Baseline: complete batch with declared total 5")
fragments = [{4, <<0>>}, {0, <<3, "c">>}, {2, <<"at">>}]
{:ok, batch} = ElixirLab.ValidatedFragmentBatch.assemble(fragments, 5)
true = batch == <<3, "cat", 0>>
true = batch == ElixirLab.KnownValidFragmentBatch.assemble_known_valid_batch(fragments)
true = ElixirLab.FrameBatchDecoder.decode(batch) == {:ok, ["cat", ""], <<>>}
IO.inspect(batch, label: "exact bytes", binaries: :as_binaries)
IO.inspect(ElixirLab.FrameBatchDecoder.decode(batch), label: "exact ordered two-payload result")

IO.puts("Changed order: reverse retains exact bytes")
true = ElixirLab.ValidatedFragmentBatch.assemble(Enum.reverse(fragments), 5) == {:ok, batch}

IO.puts("Changed bytes: arbitrary bytes, repeated payloads and empty frames")
raw = [{5, <<0>>}, {2, <<0>>}, {3, <<1, 255>>}, {0, <<1, 255>>}]
{:ok, raw_batch} = ElixirLab.ValidatedFragmentBatch.assemble(raw, 6)
true = raw_batch == <<1, 255, 0, 1, 255, 0>>
true = ElixirLab.FrameBatchDecoder.decode(raw_batch) == {:ok, [<<255>>, "", <<255>>, ""], <<>>}
IO.inspect(raw_batch, label: "raw bytes", binaries: :as_binaries)

IO.puts("Changed empty batch: total 0 is valid")
{:ok, <<>>} = ElixirLab.ValidatedFragmentBatch.assemble([], 0)

IO.puts("Invalid cases: reject rather than conceal, trim or join")

Enum.each(
  [
    {"gap hidden by joining", [{2, "A"}, {0, <<1>>}], 3, {:gap, 1, 2}},
    {"overlap", [{0, "cat"}, {2, "t"}], 3, {:overlap, 3, 2}},
    {"duplicate", [{0, "A"}, {0, "A"}], 1, {:duplicate_offset, 0}},
    {"negative offset", [{-1, "A"}], 1, {:invalid_offset, -1}},
    {"noninteger offset", [{0.0, "A"}], 1, {:invalid_offset, 0.0}},
    {"empty fragment", [{0, <<>>}], 0, {:empty_fragment, 0}},
    {"iodata is not a binary payload", [{0, [65]}], 1, {:nonbinary_payload, 0}},
    {"missing suffix", [{0, <<3, "cat">>}], 5, {:extent_mismatch, 5, 4}},
    {"total too short", fragments, 4, {:extent_mismatch, 4, 5}},
    {"invalid declared total", fragments, -1, :invalid_total}
  ],
  fn {label, input, total, reason} ->
    result = ElixirLab.ValidatedFragmentBatch.assemble(input, total)
    true = result == {:error, reason}
    IO.inspect(result, label: label)
  end
)

IO.puts("Changed encoding: valid coverage need not be a complete frame")
{:ok, not_a_complete_frame} = ElixirLab.ValidatedFragmentBatch.assemble([{0, <<2, "A">>}], 2)
true = ElixirLab.FrameBatchDecoder.decode(not_a_complete_frame) == {:incomplete, [], <<2, "A">>, 3}
IO.inspect(ElixirLab.FrameBatchDecoder.decode(not_a_complete_frame), label: "separate framing result")
