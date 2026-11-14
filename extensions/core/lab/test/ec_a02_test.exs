defmodule ElixirCore.A02Test do
  use ExUnit.Case, async: true

  alias ElixirCore.A02
  alias ElixirCore.A02.{Guard, QualifiedControl}

  test "qualified and selectively imported calls have independent literal expectations" do
    assert A02.qualified_reverse([1, 2]) == [2, 1]
    assert A02.imported_reverse([1, 2]) == [2, 1]
  end

  test "the same separate scopes reverse a changed list and an empty list" do
    assert A02.qualified_reverse([3, 1, 2]) == [2, 1, 3]
    assert A02.imported_reverse([3, 1, 2]) == [2, 1, 3]
    assert A02.qualified_reverse([]) == []
    assert A02.imported_reverse([]) == []
  end

  test "the required Integer macro supplies the even guard and fallback" do
    assert Guard.classify(4) == :even
    assert Guard.classify(3) == :other
    assert Guard.classify(0) == :even
    assert Guard.classify(-3) == :other
  end

  test "qualification succeeds despite competing reverse/1 imports" do
    assert QualifiedControl.reverse([1, 2]) == [2, 1]
    assert QualifiedControl.reverse([3, 1, 2]) == [2, 1, 3]
    assert QualifiedControl.reverse([]) == []
  end
end
