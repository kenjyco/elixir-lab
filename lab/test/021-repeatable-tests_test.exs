defmodule Lesson021Test do
  # use ExUnit.Case prepares this module for tests and imports test/assert
  # helpers. Unlike an ordinary function call, use adds setup to the module.
  # Installed contracts: ExUnit.Case, ExUnit.Assertions (Elixir 1.19.5).
  use ExUnit.Case

  # test "description" do ... end registers a named test block.
  # assert requires a truthy result; == compares actual and expected values.
  # A failed comparison reports both sides and makes mix test exit nonzero.
  test "summarizes the baseline integer list" do
    assert Lesson021.summarize([2, 4, 6]) == {12, 3}
  end

  test "empty input has zero sum and count" do
    assert Lesson021.summarize([]) == {0, 0}
  end

  test "opposite integers cancel without losing their count" do
    assert Lesson021.summarize([-2, 2]) == {0, 2}
  end

  # assert_raise ExceptionModule, fn -> ... end runs the zero-argument
  # function and requires that exception; no exception or a different one fails.
  # Full keyword options and exception handling follow in Goals 023 and 026.
  test "rejects a numeric string element" do
    assert_raise ArgumentError, fn -> Lesson021.summarize([2, "4"]) end
  end

  test "rejects even a whole-valued float element" do
    assert_raise ArgumentError, fn -> Lesson021.summarize([2, 4.0]) end
  end
end
