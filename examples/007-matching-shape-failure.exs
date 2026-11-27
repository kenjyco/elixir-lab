# Run separately: elixir examples/007-matching-shape-failure.exs
# Intentional failure: keep the tag and vary the number of tuple positions.
{:ok, _} = {:ok, 12, 13}
