defmodule Lesson029 do
  # Supported input: any binary. Return {:ok, header, payload, remainder}
  # for at least four bytes, or :no_match for every shorter binary.
  # Layout: unsigned 16-bit header, exactly TWO payload bytes, then all rest.
  # The header is an integer value, NOT a payload length.
  # Optional reference links (Elixir 1.19.5):
  # https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#%3C%3C%3E%3E/1
  # https://hexdocs.pm/elixir/1.19.5/Kernel.html#binary_part/3
  def interpret_big(input) when is_binary(input) do
    payload_size = 2

    # <<>> in a pattern consumes segments of the available binary.
    # :: introduces type/modifiers; hyphens join them. unsigned means no sign
    # bit; big puts the most significant byte first. integer-size(16) uses
    # BITS (integer's unit is 1 bit), so the header consumes two bytes.
    # binary-size uses BYTES (unit 8 bits). ^payload_size uses the size bound
    # BEFORE this pattern, not a new binding or the header's value.
    # Only the final ::binary may omit a size: it takes all remaining bytes,
    # including zero. This inspects bytes NOW: it neither waits nor pads.
    case input do
      <<header::unsigned-big-integer-size(16), payload::binary-size(^payload_size),
        remainder::binary>> ->
        {:ok, header, payload, remainder}

      _ ->
        :no_match
    end
  end

  # Same layout and result contract, but little means least significant byte
  # first. Endianness changes only the integer interpretation, not the slices.
  def interpret_little(input) when is_binary(input) do
    payload_size = 2

    case input do
      <<header::unsigned-little-integer-size(16), payload::binary-size(^payload_size),
        remainder::binary>> ->
        {:ok, header, payload, remainder}

      _ ->
        :no_match
    end
  end

  # Prefer a binary pattern to describe several fields and a remainder together.
  # For just one known byte slice, binary_part(input, 2, 2) is sufficient:
  # zero-based offset 2 skips the header; size 2 takes bytes at offsets 2, 3.
  # It returns a binary, with no text/Unicode semantics, and raises
  # ArgumentError if the requested range reaches outside the input.
  # Neither approach needs String counting/slicing for arbitrary binary data.
end
