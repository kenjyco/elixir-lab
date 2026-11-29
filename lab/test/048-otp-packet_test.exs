defmodule ElixirLab.PacketComparisonTest do
  use ExUnit.Case

  test "successful OTP payload and exact rest agree with Goal 047" do
    cases = [
      {<<3, "cat">>, {:ok, "cat", <<>>}},
      {<<3, "cat", 1, "x">>, {:ok, "cat", <<1, "x">>}},
      {<<0>>, {:ok, <<>>, <<>>}},
      {<<0, 255, 0>>, {:ok, <<>>, <<255, 0>>}},
      {<<1, 255, 128, 0>>, {:ok, <<255>>, <<128, 0>>}}
    ]

    Enum.each(cases, fn {input, expected} ->
      assert :erlang.decode_packet(1, input, []) == expected
      assert ElixirLab.LengthPrefixedFrame.take_frame(input) == expected
      assert ElixirLab.PacketComparison.compare(input) == %{otp: expected, teaching: expected}
    end)
  end

  test "incomplete body reports total including header, not bytes missing" do
    Enum.each([<<3>>, <<3, "c">>, <<3, "ca">>], fn input ->
      assert :erlang.decode_packet(1, input, []) == {:more, 4}
      assert ElixirLab.PacketComparison.compare(input) == %{otp: {:more, 4}, teaching: :incomplete}
    end)
  end

  test "absent header has unknown total, unlike a complete empty payload" do
    assert :erlang.decode_packet(1, <<>>, []) == {:more, :undefined}
    assert ElixirLab.PacketComparison.compare(<<>>) == %{otp: {:more, :undefined}, teaching: :incomplete}
    assert :erlang.decode_packet(1, <<0>>, []) == {:ok, <<>>, <<>>}
  end

  test "body limit rejects from header alone, separately from incomplete body" do
    assert :erlang.decode_packet(1, <<3>>, packet_size: 2) == {:error, :invalid}
    assert :erlang.decode_packet(1, <<3, "ca">>, packet_size: 2) == {:error, :invalid}
    assert :erlang.decode_packet(1, <<3, "cat">>, packet_size: 2) == {:error, :invalid}
    assert :erlang.decode_packet(1, <<3>>, []) == {:more, 4}

    # Total size is 3, yet a 2-byte BODY fits the configured limit.
    assert :erlang.decode_packet(1, <<2, "ca">>, packet_size: 2) == {:ok, "ca", <<>>}
    assert :erlang.decode_packet(1, <<0>>, packet_size: 2) == {:ok, <<>>, <<>>}
  end

  test "zero adds no limit while the one-byte header still tops out at 255" do
    # :binary.copy/2 repeats bytes to create this finite maximum-size fixture.
    payload = :binary.copy(<<255>>, 255)
    input = <<255, payload::binary, 0, 128>>
    expected = {:ok, payload, <<0, 128>>}
    assert :erlang.decode_packet(1, input, []) == expected
    assert :erlang.decode_packet(1, input, packet_size: 0) == expected
    assert :erlang.decode_packet(1, input, packet_size: 255) == expected
    assert :erlang.decode_packet(1, input, packet_size: 254) == {:error, :invalid}
    assert ElixirLab.PacketComparison.compare(input) == %{otp: expected, teaching: expected}
  end
end
