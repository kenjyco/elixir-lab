# From the repository root:
# (cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/022-sets.exs)

# IO.puts/1 writes a string followed by a newline; these lines label the cases.
IO.puts("Baseline: selections versus membership")
selected = [:tea, :tea, :coffee]
selection_set = MapSet.new(selected)
IO.inspect(length(selected)) # 3 selections, including two teas
# size/1 takes a set and returns its nonnegative unique-element count.
IO.inspect(MapSet.size(selection_set)) # 2 distinct labels
# member?/2 takes a set and a value and returns a boolean.
IO.inspect(MapSet.member?(selection_set, :tea)) # true
IO.inspect(MapSet.member?(selection_set, :water)) # false

common = Lesson022.common_labels(selected, [:coffee, :water])
# Sets have no promised enumeration order. Check equality/membership instead
# of treating a printed set's element order as part of the result.
IO.inspect(common == MapSet.new([:coffee])) # true: exactly coffee
IO.inspect(MapSet.member?(common, :coffee)) # true

# uniq/1 accepts an enumerable and returns a list keeping first occurrences
# in their original order. That order belongs to this list, not to a MapSet.
unique_labels = Enum.uniq(selected)
IO.inspect(unique_labels) # [:tea, :coffee]
IO.inspect(length(unique_labels) == MapSet.size(selection_set)) # true
# For an order of drinks, duplicates are quantities, not redundant labels.
# Keep the list: converting to a set would lose the second tea order.
IO.inspect(Enum.frequencies(selected)) # %{coffee: 1, tea: 2}

IO.puts("Changed: duplicate, new member, and disjoint selections")
# put/2 takes a set and a value and returns a set; an existing value leaves
# membership unchanged. A new value returns an expanded set, without mutation.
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
