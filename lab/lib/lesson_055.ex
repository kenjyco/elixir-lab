defmodule Lesson055 do
  @moduledoc """
  Offline comparison, not a public insertion API or an untrusted-input buffer.

  `compare_trusted_partial_trace/2` requires a proper finite list of arrivals,
  a nonnegative integer declared extent, nonnegative integer byte offsets,
  nonempty binary payloads, and disjoint/no-duplicate ranges wholly within that
  extent. Coverage may be partial. These are TRUSTED VALID PARTIAL-TRACE
  PRECONDITIONS, not checks made by the prefix experiment. Do not pass malformed
  or overlapping input here: submit it directly to Lesson054.assemble/2.
  Experimental emissions cannot establish untrusted validity.

  Returns incremental and complete-batch histories and `final_validation`, the
  authoritative Lesson054 result on all arrivals. Only successful completed-
  batch validation proves full coverage relative to the declared extent. Early
  progress, even with no pending fragments, does not prove a missing suffix
  exists or does not exist. This is not an EOF/admission policy.

  Each incremental row records exact newly released bytes, released byte count,
  total emitted, next byte offset, sorted pending fragments/count/logical payload
  bytes, gap status, and prefix-scan offset comparisons (per arrival and total).
  A gap blocks when pending's smallest offset differs from next; empty pending
  is not gap-blocked, though a suffix may still be absent. Batch rows instead
  report `:not_scanned` for gap status and zero prefix comparisons: their policy
  waits for the final arrival, validates once, then releases only on success.

  Input remains available for this OFFLINE oracle/comparison. Returned histories
  retain releases and snapshots too. Neither is algorithm pending state. Logical
  pending payload bytes exclude list/map overhead, transient sorting/joining,
  input, histories, and backing binaries retained by subbinaries. They are NOT
  global memory bounds. No admission limit exists: a missing prefix can retain
  arbitrarily many later arrivals across growing extents. A fixed finite extent
  bounds only that particular valid trace, not a general resource policy.
  """

  def compare_trusted_partial_trace(arrivals, total) do
    {incremental, _state} =
      Enum.map_reduce(arrivals, {[], 0, 0}, fn arrival, {pending, next, comparisons} ->
        # Prepend is O(1); sort_by maps keys once and returns ascending tuples.
        ordered = Enum.sort_by([arrival | pending], fn {offset, _} -> offset end)
        {remaining, next_offset, pieces, count} = scan(ordered, next, [], 0)
        released = pieces |> Enum.reverse() |> IO.iodata_to_binary()

        row =
          snapshot(
            arrival,
            released,
            next_offset,
            remaining,
            remaining != [],
            count,
            comparisons + count
          )

        {row, {remaining, next_offset, comparisons + count}}
      end)

    # Final coverage is a separate result, not inferred from incremental rows.
    final_validation = Lesson054.assemble(arrivals, total)
    last_index = length(arrivals) - 1

    # Batch acc is {pending_fragments, emitted_byte_count}; its final value is
    # likewise intentionally ignored. Enum.with_index pairs each arrival with a
    # zero-based arrival index, NOT a byte offset, to identify the last arrival.
    {batch, _state} =
      arrivals
      |> Enum.with_index()
      |> Enum.map_reduce({[], 0}, fn {arrival, index}, {pending, emitted} ->
        accumulated = [arrival | pending]

        {released, remaining} =
          case {index == last_index, final_validation} do
            {true, {:ok, bytes}} -> {bytes, []}
            _ -> {<<>>, accumulated}
          end

        emitted = emitted + byte_size(released)
        row = snapshot(arrival, released, emitted, remaining, :not_scanned, 0, 0)
        {row, {remaining, emitted}}
      end)

    %{incremental: incremental, batch: batch, final_validation: final_validation}
  end

  # Exactly ONE offset == next comparison per visited nonempty head, including
  # the stop-at-gap head. Empty-list termination performs no offset comparison.
  # Consumed fragments disappear from pending and next only increases, so valid
  # disjoint arrivals cannot release a byte twice. The untouched tail stays pending.
  defp scan([], next, pieces, count), do: {[], next, pieces, count}

  defp scan([{offset, payload} | tail] = pending, next, pieces, count) do
    count = count + 1

    if offset == next do
      scan(tail, next + byte_size(payload), [payload | pieces], count)
    else
      {pending, next, pieces, count}
    end
  end

  defp snapshot(arrival, released, next, pending, gap, count, cumulative) do
    %{
      arrival: arrival,
      released: released,
      released_bytes: byte_size(released),
      total_emitted_bytes: next,
      next_offset: next,
      pending: pending,
      pending_fragments: length(pending),
      pending_payload_bytes:
        Enum.reduce(pending, 0, fn {_, bytes}, n -> n + byte_size(bytes) end),
      gap_blocked: gap,
      prefix_offset_comparisons: count,
      cumulative_prefix_offset_comparisons: cumulative
    }
  end

  # The prefix counter excludes sorting, traversal to build snapshots and
  # copying released bytes. Sorting again on each arrival has a cost even
  # when the first comparison stops at a gap.
  #
  # Map.fetch(pending, next) could locate an exact offset; Map.put at an
  # existing key replaces its value. :gb_trees.lookup(next, tree) also tests
  # for an exact key and the tree additionally supports minimum-key queries.
  # :queue.out removes the oldest arrival, which may still lie beyond a gap.
  # None of these operations validates interval coverage. Chapter 18 compares
  # them with the ordinary list against the requirements of this trace.
end
