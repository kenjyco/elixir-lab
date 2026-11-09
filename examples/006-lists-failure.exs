# Run separately: elixir examples/006-lists-failure.exs
# [] has no head. Kernel.hd/1 raises ArgumentError on this actual empty-list
# access; it is deliberately left unrescued, so the process exits nonzero.
IO.inspect(hd([]))
