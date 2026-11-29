defmodule ElixirLab.ValidatedFragmentBatchTest do
  use ExUnit.Case

  alias ElixirLab.ValidatedFragmentBatch

  test "all six permutations of three distinct fragments give the exact oracle" do
    fragments = [{4, <<0>>}, {0, <<3, "c">>}, {2, <<"at">>}]
    orders = permutations(fragments)
    assert length(orders) == 6
    # uniq/1 removes repeated elements; here it verifies six distinct orders,
    # not payload deduplication. This tiny enumeration is only for 3 fragments.
    assert length(Enum.uniq(orders)) == 6

    Enum.each(orders, fn order ->
      assert ValidatedFragmentBatch.assemble(order, 5) == {:ok, <<3, "cat", 0>>}
      {:ok, batch} = ValidatedFragmentBatch.assemble(order, 5)
      assert batch == ElixirLab.KnownValidFragmentBatch.assemble_known_valid_batch(order)
      assert ElixirLab.FrameBatchDecoder.decode(batch) == {:ok, ["cat", ""], <<>>}
    end)
  end

  test "empty coverage and singleton arbitrary bytes" do
    assert ValidatedFragmentBatch.assemble([], 0) == {:ok, <<>>}
    assert ValidatedFragmentBatch.assemble([{0, <<255, 0, 195>>}], 3) == {:ok, <<255, 0, 195>>}
  end

  test "repeated payloads, empty frames and split multibyte bytes are retained" do
    fragments = [{8, <<0>>}, {4, <<169, 1>>}, {0, <<4, 255, 0, 195>>}, {6, <<255, 0>>}]
    assert ValidatedFragmentBatch.assemble(fragments, 9) == {:ok, <<4, 255, 0, 195, 169, 1, 255, 0, 0>>}
    {:ok, batch} = ValidatedFragmentBatch.assemble(fragments, 9)
    assert ElixirLab.FrameBatchDecoder.decode(batch) == {:ok, [<<255, 0, 195, 169>>, <<255>>, "", ""], <<>>}

    repeated = [{3, <<1, "A">>}, {2, <<0>>}, {0, <<1, "A">>}, {5, <<0>>}]
    assert ValidatedFragmentBatch.assemble(repeated, 6) == {:ok, <<1, "A", 0, 1, "A", 0>>}
  end

  test "invalid total, collection and tuple shapes have tagged errors" do
    Enum.each([-1, 5.0, "5", nil], fn total ->
      assert ValidatedFragmentBatch.assemble([], total) == {:error, :invalid_total}
    end)

    assert ValidatedFragmentBatch.assemble(nil, 0) == {:error, :invalid_fragments}
    assert ValidatedFragmentBatch.assemble(%{}, 0) == {:error, :invalid_fragments}
    assert ValidatedFragmentBatch.assemble([:bad], 0) == {:error, {:invalid_fragment, :bad}}

    assert ValidatedFragmentBatch.assemble([{0, "A", :extra}], 1) ==
             {:error, {:invalid_fragment, {0, "A", :extra}}}
  end

  test "offsets must be nonnegative integers" do
    Enum.each([-1, 0.0, "0", nil], fn offset ->
      assert ValidatedFragmentBatch.assemble([{offset, "A"}], 1) == {:error, {:invalid_offset, offset}}
    end)
  end

  test "payloads must be nonempty binaries, not iodata or partial-byte bitstrings" do
    Enum.each([[65], ["A"], 65, nil, <<1::1>>], fn payload ->
      assert ValidatedFragmentBatch.assemble([{0, payload}], 1) == {:error, {:nonbinary_payload, 0}}
    end)

    assert ValidatedFragmentBatch.assemble([{0, <<>>}], 0) == {:error, {:empty_fragment, 0}}
  end

  test "leading and internal gaps fail even if naive joined bytes would decode" do
    assert ValidatedFragmentBatch.assemble([{1, "A"}], 2) == {:error, {:gap, 0, 1}}
    assert ValidatedFragmentBatch.assemble([{2, "A"}, {0, <<1>>}], 3) == {:error, {:gap, 1, 2}}
  end

  test "duplicate offsets fail with either identical or conflicting bytes" do
    assert ValidatedFragmentBatch.assemble([{0, "A"}, {0, "A"}], 1) == {:error, {:duplicate_offset, 0}}
    assert ValidatedFragmentBatch.assemble([{0, "A"}, {0, "B"}], 1) == {:error, {:duplicate_offset, 0}}

    assert ValidatedFragmentBatch.assemble([{1, "B"}, {0, "A"}, {1, "B"}], 2) ==
             {:error, {:duplicate_offset, 1}}
  end

  test "partial and contained overlaps fail without trimming, even matching bytes" do
    assert ValidatedFragmentBatch.assemble([{2, "t!"}, {0, "cat"}], 4) == {:error, {:overlap, 3, 2}}
    assert ValidatedFragmentBatch.assemble([{0, "cat"}, {1, "a"}], 3) == {:error, {:overlap, 3, 1}}
  end

  test "declared extent detects missing suffix, empty missing batch and excess bytes" do
    assert ValidatedFragmentBatch.assemble([{0, <<3, "cat">>}], 5) ==
             {:error, {:extent_mismatch, 5, 4}}

    assert ValidatedFragmentBatch.assemble([], 1) == {:error, {:extent_mismatch, 1, 0}}
    assert ValidatedFragmentBatch.assemble([{0, "AB"}], 1) == {:error, {:extent_mismatch, 1, 2}}
  end

  test "failure paths return errors, never partial assembly; documented precedence" do
    # Source control flow establishes no assembly before success: the sole
    # IO.iodata_to_binary call is inside with's body after both :ok checks.
    # These failing inputs exercise early shape, late coverage and final extent
    # exits. Invalid iodata must return a tag rather than reach the join and raise.
    assert ValidatedFragmentBatch.assemble([{0, "A"}, {1, :not_iodata}], 2) ==
             {:error, {:nonbinary_payload, 1}}

    assert ValidatedFragmentBatch.assemble([{0, "A"}, {2, "B"}], 3) == {:error, {:gap, 1, 2}}

    assert ValidatedFragmentBatch.assemble([{0, "A"}, {1, "B"}], 3) ==
             {:error, {:extent_mismatch, 3, 2}}

    assert ValidatedFragmentBatch.assemble(:bad, -1) == {:error, :invalid_total}

    assert ValidatedFragmentBatch.assemble([{2, "A"}, {-1, nil}], 3) ==
             {:error, {:invalid_offset, -1}}
  end

  test "valid coverage does not establish valid frame encoding" do
    assert ValidatedFragmentBatch.assemble([{0, <<2, "A">>}], 2) == {:ok, <<2, "A">>}
    assert ElixirLab.FrameBatchDecoder.decode(<<2, "A">>) == {:incomplete, [], <<2, "A">>, 3}
  end

  # Base: the empty list has one ordering, []. Progress: choose each distinct
  # fragment as head and recurse on a list with that one fragment removed.
  # This helper is exercised only on the three distinct baseline fragments.
  defp permutations([]), do: [[]]

  defp permutations(fragments) do
    # flat_map/2 concatenates the lists of orderings produced for each head.
    Enum.flat_map(fragments, fn fragment ->
      # List.delete/2 removes the first equal item; distinct inputs ensure one
      # choice is removed, so recursive input length strictly decreases.
      remaining = List.delete(fragments, fragment)
      Enum.map(permutations(remaining), fn tail -> [fragment | tail] end)
    end)
  end
end
