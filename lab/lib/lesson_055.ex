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

  # Falsifiable requirement: can this ordinary baseline release the four-byte
  # prefix at arrival 2 without loss/repeat, while retaining bytes beyond gaps?
  # The example/tests observe yes. Retained state earns early release, not a
  # custom collection. A tiny complete batch needs only Lesson054 validation/join.
  def compare_trusted_partial_trace(arrivals, total) do
    # map_reduce/3 calls fun(element, acc), expecting {mapped_value, next_acc};
    # it returns {mapped_list, final_acc}. Here each mapped value is a snapshot,
    # and acc is {pending_fragments, next_byte_offset, cumulative_comparisons}.
    # _state intentionally ignores the final accumulator: the history already
    # exposes its values, and this offline comparison offers no resumable state.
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
    # likewise intentionally ignored. with_index/1 pairs each arrival with a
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

  # COST INFERENCE, not measured timings: for p available pending fragments,
  # each arrival sorts (typically O(p log p)), then scans O(r + 1) heads for r
  # releases (or r when exhausted). Repeated blocked arrivals repeat sorting.
  # Snapshot length/byte totals traverse pending; reversal and joining traverse
  # released pieces and may copy bytes. The counter measures NONE of sorting,
  # snapshot traversals, allocations or copies; do not combine it into a score.
  # Complete-batch validation sorts once; earlier release is its missing operation.
  #
  # Batch zeros exclude Lesson054's validation comparisons and sorting too.
  # NATIVE ALTERNATIVES (installed Elixir 1.19.5 / OTP 28.3.2 contracts):
  # Map.put(map, offset, payload) replaces an existing exact (===) key.
  # Map.fetch(map, next) -> {:ok, payload} | :error; Map.pop(map, next) returns
  # {value, updated_map} (default nil if absent), removing keys without ordering.
  # Key operations are documented logarithmic. A map can therefore release exact
  # successors without repeated sorting; it needs an explicit duplicate policy.
  # :gb_trees.insert rejects existing keys, lookup returns {value, v} | none;
  # smallest/take_smallest require nonempty trees and expose ordered minima.
  # delete requires a present key. Trees are opaque, compare keys with ==, and
  # do not rebalance after deletion; height can reflect a formerly larger tree.
  # Balanced lookup/insertion can avoid repeated whole-list sorting;
  # ordered minima/range needs could earn ordering, but exact
  # next-offset lookup alone does not. No such unmet requirement was observed.
  # Neither Map nor tree automatically validates interval overlap, declared extent
  # or caps. Both can track pending byte totals. A future pending-byte cap would
  # need a prospective contiguous release, then a count of the residual pending
  # payload bytes: admit only if that residual fits the cap. Rejection would
  # emit nothing and leave prior state unchanged; assess before committing any
  # release/state change. This is a policy assessment, NOT implemented here,
  # and would not itself bound transient input, copying or global memory.
  # :queue.in inserts at the rear; out removes the oldest at the front (or empty).
  # Those operations are amortized O(1), len is O(n). FIFO arrival order does NOT
  # sort byte offsets: offset 2 at the front would block the later offset 0.
  # Resequencing is established practice; this small evidence favors ordinary
  # collections, not a novel buffer or an unearned throughput target. Standard
  # solution wins. Goals 056/057 require separate authorization and remain locked.
  # https://hexdocs.pm/elixir/1.19.5/Enum.html#map_reduce/3
  # https://hexdocs.pm/elixir/1.19.5/Enum.html#with_index/2
  # https://hexdocs.pm/elixir/1.19.5/Enum.html#sort_by/3
  # https://hexdocs.pm/elixir/1.19.5/Map.html
  # https://www.erlang.org/docs/28/apps/stdlib/gb_trees.html
  # https://www.erlang.org/docs/28/apps/stdlib/queue.html
end
