defmodule ElixirLab.KnownValidFragmentBatch do
  @moduledoc """
  Complete-batch baseline, NOT a validator or an external-input reassembly API.

  `assemble_known_valid_batch/1` requires an already known-valid, nonempty list
  of `{offset, payload}` tuples: offsets are nonnegative integers measured in
  bytes, payloads are nonempty binaries, and together their ranges cover from
  byte 0 contiguously with no gaps or overlaps. All fragments are available.
  In offset order, each next offset equals the previous offset plus its
  payload's `byte_size/1`. The caller establishes this precondition elsewhere;
  this lesson deliberately does not check it. Outside it, results are not a
  reassembly guarantee: sorting/joining can silently conceal missing bytes.

  Returns one binary, preserving every byte and its multiplicity in offset
  order. Offsets describe layout, not arrival order or character positions.
  Fragment boundaries need not coincide with frame or UTF-8 boundaries.
  """

  def assemble_known_valid_batch(fragments) do
    ordered = Enum.sort_by(fragments, fn {offset, _payload} -> offset end)

    payloads = Enum.map(ordered, fn {_offset, payload} -> payload end)

    IO.iodata_to_binary(payloads)
  end
end
