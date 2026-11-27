defmodule Lesson021Test do
  use ExUnit.Case

  test "summarizes the baseline integer list" do
    assert Lesson021.summarize([2, 4, 6]) == {12, 3}
  end

  test "empty input has zero sum and count" do
    assert Lesson021.summarize([]) == {0, 0}
  end

  test "opposite integers cancel without losing their count" do
    assert Lesson021.summarize([-2, 2]) == {0, 2}
  end

  # Defer each call so the assertion can observe the exception.
  test "rejects a numeric string element" do
    assert_raise ArgumentError, fn -> Lesson021.summarize([2, "4"]) end
  end

  test "rejects even a whole-valued float element" do
    assert_raise ArgumentError, fn -> Lesson021.summarize([2, 4.0]) end
  end
end
