# Run separately: elixir examples/006-lists-failure.exs
# The empty list has no head. Calling hd([]) raises ArgumentError.
# The exception goes unrescued, so the process exits nonzero.
IO.inspect(hd([]))
