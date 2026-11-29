defmodule ElixirLab.KnownValidFragmentBatchTest do
  use ExUnit.Case

  test "all six baseline arrival orders reconstruct exact bytes and ordered payloads" do
    a = {4, <<0>>}
    b = {0, <<3, "c">>}
    c = {2, <<"at">>}
    baseline = [a, b, c]

    Enum.each(
      [baseline, Enum.reverse(baseline), [a, c, b], [b, a, c], [b, c, a], [c, a, b]],
      fn fragments ->
        batch = ElixirLab.KnownValidFragmentBatch.assemble_known_valid_batch(fragments)
        assert batch == <<3, "cat", 0>>
        assert byte_size(batch) == 5
        assert ElixirLab.FrameBatchDecoder.decode(batch) == {:ok, ["cat", ""], <<>>}
      end
    )
  end

  test "singleton and alternative boundaries preserve arbitrary bytes and repeated payloads" do
    expected = <<4, 255, 0, 195, 169, 1, 255, 0, 0>>

    Enum.each(
      [
        [{0, expected}],
        [{8, <<0>>}, {4, <<169, 1>>}, {0, <<4, 255, 0, 195>>}, {6, <<255, 0>>}],
        [{7, <<0, 0>>}, {2, <<0, 195, 169, 1>>}, {6, <<255>>}, {0, <<4>>}, {1, <<255>>}]
      ],
      fn fragments ->
        batch = ElixirLab.KnownValidFragmentBatch.assemble_known_valid_batch(fragments)
        assert batch == expected
        assert byte_size(batch) == 9

        assert ElixirLab.FrameBatchDecoder.decode(batch) ==
                 {:ok, [<<255, 0, 195, 169>>, <<255>>, <<>>, <<>>], <<>>}
      end
    )
  end

  test "assembly preserves repeated whole frames and empty-payload headers" do
    fragments = [{3, <<1, "A">>}, {2, <<0>>}, {0, <<1, "A">>}, {5, <<0>>}]
    batch = ElixirLab.KnownValidFragmentBatch.assemble_known_valid_batch(fragments)
    assert batch == <<1, "A", 0, 1, "A", 0>>
    assert ElixirLab.FrameBatchDecoder.decode(batch) == {:ok, ["A", "", "A", ""], <<>>}
  end

  test "outside contract: naive joining hides missing offset even when decoding succeeds" do
    # Offset 1 is absent. This is NOT an accepted assembler input or a test
    # requiring it to reject anything. Reproduce the naive operations directly
    # to show why known-valid coverage is an essential caller precondition.
    gapped = [{2, <<"A">>}, {0, <<1>>}]
    ordered = Enum.sort_by(gapped, fn {offset, _payload} -> offset end)
    payloads = Enum.map(ordered, fn {_offset, payload} -> payload end)
    misleading = IO.iodata_to_binary(payloads)

    assert misleading == <<1, "A">>
    assert byte_size(misleading) == 2
    assert ElixirLab.FrameBatchDecoder.decode(misleading) == {:ok, ["A"], <<>>}
    # Decoding does not recover or verify the discarded offset information.
  end
end
