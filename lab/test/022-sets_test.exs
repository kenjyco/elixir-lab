defmodule ElixirLab.SharedLabelsTest do
  use ExUnit.Case

  test "a selection list retains quantities while a set retains membership" do
    selected = [:tea, :tea, :coffee]
    selection_set = MapSet.new(selected)

    assert length(selected) == 3
    assert Enum.frequencies(selected) == %{tea: 2, coffee: 1}
    assert MapSet.size(selection_set) == 2
    assert selection_set == MapSet.new([:tea, :coffee])
    assert MapSet.member?(selection_set, :tea) == true
    assert MapSet.member?(selection_set, :water) == false
  end

  test "common labels include only shared members, regardless of repetition" do
    common = ElixirLab.SharedLabels.common_labels([:tea, :tea, :coffee], [:coffee, :water])

    assert common == MapSet.new([:coffee])
    assert MapSet.size(common) == 1
    assert MapSet.member?(common, :coffee) == true
    assert MapSet.member?(common, :tea) == false
    assert MapSet.member?(common, :water) == false
  end

  test "duplicate insertion is unchanged and new insertion preserves the original" do
    original = MapSet.new([:tea, :tea, :coffee])
    duplicate = MapSet.put(original, :tea)
    expanded = MapSet.put(original, :water)

    assert duplicate == original
    assert MapSet.size(duplicate) == 2
    assert expanded == MapSet.new([:tea, :coffee, :water])
    assert MapSet.size(expanded) == 3
    assert MapSet.member?(expanded, :water) == true
    assert original == MapSet.new([:tea, :coffee])
    assert MapSet.size(original) == 2
    assert MapSet.member?(original, :water) == false
  end

  test "disjoint selections and empty selections have no common members" do
    disjoint = ElixirLab.SharedLabels.common_labels([:tea, :tea, :coffee], [:juice])

    assert disjoint == MapSet.new([])
    assert MapSet.size(disjoint) == 0
    assert ElixirLab.SharedLabels.common_labels([], [:tea]) == MapSet.new([])
    assert ElixirLab.SharedLabels.common_labels([:tea], []) == MapSet.new([])
  end

  test "uniq preserves first-occurrence list order and agrees on cardinality" do
    selected = [:tea, :tea, :coffee]
    reordered = [:coffee, :tea, :coffee]

    # Only lists have order assertions; sets are compared by membership.
    assert Enum.uniq(selected) == [:tea, :coffee]
    assert Enum.uniq(reordered) == [:coffee, :tea]
    assert length(Enum.uniq(selected)) == MapSet.size(MapSet.new(selected))
    assert length(Enum.uniq(reordered)) == MapSet.size(MapSet.new(reordered))
    assert MapSet.new(selected) == MapSet.new(reordered)
  end
end
