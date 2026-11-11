defmodule Lesson054 do
  @moduledoc """
  Strict validation of a finite, complete fragment batch, followed by assembly.

  `assemble/2` takes a proper list of `{byte_offset, payload}` tuples and a
  declared nonnegative integer total byte length. Returns `{:ok, binary}` or
  `{:error, reason}`; no partial binary is returned on failure. Reasons are:

    * `:invalid_total` or `:invalid_fragments` (fails `is_list/1`)
    * `{:invalid_fragment, term}` (not a two-element tuple)
    * `{:invalid_offset, offset}` (not a nonnegative integer)
    * `{:nonbinary_payload, offset}` or `{:empty_fragment, offset}`
    * `{:duplicate_offset, offset}`
    * `{:overlap, expected_next, actual_offset}` (never trimmed)
    * `{:gap, expected_next, actual_offset}`
    * `{:extent_mismatch, declared_total, actual_end}`

  Precedence: total, list shape, then first malformed fragment in caller order
  (tuple shape, offset, binary, nonempty). Only then sort and check coverage;
  the first violation in sorted order wins, duplicate before overlap before
  gap at that step. Multiple faults need not all be reported. Final extent is
  checked only after contiguous coverage. A missing suffix therefore fails
  even if all supplied fragments are contiguous. Empty list with total 0 is
  valid. The caller supplies the intended extent; we cannot authenticate it.
  Proper list structure is a caller precondition: `is_list/1` also accepts
  improper lists, which are outside this contract and may raise in Enum.

  Offsets and lengths are bytes, not characters. Binary payloads may contain
  arbitrary bytes. Empty fragments are rejected, but a nonempty fragment can
  contain zero-length frame headers. Coverage does not prove frame encoding.
  This strict rejection policy is not universal network/retransmission
  semantics: no merging, deduplication, trimming or incremental state exists.
  """

  # Installed public contracts: Elixir 1.19.5.
  # https://hexdocs.pm/elixir/1.19.5/Enum.html#reduce_while/3
  # https://hexdocs.pm/elixir/1.19.5/Enum.html#sort_by/3
  # https://hexdocs.pm/elixir/1.19.5/IO.html#iodata_to_binary/1
  def assemble(fragments, total) do
    cond do
      not is_integer(total) or total < 0 ->
        {:error, :invalid_total}

      not is_list(fragments) ->
        {:error, :invalid_fragments}

      true ->
        with :ok <- validate_shapes(fragments),
             # sort_by/2 returns original tuples in ascending offset-key order.
             ordered <- Enum.sort_by(fragments, fn {offset, _payload} -> offset end),
             :ok <- validate_coverage(ordered, total) do
          # This is the ONLY assembly branch. Both validation passes, including
          # final extent, have succeeded before extracting or joining payloads.
          # map/2 extracts one payload per tuple in that same sorted order.
          payloads = Enum.map(ordered, fn {_offset, payload} -> payload end)
          # A list of binaries is iodata. This joins raw bytes without Unicode
          # conversion; general iodata can raise ArgumentError, but the earlier
          # binary checks establish valid iodata here. Multiplicity is retained.
          {:ok, IO.iodata_to_binary(payloads)}
        end
    end
  end

  defp validate_shapes(fragments) do
    # reduce_while/3 returns the last accumulator. :cont continues; :halt
    # returns immediately. This pass must precede tuple-key sorting/byte_size.
    Enum.reduce_while(fragments, :ok, fn fragment, :ok ->
      case fragment do
        {offset, payload} ->
          cond do
            not is_integer(offset) or offset < 0 ->
              {:halt, {:error, {:invalid_offset, offset}}}

            not is_binary(payload) ->
              {:halt, {:error, {:nonbinary_payload, offset}}}

            byte_size(payload) == 0 ->
              {:halt, {:error, {:empty_fragment, offset}}}

            true ->
              {:cont, :ok}
          end

        other ->
          {:halt, {:error, {:invalid_fragment, other}}}
      end
    end)
  end

  defp validate_coverage(ordered, total) do
    # Sorting established order, not continuity or uniqueness. No bytes join.

    result =
      Enum.reduce_while(ordered, {:next, 0, nil}, fn {offset, payload}, {:next, next, previous} ->
        cond do
          offset == previous -> {:halt, {:error, {:duplicate_offset, offset}}}
          offset < next -> {:halt, {:error, {:overlap, next, offset}}}
          offset > next -> {:halt, {:error, {:gap, next, offset}}}
          true -> {:cont, {:next, offset + byte_size(payload), offset}}
        end
      end)

    case result do
      {:next, ^total, _previous} -> :ok
      {:next, actual_end, _previous} -> {:error, {:extent_mismatch, total, actual_end}}
      {:error, _reason} = error -> error
    end
  end

  # Ordinary batch sorting and validation suffice here. A requirement to
  # release bytes before the entire batch exists would be a different problem,
  # not evidence that this example needs a new collection or framework.
end
