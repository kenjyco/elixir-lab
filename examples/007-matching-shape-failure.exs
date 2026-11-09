# Run separately: elixir examples/007-matching-shape-failure.exs
# A two-element tuple pattern cannot match a three-element tuple, even with
# wildcards. This actual shape mismatch raises MatchError without rescue;
# the process exits nonzero rather than returning false.
{:ok, _} = {:ok, 12, 13}
