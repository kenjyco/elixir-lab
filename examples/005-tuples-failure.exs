# Run separately: elixir examples/005-tuples-failure.exs
# A two-element tuple has only indices 0 and 1. Kernel.elem/2 raises
# ArgumentError for index 2; this actual invalid access is left unrescued.
pair = {:ok, "tea"}
IO.inspect(elem(pair, 2))
