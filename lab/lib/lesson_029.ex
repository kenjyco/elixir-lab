defmodule ElixirLab.BinaryFieldLayout do
  # Supported input: any binary. Return {:ok, header, payload, remainder}
  # for at least four bytes, or :no_match for every shorter binary.
  # Layout: unsigned 16-bit header, exactly TWO payload bytes, then all rest.
  # The header is an integer value, NOT a payload length.
  def interpret_big(input) when is_binary(input) do
    payload_size = 2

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
end
