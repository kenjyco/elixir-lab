# From the repository root:
# (cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/022-sets.exs)

# IO.puts prints each case label followed by a newline.
IO.puts("Baseline: selections versus membership")
selected = [:tea, :tea, :coffee]
selection_set = MapSet.new(selected)
IO.inspect(length(selected)) # 3 selections, including two teas
# MapSet.size(selection_set) counts two distinct labels across three selections.
IO.inspect(MapSet.size(selection_set)) # 2 distinct labels
# The set contains :tea. Looking for :water returns false.
IO.inspect(MapSet.member?(selection_set, :tea)) # true
IO.inspect(MapSet.member?(selection_set, :water)) # false

common = Lesson022.common_labels(selected, [:coffee, :water])
# Sets have no promised enumeration order. Check equality/membership instead
# of treating a printed set's element order as part of the result.
IO.inspect(common == MapSet.new([:coffee])) # true: exactly coffee
IO.inspect(MapSet.member?(common, :coffee)) # true

# Enum.uniq(selected) keeps the first occurrence of each label in list order.
# A MapSet can answer the same membership questions in any enumeration order.
unique_labels = Enum.uniq(selected)
IO.inspect(unique_labels) # [:tea, :coffee]
IO.inspect(length(unique_labels) == MapSet.size(selection_set)) # true
# For an order of drinks, duplicates are quantities, not redundant labels.
# Keep the list: converting to a set would lose the second tea order.
IO.inspect(Enum.frequencies(selected)) # %{coffee: 1, tea: 2}

IO.puts("Changed: duplicate, new member, and disjoint selections")
# Adding :tea again leaves membership unchanged. Adding :water to the original
# set creates a three-member result named expanded. The original still has two.
duplicate = MapSet.put(selection_set, :tea)
IO.inspect(duplicate == selection_set) # true
IO.inspect(MapSet.size(duplicate)) # 2
expanded = MapSet.put(selection_set, :water)
IO.inspect(MapSet.size(expanded)) # 3
IO.inspect(MapSet.member?(expanded, :water)) # true
IO.inspect(MapSet.size(selection_set)) # 2: original preserved
IO.inspect(MapSet.member?(selection_set, :water)) # false

disjoint = Lesson022.common_labels(selected, [:juice])
IO.inspect(disjoint == MapSet.new([])) # true
IO.inspect(MapSet.size(disjoint)) # 0
