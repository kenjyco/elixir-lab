defmodule Lesson047 do
  # take_frame/1 accepts a binary and returns {:ok, payload, remainder} for
  # ONE complete frame, or :incomplete when the header or body is missing.
  # Format: one unsigned byte (0..255) gives the payload length in bytes,
  # excluding the header. Payload bytes are arbitrary data, not necessarily UTF-8.
  # Installed contracts: Elixir 1.19.5, Kernel.SpecialForms.<<>>/1 and byte_size/1.
  # https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#%3C%3C%3E%3E/1
  #
  # :: introduces segment types/modifiers; hyphens join them. integer-size(8)
  # counts BITS (one byte); binary-size(length) counts BYTES. Here length is
  # bound earlier in the SAME binary pattern, so the later segment can use it.
  # Goal 029 instead used ^payload_size, a size bound outside the pattern;
  # its header was a value, not a length.
  def take_frame(
        <<length::unsigned-integer-size(8), payload::binary-size(length), remainder::binary>>
      ) do
    # The final unsized binary takes every remaining byte, including none.
    # Only the first frame is consumed; the remainder is not interpreted.
    {:ok, payload, remainder}
  end

  # Ordered clauses try the complete pattern first. Even <<0>> matches it:
  # an empty payload is complete, unlike an absent header (<<>>).
  # A pattern only inspects available bytes: it neither waits nor pads.
  def take_frame(input) when is_binary(input), do: :incomplete

  # Binary patterns express a known layout directly without text slicing.
  # This small format example does not establish a need for a custom parser.
  # Nonbinary inputs are outside the supported domain; no state is retained.
end
