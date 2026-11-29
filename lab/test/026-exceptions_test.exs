defmodule ElixirLab.IntegerConversionTest do
  use ExUnit.Case

  test "complete integer succeeds with all three contracts" do
    assert Integer.parse("42") == {42, ""}
    assert String.to_integer("42") == 42
    assert ElixirLab.WholeIntegerParser.parse_integer("42") == {:ok, 42}
    assert ElixirLab.IntegerConversion.convert_integer("42") == {:ok, 42}
  end

  test "trailing input retains a parser reason lost at recovery" do
    assert Integer.parse("42kg") == {42, "kg"}
    assert ElixirLab.WholeIntegerParser.parse_integer("42kg") == {:error, :trailing_input}
    assert ElixirLab.IntegerConversion.convert_integer("42kg") == {:error, :invalid_integer}
  end

  test "malformed strings raise in raw conversion and lose detail at the boundary" do
    # Enum.each/2 runs a callback for each element and returns :ok. Here the
    # callbacks assert behavior; no list of callback results is needed.
    # Each tuple is {input, expected library result, expected policy result}.
    cases = [
      {"42kg", {42, "kg"}, {:error, :trailing_input}},
      {"tea", :error, {:error, :no_number}},
      {"", :error, {:error, :no_number}}
    ]

    Enum.each(cases, fn {text, parsed, policy} ->
      assert Integer.parse(text) == parsed
      assert ElixirLab.WholeIntegerParser.parse_integer(text) == policy
      assert_raise ArgumentError, fn -> String.to_integer(text) end
      assert ElixirLab.IntegerConversion.convert_integer(text) == {:error, :invalid_integer}
    end)
  end

  test "an error result does not interrupt subsequent evaluation" do
    result = ElixirLab.IntegerConversion.convert_integer("42kg")
    assert {result, :continued} == {{:error, :invalid_integer}, :continued}
  end

  test "RuntimeError raised INSIDE the actual conversion boundary propagates" do
    converter = fn text ->
      assert text == "42"
      raise RuntimeError, "conversion defect"
    end

    # This callback executes inside the SAME try used by normal conversion.
    # A broad rescue would return an error tuple and make assert_raise fail.
    # assert_raise/3 also checks the message; flunk/1 always fails a test.
    assert_raise RuntimeError, "conversion defect", fn ->
      ElixirLab.IntegerConversion.convert_integer("42", converter)
      flunk("evaluation must stop at the exception")
    end
  end

  test "nonstring programmer input raises outside the rescue before conversion" do
    assert_raise ArgumentError,
                 "expected a string and a one-argument conversion function",
                 fn ->
                   ElixirLab.IntegerConversion.convert_integer(42, fn _ -> flunk("must not convert") end)
                 end
  end

  test "callback must be a one-argument conversion function" do
    assert ElixirLab.IntegerConversion.convert_integer("42", &String.to_integer/1) == {:ok, 42}

    assert_raise ArgumentError,
                 "expected a string and a one-argument conversion function",
                 fn -> ElixirLab.IntegerConversion.convert_integer("42", fn -> 42 end) end
  end
end
