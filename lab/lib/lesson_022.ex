defmodule Lesson022 do
  # A MapSet is a builtin struct whose fields are private: use public
  # functions, not field access. No custom struct definition is needed here.

  # common_labels takes two lists of labels and returns a MapSet of labels
  # present in both. Repetition and position do not affect the result.
  def common_labels(selected, available) when is_list(selected) and is_list(available) do
    # MapSet.new accepts an enumerable and returns its unique membership view.
    # MapSet.intersection takes two sets and returns only their shared members;
    # disjoint inputs produce an empty set, not an error.
    selected_set = MapSet.new(selected)
    available_set = MapSet.new(available)
    MapSet.intersection(selected_set, available_set)
  end

  # Choose a set for membership and uniqueness, not sequence or quantities.
  # Keep a list when order or duplicate counts matter; converting to a set
  # discards that information. The standard MapSet solves this problem.
end
