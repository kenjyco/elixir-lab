defmodule ElixirLab.WholeIntegerParserTest do
  use ExUnit.Case

  test "complete integer becomes a tagged success" do
    assert Integer.parse("42") == {42, ""}
    assert ElixirLab.WholeIntegerParser.parse_integer("42") == {:ok, 42}
  end

  test "numeric prefix is useful to the library but rejected by whole-input policy" do
    assert Integer.parse("42kg") == {42, "kg"}
    assert ElixirLab.WholeIntegerParser.parse_integer("42kg") == {:error, :trailing_input}
  end

  test "text without a numeric prefix has a distinct error" do
    assert Integer.parse("tea") == :error
    assert ElixirLab.WholeIntegerParser.parse_integer("tea") == {:error, :no_number}
  end

  test "empty input also has no number" do
    assert Integer.parse("") == :error
    assert ElixirLab.WholeIntegerParser.parse_integer("") == {:error, :no_number}
  end

  test "whitespace is not implicitly trimmed at either end" do
    assert Integer.parse(" 42") == :error
    assert ElixirLab.WholeIntegerParser.parse_integer(" 42") == {:error, :no_number}
    assert Integer.parse("42 ") == {42, " "}
    assert ElixirLab.WholeIntegerParser.parse_integer("42 ") == {:error, :trailing_input}
  end

  test "float parsing also exposes unconsumed text" do
    assert Float.parse("3.5kg") == {3.5, "kg"}
  end
end
