defmodule ElixirLab.KeywordLimitTest do
  use ExUnit.Case

  test "keyword shorthand preserves tuple-list order and duplicate keys" do
    options = [mode: :fast, mode: :safe, limit: 2]
    assert options == [{:mode, :fast}, {:mode, :safe}, {:limit, 2}]
    # Enum.count/2 counts elements whose callback returns a truthy value.
    assert Enum.count(options, fn {key, _value} -> key == :mode end) == 2
    assert Keyword.get(options, :mode, :missing) == :fast
    assert Keyword.get_values(options, :mode) == [:fast, :safe]
    assert Keyword.get_values([mode: :safe, mode: :fast], :mode) == [:safe, :fast]
    assert Keyword.get([mode: :safe, mode: :fast], :mode, :missing) == :safe
  end

  test "put removes every old mode without changing the original or limit" do
    options = [mode: :fast, mode: :safe, limit: 2]
    changed = Keyword.put(options, :mode, :steady)

    # Assert values and counts, not put's placement of unrelated entries.
    assert Keyword.get(changed, :mode, :missing) == :steady
    assert Keyword.get_values(changed, :mode) == [:steady]
    assert Enum.count(changed, fn {key, _value} -> key == :mode end) == 1
    assert Keyword.get_values(changed, :limit) == [2]
    assert length(changed) == 2
    assert options == [{:mode, :fast}, {:mode, :safe}, {:limit, 2}]
    assert Keyword.get_values(options, :mode) == [:fast, :safe]
  end

  test "missing lookup uses the explicit default and has no values" do
    options = [mode: :fast, mode: :safe, limit: 2]
    assert Keyword.get(options, :timeout, :not_supplied) == :not_supplied
    assert Keyword.get_values(options, :timeout) == []
    assert Keyword.get([], :mode, :fallback) == :fallback
    assert Keyword.get_values([], :mode) == []
    assert Keyword.get([mode: nil], :mode, :fallback) == nil
  end

  test "a map replaces its one current mode rather than retaining duplicates" do
    original = %{mode: :fast, limit: 2}
    safe = Map.put(original, :mode, :safe)
    steady = Map.put(safe, :mode, :steady)

    assert original == %{mode: :fast, limit: 2}
    assert safe == %{mode: :safe, limit: 2}
    assert steady == %{mode: :steady, limit: 2}
    assert map_size(steady) == 2
    assert Map.get(steady, :mode, :missing) == :steady
    assert Map.get(steady, :timeout, :not_supplied) == :not_supplied
  end

  test "bracket omission passes the same options to the limit check" do
    assert ElixirLab.KeywordLimit.within_limit?(3, [limit: 2]) == false
    assert ElixirLab.KeywordLimit.within_limit?(3, limit: 2) == false
    assert ElixirLab.KeywordLimit.within_limit?(3, limit: 4) == true
    assert ElixirLab.KeywordLimit.within_limit?(2, []) == true
    assert ElixirLab.KeywordLimit.within_limit?(3, []) == false
    assert ElixirLab.KeywordLimit.within_limit?(3, limit: 2, limit: 4) == false
    assert ElixirLab.KeywordLimit.within_limit?(3, limit: 4, limit: 2) == true
  end
end
