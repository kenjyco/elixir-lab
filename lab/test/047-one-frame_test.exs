defmodule ElixirLab.LengthPrefixedFrameTest do
  use ExUnit.Case

  test "baseline consumes only one frame and retains exact bytes" do
    assert ElixirLab.LengthPrefixedFrame.take_frame(<<3, 99, 97, 116, 1, 120>>) ==
             {:ok, <<99, 97, 116>>, <<1, 120>>}

    assert ElixirLab.LengthPrefixedFrame.take_frame(<<3, "cat">>) == {:ok, "cat", <<>>}
  end

  test "zero length is a complete empty payload, not incomplete input" do
    assert ElixirLab.LengthPrefixedFrame.take_frame(<<0>>) == {:ok, <<>>, <<>>}
    assert ElixirLab.LengthPrefixedFrame.take_frame(<<0, 255, 0>>) == {:ok, <<>>, <<255, 0>>}
  end

  test "absent header and short bodies return an explicit incomplete result" do
    assert ElixirLab.LengthPrefixedFrame.take_frame(<<>>) == :incomplete
    assert ElixirLab.LengthPrefixedFrame.take_frame(<<3>>) == :incomplete
    assert ElixirLab.LengthPrefixedFrame.take_frame(<<3, "c">>) == :incomplete
    assert ElixirLab.LengthPrefixedFrame.take_frame(<<3, "ca">>) == :incomplete
  end

  test "payload and remainder are arbitrary bytes, not UTF-8 text" do
    assert ElixirLab.LengthPrefixedFrame.take_frame(<<1, 255>>) == {:ok, <<255>>, <<>>}

    assert ElixirLab.LengthPrefixedFrame.take_frame(<<2, 255, 0, 128, 0>>) ==
             {:ok, <<255, 0>>, <<128, 0>>}
  end

  test "unsigned maximum length is 255 payload bytes excluding the header" do
    # :binary is an Erlang module atom; .copy(binary, count) repeats bytes.
    # This standard helper creates only the finite maximum-size test fixture.
    payload = :binary.copy(<<255>>, 255)
    input = <<255, payload::binary, 0, 128>>
    assert byte_size(payload) == 255
    assert byte_size(input) == 258
    assert ElixirLab.LengthPrefixedFrame.take_frame(input) == {:ok, payload, <<0, 128>>}
    assert ElixirLab.LengthPrefixedFrame.take_frame(<<255, payload::binary>>) == {:ok, payload, <<>>}

    assert ElixirLab.LengthPrefixedFrame.take_frame(<<255, :binary.copy(<<255>>, 254)::binary>>) ==
             :incomplete
  end
end
