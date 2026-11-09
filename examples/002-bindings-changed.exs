# Changed input: start at 10 instead of 3; the operations are unchanged.
# Run independently: elixir examples/002-bindings-changed.exs
# Output: 10, then 11, on separate lines.
# See 002-bindings.exs for binding and rebinding, and 001-values.exs for
# IO.inspect/1. No earlier script needs to run first.
count = 10
saved = count
count = count + 1
IO.inspect(saved)
IO.inspect(count)
