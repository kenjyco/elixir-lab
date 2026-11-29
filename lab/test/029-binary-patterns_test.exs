defmodule ElixirLab.BinaryFieldLayoutTest do
  use ExUnit.Case

  test "baseline integer interpretation and exact byte slices in both endian forms" do
    input = <<1, 2, 65, 66, 67>>
    assert ElixirLab.BinaryFieldLayout.interpret_big(input) == {:ok, 258, "AB", "C"}
    assert ElixirLab.BinaryFieldLayout.interpret_little(input) == {:ok, 513, "AB", "C"}
    assert binary_part(input, 2, 2) == "AB"
  end

  test "every short length explicitly fails in both interpretations" do
    Enum.each([<<>>, <<1>>, <<1, 2>>, <<1, 2, 65>>], fn input ->
      assert ElixirLab.BinaryFieldLayout.interpret_big(input) == :no_match
      assert ElixirLab.BinaryFieldLayout.interpret_little(input) == :no_match
    end)
  end

  test "exactly four bytes allow an empty remainder" do
    input = <<1, 2, 65, 66>>
    assert ElixirLab.BinaryFieldLayout.interpret_big(input) == {:ok, 258, "AB", <<>>}
    assert ElixirLab.BinaryFieldLayout.interpret_little(input) == {:ok, 513, "AB", <<>>}
    assert binary_part(input, 2, 2) == "AB"
  end

  test "invalid UTF-8 payload remains arbitrary binary data" do
    input = <<1, 2, 255, 0, 67, 255, 0>>
    assert ElixirLab.BinaryFieldLayout.interpret_big(input) == {:ok, 258, <<255, 0>>, <<67, 255, 0>>}
    assert ElixirLab.BinaryFieldLayout.interpret_little(input) == {:ok, 513, <<255, 0>>, <<67, 255, 0>>}
    assert binary_part(input, 2, 2) == <<255, 0>>
    refute String.valid?(<<255, 0>>)
  end

  test "header is unsigned and does not specify the payload length" do
    assert ElixirLab.BinaryFieldLayout.interpret_big(<<255, 254, 10, 20, 30>>) ==
             {:ok, 65534, <<10, 20>>, <<30>>}

    assert ElixirLab.BinaryFieldLayout.interpret_little(<<255, 254, 10, 20, 30>>) ==
             {:ok, 65279, <<10, 20>>, <<30>>}

    assert ElixirLab.BinaryFieldLayout.interpret_big(<<0, 0, 10, 20>>) == {:ok, 0, <<10, 20>>, <<>>}
    assert ElixirLab.BinaryFieldLayout.interpret_little(<<0, 0, 10, 20>>) == {:ok, 0, <<10, 20>>, <<>>}
  end

  test "binary_part raises rather than manufacturing bytes outside the input" do
    Enum.each([<<>>, <<1>>, <<1, 2>>, <<1, 2, 65>>], fn input ->
      assert_raise ArgumentError, fn -> binary_part(input, 2, 2) end
    end)
  end
end
