defmodule ElixirLab.QuantityValidationTest do
  use ExUnit.Case

  test "baseline and each failure have exact, equivalent results" do
    cases = [
      {%{"quantity" => "3"}, {:ok, 3}},
      {%{}, {:error, :missing}},
      {%{"quantity" => "3x"}, {:error, :invalid_text}},
      {%{"quantity" => "0"}, {:error, :nonpositive}},
      {%{"quantity" => "tea"}, {:error, :invalid_text}},
      {%{"quantity" => ""}, {:error, :invalid_text}},
      {%{"quantity" => "-2"}, {:error, :nonpositive}},
      {%{"quantity" => "1"}, {:ok, 1}},
      {%{"quantity" => "+3"}, {:ok, 3}},
      {%{"quantity" => " 3"}, {:error, :invalid_text}},
      {%{"quantity" => "3 "}, {:error, :invalid_text}},
      {%{quantity: "3"}, {:error, :missing}}
    ]

    Enum.each(cases, fn {input, expected} ->
      assert ElixirLab.QuantityValidation.quantity_case(input) == expected
      assert ElixirLab.QuantityValidation.quantity_with(input) == expected
    end)
  end

  test "present nonstrings are invalid text, not missing or parser exceptions" do
    Enum.each([nil, 3, 3.0, true, :three, [3], [], %{}], fn value ->
      input = %{"quantity" => value}
      assert ElixirLab.QuantityValidation.quantity_case(input) == {:error, :invalid_text}
      assert ElixirLab.QuantityValidation.quantity_with(input) == {:error, :invalid_text}
    end)
  end

  test "non-map arguments are outside the programmer contract" do
    assert_raise FunctionClauseError, fn -> ElixirLab.QuantityValidation.quantity_case(nil) end
    assert_raise FunctionClauseError, fn -> ElixirLab.QuantityValidation.quantity_with(nil) end
  end

  test "first failed arrow returns its value and skips subsequent work" do
    result =
      with {:ok, _text} <- {:error, :missing},
           :ok <- flunk("must not evaluate a later step") do
        flunk("must not evaluate do")
      end

    assert result == {:error, :missing}
  end

  test "ordinary equals inside with still raises MatchError" do
    assert_raise MatchError, fn ->
      with {:ok, _value} = ElixirLab.QuantityValidation.quantity_with(%{}) do
        flunk("must not reach do")
      end
    end
  end

  test "success bindings feed do without changing an outer binding" do
    integer = :outer

    result =
      with {:ok, integer} <- {:ok, 3} do
        {:ok, integer + 1}
      end

    assert result == {:ok, 4}
    assert integer == :outer
  end

  test "incomplete else handles only its declared failure, not every nonmatch" do
    assert ElixirLab.QuantityValidation.incomplete_else_demo({:ok, 3}) == {:ok, 3}
    assert ElixirLab.QuantityValidation.incomplete_else_demo({:error, :missing}) == {:error, :missing}

    assert_raise WithClauseError, fn ->
      ElixirLab.QuantityValidation.incomplete_else_demo({:error, :invalid_text})
    end
  end
end
