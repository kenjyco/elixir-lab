# Run separately: elixir examples/005-tuples-failure.exs
# A two-element tuple has only indices 0 and 1. Calling elem(pair, 2)
# raises ArgumentError here and stops the script.
pair = {:ok, "tea"}
IO.inspect(elem(pair, 2))
