# From the repository root:
# (cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/022-sets.exs)

IO.puts("Baseline: selections versus membership")
selected = [:tea, :tea, :coffee]
selection_set = MapSet.new(selected)
IO.inspect(length(selected))
IO.inspect(MapSet.size(selection_set))
IO.inspect(MapSet.member?(selection_set, :tea))
IO.inspect(MapSet.member?(selection_set, :water))

common = ElixirLab.SharedLabels.common_labels(selected, [:coffee, :water])
IO.inspect(common == MapSet.new([:coffee]))
IO.inspect(MapSet.member?(common, :coffee))

# Keep the first occurrence order for the list comparison.
unique_labels = Enum.uniq(selected)
IO.inspect(unique_labels)
IO.inspect(length(unique_labels) == MapSet.size(selection_set))
IO.inspect(Enum.frequencies(selected))

IO.puts("Changed: duplicate, new member, and disjoint selections")
duplicate = MapSet.put(selection_set, :tea)
IO.inspect(duplicate == selection_set)
IO.inspect(MapSet.size(duplicate))
expanded = MapSet.put(selection_set, :water)
IO.inspect(MapSet.size(expanded))
IO.inspect(MapSet.member?(expanded, :water))
IO.inspect(MapSet.size(selection_set))
IO.inspect(MapSet.member?(selection_set, :water))

disjoint = ElixirLab.SharedLabels.common_labels(selected, [:juice])
IO.inspect(disjoint == MapSet.new([]))
IO.inspect(MapSet.size(disjoint))
