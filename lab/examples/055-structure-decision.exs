# From lab/: MIX_BUILD_PATH=../../runs/mix-build mix run examples/055-structure-decision.exs
# All compared inputs satisfy ElixirLab.PartialTraceComparison's trusted valid PARTIAL-trace contract.
# Missing coverage is allowed here, not silently accepted as a complete batch.
show = fn label, arrivals, total, expected_releases, expected_validation ->
  IO.puts("\n#{label} (declared extent #{total})")
  result = ElixirLab.PartialTraceComparison.compare_trusted_partial_trace(arrivals, total)
  true = Enum.map(result.incremental, & &1.released) == expected_releases
  true = result.final_validation == expected_validation

  Enum.each([{:incremental, result.incremental}, {:complete_batch, result.batch}], fn {name, rows} ->
    IO.puts("#{name}: exact per-arrival snapshots")
    Enum.each(rows, &IO.inspect(&1, binaries: :as_binaries, limit: :infinity))
  end)

  IO.inspect(result.final_validation,
    label: "separate final coverage validation",
    binaries: :as_binaries
  )

  result
end

baseline = [{2, <<"at">>}, {0, <<3, "c">>}, {4, <<0>>}]
expected = <<3, "cat", 0>>

result =
  show.("Baseline: out-of-order", baseline, 5, [<<>>, <<3, "cat">>, <<0>>], {:ok, expected})

true = Enum.map(result.incremental, & &1.released_bytes) == [0, 4, 1]
true = Enum.map(result.incremental, & &1.prefix_offset_comparisons) == [1, 2, 1]
true = Enum.map(result.batch, & &1.released) == [<<>>, <<>>, expected]
released = result.incremental |> Enum.map(& &1.released) |> IO.iodata_to_binary()
{:ok, ^released} = ElixirLab.ValidatedFragmentBatch.assemble(baseline, 5)
# Decode released bytes only after the trace ends; no per-arrival decoder is built.
{:ok, ["cat", ""], state} = ElixirLab.IncrementalFrameDecoder.feed(ElixirLab.IncrementalFrameDecoder.new(), released)
:ok = ElixirLab.IncrementalFrameDecoder.finish(state)
true = ElixirLab.FrameBatchDecoder.decode(expected) == {:ok, ["cat", ""], <<>>}
IO.inspect(["cat", ""], label: "final bytes decode to existing payloads")

show.(
  "Changed: same bytes in order",
  [{0, <<3, "c">>}, {2, "at"}, {4, <<0>>}],
  5,
  [<<3, "c">>, "at", <<0>>],
  {:ok, expected}
)

show.(
  "Changed: tiny complete batch, validation/join alone is simpler",
  [{0, <<0>>}],
  1,
  [<<0>>],
  {:ok, <<0>>}
)

show.(
  "Changed: missing first fragment, all later bytes retained",
  [{2, "at"}, {4, <<0>>}],
  5,
  [<<>>, <<>>],
  {:error, {:gap, 0, 2}}
)

show.(
  "Changed: retain later fragment beyond internal gap",
  [{4, <<0>>}, {0, <<3, "c">>}, {2, "at"}],
  5,
  [<<>>, <<3, "c">>, <<"at", 0>>],
  {:ok, expected}
)

show.(
  "Changed: release without full final coverage",
  [{0, <<3, "cat">>}],
  5,
  [<<3, "cat">>],
  {:error, {:extent_mismatch, 5, 4}}
)

IO.puts("\nOUTSIDE partial-trace contract: reject using ElixirLab.ValidatedFragmentBatch, do not run experiment")

Enum.each(
  [
    {[{0, "cat"}, {2, "t"}], 3, {:overlap, 3, 2}},
    {[{0, "A"}, {0, "A"}], 1, {:duplicate_offset, 0}},
    {[{-1, "A"}], 1, {:invalid_offset, -1}},
    {[{0, <<>>}], 0, {:empty_fragment, 0}}
  ],
  fn {arrivals, total, reason} ->
    rejected = ElixirLab.ValidatedFragmentBatch.assemble(arrivals, total)
    true = rejected == {:error, reason}
    IO.inspect(rejected, label: "explicit rejection")
  end
)

IO.puts("""
Decision: standard solution wins. Arrival 2 releases the four-byte prefix;
internal-gap evidence shows later bytes survive without loss or repeat.
Retained pending state earns early progress, not a custom collection. A tiny
complete batch favors ordinary ElixirLab.ValidatedFragmentBatch validation/join. Scan counts are only
offset equality comparisons, including stop-at-gap; sorting/traversals/copies
are unmeasured. See ElixirLab.PartialTraceComparison for cost inferences and Map/gb_trees/queue contracts.
Input/oracle and output histories remain retained by this OFFLINE demonstration,
separately from algorithm pending. Logical pending bytes are not a global memory
bound. Without admission limits a missing prefix can retain arbitrarily many
later arrivals; final coverage and EOF policy cannot be inferred from progress.
The ordinary list meets the demonstrated requirement for early release.
""")
