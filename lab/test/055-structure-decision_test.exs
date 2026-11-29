defmodule ElixirLab.PartialTraceComparisonTest do
  use ExUnit.Case

  @arrivals [{2, <<"at">>}, {0, <<3, "c">>}, {4, <<0>>}]
  @bytes <<3, "cat", 0>>

  test "exact baseline exposes releases, retention and scan counts; batch waits" do
    result = ElixirLab.PartialTraceComparison.compare_trusted_partial_trace(@arrivals, 5)
    rows = result.incremental
    assert Enum.map(rows, & &1.released) == [<<>>, <<3, "cat">>, <<0>>]
    assert Enum.map(rows, & &1.released_bytes) == [0, 4, 1]
    assert Enum.map(rows, & &1.total_emitted_bytes) == [0, 4, 5]
    assert Enum.map(rows, & &1.next_offset) == [0, 4, 5]
    assert Enum.map(rows, & &1.pending) == [[{2, "at"}], [], []]
    assert Enum.map(rows, & &1.pending_fragments) == [1, 0, 0]
    assert Enum.map(rows, & &1.pending_payload_bytes) == [2, 0, 0]
    assert Enum.map(rows, & &1.gap_blocked) == [true, false, false]
    assert Enum.map(rows, & &1.prefix_offset_comparisons) == [1, 2, 1]
    assert Enum.map(rows, & &1.cumulative_prefix_offset_comparisons) == [1, 3, 4]
    assert Enum.map(result.batch, & &1.released) == [<<>>, <<>>, @bytes]
    assert Enum.map(result.batch, & &1.total_emitted_bytes) == [0, 0, 5]
    assert Enum.map(result.batch, & &1.next_offset) == [0, 0, 5]

    assert Enum.map(result.batch, & &1.pending) == [
             [{2, "at"}],
             [{0, <<3, "c">>}, {2, "at"}],
             []
           ]

    assert Enum.map(result.batch, & &1.pending_fragments) == [1, 2, 0]
    assert Enum.map(result.batch, & &1.pending_payload_bytes) == [2, 4, 0]
    assert Enum.all?(result.batch, &(&1.gap_blocked == :not_scanned))
    assert Enum.all?(result.batch, &(&1.prefix_offset_comparisons == 0))
    assert result.final_validation == {:ok, @bytes}
    assert releases(rows) == @bytes
    # Decode only final bytes; no per-arrival framing/composition API.
    assert {:ok, ["cat", ""], state} = ElixirLab.IncrementalFrameDecoder.feed(ElixirLab.IncrementalFrameDecoder.new(), releases(rows))
    assert ElixirLab.IncrementalFrameDecoder.finish(state) == :ok
    assert ElixirLab.FrameBatchDecoder.decode(elem(result.final_validation, 1)) == {:ok, ["cat", ""], <<>>}
  end

  test "same bytes in order need one prefix comparison per arrival" do
    arrivals = [{0, <<3, "c">>}, {2, "at"}, {4, <<0>>}]
    result = checked_trace(arrivals, 5)
    assert Enum.map(result.incremental, & &1.released) == [<<3, "c">>, "at", <<0>>]
    assert Enum.map(result.incremental, & &1.prefix_offset_comparisons) == [1, 1, 1]
    assert Enum.all?(result.incremental, &(&1.pending == []))
    assert releases(result.incremental) == @bytes
    assert result.final_validation == {:ok, @bytes}
  end

  test "tiny complete batch gains no early release; empty trace is also valid" do
    result = checked_trace([{0, <<0>>}], 1)
    assert releases(result.incremental) == releases(result.batch)
    assert result.final_validation == ElixirLab.ValidatedFragmentBatch.assemble([{0, <<0>>}], 1)
    assert result.final_validation == {:ok, <<0>>}

    assert ElixirLab.PartialTraceComparison.compare_trusted_partial_trace([], 0) ==
             %{incremental: [], batch: [], final_validation: {:ok, <<>>}}
  end

  test "missing first fragment retains all later bytes, not a complete batch" do
    result = checked_trace([{2, "at"}, {4, <<0>>}], 5)

    assert Enum.map(result.incremental, & &1.pending) == [
             [{2, "at"}],
             [{2, "at"}, {4, <<0>>}]
           ]

    assert Enum.map(result.incremental, & &1.pending_payload_bytes) == [2, 3]
    assert Enum.map(result.incremental, & &1.pending_fragments) == [1, 2]
    assert Enum.map(result.incremental, & &1.prefix_offset_comparisons) == [1, 1]
    assert Enum.all?(result.incremental, & &1.gap_blocked)
    assert releases(result.incremental) == <<>>
    assert releases(result.batch) == <<>>
    assert result.final_validation == {:error, {:gap, 0, 2}}
  end

  test "release retains later-gap bytes; stop-at-gap comparison is included" do
    arrivals = [{4, <<0>>}, {0, <<3, "c">>}, {2, "at"}]
    result = checked_trace(arrivals, 5)
    assert Enum.map(result.incremental, & &1.released) == [<<>>, <<3, "c">>, "at" <> <<0>>]
    assert Enum.map(result.incremental, & &1.pending) == [[{4, <<0>>}], [{4, <<0>>}], []]
    assert Enum.map(result.incremental, & &1.next_offset) == [0, 2, 5]
    assert Enum.map(result.incremental, & &1.gap_blocked) == [true, true, false]
    assert Enum.map(result.incremental, & &1.prefix_offset_comparisons) == [1, 2, 2]
    assert result.final_validation == {:ok, @bytes}
  end

  test "early release and empty pending do not prove full final coverage" do
    result = checked_trace([{0, <<3, "cat">>}], 5)
    assert [row] = result.incremental
    assert row.released == <<3, "cat">>
    assert row.next_offset == 4
    assert row.pending == []
    refute row.gap_blocked
    assert result.final_validation == {:error, {:extent_mismatch, 5, 4}}
    assert releases(result.batch) == <<>>
    assert hd(result.batch).pending_payload_bytes == 4
  end

  test "conservation and no repeat release across every baseline ordering and repeated bytes" do
    [a, b, c] = @arrivals

    Enum.each([[a, b, c], [a, c, b], [b, a, c], [b, c, a], [c, a, b], [c, b, a]], fn order ->
      result = checked_trace(order, 5)
      assert releases(result.incremental) == @bytes
      assert result.final_validation == {:ok, @bytes}
    end)

    repeated = checked_trace([{2, "A"}, {0, "AA"}, {3, "A"}], 4)
    assert releases(repeated.incremental) == "AAAA"
    assert repeated.final_validation == {:ok, "AAAA"}
  end

  test "outside partial-trace contract: validator explicitly rejects, not the experiment" do
    # Do not run compare_trusted_partial_trace on these: it assumes validity.
    Enum.each(
      [
        {[{0, "cat"}, {2, "t"}], 3, {:overlap, 3, 2}},
        {[{0, "A"}, {0, "A"}], 1, {:duplicate_offset, 0}},
        {[{-1, "A"}], 1, {:invalid_offset, -1}},
        {[{0, <<>>}], 0, {:empty_fragment, 0}},
        {[{0, "AB"}], 1, {:extent_mismatch, 1, 2}}
      ],
      fn {arrivals, total, reason} ->
        assert ElixirLab.ValidatedFragmentBatch.assemble(arrivals, total) == {:error, reason}
      end
    )
  end

  defp releases(rows), do: IO.iodata_to_binary(Enum.map(rows, & &1.released))

  defp checked_trace(arrivals, total) do
    result = ElixirLab.PartialTraceComparison.compare_trusted_partial_trace(arrivals, total)

    Enum.each([result.incremental, result.batch], fn rows ->
      Enum.reduce(rows, {[], <<>>, 0}, fn row, {seen, emitted, previous_next} ->
        seen = [row.arrival | seen]
        # Independent byte-position ledger: every arrived byte is exactly one
        # emitted byte at its offset OR one retained byte, never both or neither.
        arrived = ledger(seen)
        emitted = emitted <> row.released
        emitted_fragments = if emitted == <<>>, do: [], else: [{0, emitted}]
        assert Enum.sort(ledger(emitted_fragments) ++ ledger(row.pending)) == Enum.sort(arrived)
        assert row.next_offset == previous_next + byte_size(row.released)
        assert row.total_emitted_bytes == byte_size(emitted)
        assert row.released_bytes == byte_size(row.released)
        assert row.pending_fragments == length(row.pending)
        assert row.pending_payload_bytes == length(ledger(row.pending))
        {seen, emitted, row.next_offset}
      end)
    end)

    result
  end

  defp ledger(fragments) do
    Enum.flat_map(fragments, fn {offset, bytes} ->
      # with_index/2 starts at the supplied integer offset, so each byte is
      # paired with its absolute byte position rather than a zero-based index.
      bytes
      |> :binary.bin_to_list()
      |> Enum.with_index(offset)
      |> Enum.map(fn {b, i} -> {i, b} end)
    end)
  end
end
