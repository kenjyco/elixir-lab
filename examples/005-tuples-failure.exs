# Run separately: elixir examples/005-tuples-failure.exs
# Intentional failure: try the next position beyond the pair.
pair = {:ok, "tea"}
IO.inspect(elem(pair, 2))
