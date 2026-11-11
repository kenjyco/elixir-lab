defmodule Lesson053 do
  # @moduledoc attaches documentation to this module; triple quotes delimit
  # a multiline string. The contract is documentation, not a runtime check.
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

  # Installed contracts: Elixir 1.19.5.
  # https://hexdocs.pm/elixir/1.19.5/Enum.html#sort_by/3
  # https://hexdocs.pm/elixir/1.19.5/Enum.html#map/2
  # https://hexdocs.pm/elixir/1.19.5/IO.html#iodata_to_binary/1
  def assemble_known_valid_batch(fragments) do
    # sort_by/2 returns the original elements sorted by the callback's key,
    # ascending by default. The tuple pattern selects the integer byte offset.
    ordered = Enum.sort_by(fragments, fn {offset, _payload} -> offset end)

    # map/2 returns one callback result per element, in that sorted order.
    # Unlike a set, this list preserves position and repeated payload bytes.
    payloads = Enum.map(ordered, fn {_offset, payload} -> payload end)

    # Iodata is a binary or nested lists of bytes (integers 0..255) and
    # binaries, with a binary also allowed as a list tail. Our flat list of
    # binaries is a simple instance. iodata_to_binary/1 joins it into a binary;
    # integers mean raw bytes, NOT Unicode code points to encode as UTF-8.
    # Invalid iodata can raise ArgumentError; valid iodata says nothing about
    # offset coverage, which this call no longer even sees.
    IO.iodata_to_binary(payloads)
  end

  # Prefer ordinary sorting and joining for this known complete batch. No
  # custom structure is needed just because arrival order differs. Untrusted
  # offsets would justify a separate validation step (Goal 054), not a claim
  # that sorting validates them. No incremental release/state is provided here.
end
