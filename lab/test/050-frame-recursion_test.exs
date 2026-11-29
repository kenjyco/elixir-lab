defmodule ElixirLab.FrameBatchDecoderTest do
  use ExUnit.Case

  test "zero, one and several frames preserve wire order and empty payloads" do
    Enum.each(
      [
        {<<>>, []},
        {<<0>>, [<<>>]},
        {<<2, 255, 128>>, [<<255, 128>>]},
        {<<1, "A", 0, 1, "B">>, ["A", <<>>, "B"]},
        {<<0, 0, 1, "A", 1, "B", 1, "A">>, [<<>>, <<>>, "A", "B", "A"]}
      ],
      fn {input, expected} ->
        assert {:ok, payloads, <<>>} = ElixirLab.FrameBatchDecoder.decode(input)
        assert payloads == expected
        assert_conservation(input, payloads, <<>>, 0)
      end
    )
  end

  test "incomplete nonempty suffix retains exact bytes and ordered completed prefix" do
    Enum.each(
      [
        {<<2>>, [], <<2>>, 3},
        {<<2, 255>>, [], <<2, 255>>, 3},
        {<<1, "A", 2, "B">>, ["A"], <<2, "B">>, 3},
        {<<1, "A", 0, 1, "B", 3, 255, 128>>, ["A", <<>>, "B"], <<3, 255, 128>>, 4}
      ],
      fn {input, expected, tail, total} ->
        assert {:incomplete, payloads, ^tail, ^total} = ElixirLab.FrameBatchDecoder.decode(input)
        assert payloads == expected
        assert :erlang.decode_packet(1, tail, []) == {:more, total}
        assert_conservation(input, payloads, tail, 0)
      end
    )
  end

  test "body limit stops on decoder error and preserves the successful prefix" do
    Enum.each([<<2>>, <<2, 255>>, <<2, 255, 128, 0>>], fn tail ->
      Enum.each([<<>>, <<1, "A", 0, 1, "B">>], fn prefix ->
        expected = if prefix == <<>>, do: [], else: ["A", <<>>, "B"]
        # <> joins two binaries in order; it does not decode text.
        input = prefix <> tail
        assert {:error, :invalid, payloads, ^tail} = ElixirLab.FrameBatchDecoder.decode(input, 1)
        assert payloads == expected
        assert :erlang.decode_packet(1, tail, packet_size: 1) == {:error, :invalid}
        assert_conservation(input, payloads, tail, 1)
      end)
    end)
  end

  test "limit counts body bytes, while zero means unlimited rather than empty only" do
    assert ElixirLab.FrameBatchDecoder.decode(<<1, "A", 0>>, 1) == {:ok, ["A", <<>>], <<>>}
    assert ElixirLab.FrameBatchDecoder.decode(<<2, 255, 128>>, 0) == {:ok, [<<255, 128>>], <<>>}
    payload = :binary.copy(<<255>>, 255)
    assert ElixirLab.FrameBatchDecoder.decode(<<255, payload::binary>>, 255) == {:ok, [payload], <<>>}
    assert ElixirLab.FrameBatchDecoder.decode(<<>>, 1) == {:ok, [], <<>>}
  end

  test "invalid caller policy is not a decoder rejection" do
    Enum.each([-1, 256, 1.0, :unlimited, []], fn limit ->
      assert_raise FunctionClauseError, fn -> ElixirLab.FrameBatchDecoder.decode(<<>>, limit) end
    end)

    assert_raise FunctionClauseError, fn -> ElixirLab.FrameBatchDecoder.decode([0]) end
  end

  # Independently walk the expected completed prefix through OTP. Check every
  # handoff consumes header + body, then count consumed plus retained bytes.
  defp assert_conservation(input, payloads, retained, limit) do
    consumed = assert_steps(input, payloads, retained, limit)
    assert consumed + byte_size(retained) == byte_size(input)
  end

  defp assert_steps(remaining, [], retained, _limit) do
    assert remaining == retained
    0
  end

  defp assert_steps(remaining, [payload | tail], retained, limit) do
    assert {:ok, ^payload, rest} = :erlang.decode_packet(1, remaining, packet_size: limit)
    consumed = byte_size(remaining) - byte_size(rest)
    assert consumed == 1 + byte_size(payload)
    assert consumed >= 1
    assert byte_size(rest) < byte_size(remaining)
    assert remaining == <<byte_size(payload), payload::binary, rest::binary>>
    consumed + assert_steps(rest, tail, retained, limit)
  end
end
