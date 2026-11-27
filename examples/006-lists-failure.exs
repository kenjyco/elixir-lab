# Run separately: elixir examples/006-lists-failure.exs
# Intentional failure: ask for a head without supplying a first cell.
IO.inspect(hd([]))
