defmodule ElixirLab.PacketComparison do
  # compare(input) accepts a binary and returns both unmodified results in a map.
  # This is a comparison, not a decoder wrapper: use OTP directly for framing.
  def compare(input) when is_binary(input) do
    %{
      otp: :erlang.decode_packet(1, input, []),
      teaching: ElixirLab.LengthPrefixedFrame.take_frame(input)
    }
  end
end
