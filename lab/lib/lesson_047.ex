defmodule Lesson047 do
  # take_frame(input) accepts a binary and returns {:ok, payload, remainder} for
  # ONE complete frame, or :incomplete when the header or body is missing.
  # Format: one unsigned byte (0..255) gives the payload length in bytes,
  # excluding the header. Payload bytes are arbitrary data, not necessarily UTF-8.
  def take_frame(
        <<length::unsigned-integer-size(8), payload::binary-size(length), remainder::binary>>
      ) do
    {:ok, payload, remainder}
  end

  # Ordered clauses try the complete pattern first. Even <<0>> matches it:
  # an empty payload is complete, unlike an absent header (<<>>).
  # A pattern only inspects available bytes: it neither waits nor pads.
  def take_frame(input) when is_binary(input), do: :incomplete

  # Nonbinary inputs are outside the supported domain; no state is retained.
end
