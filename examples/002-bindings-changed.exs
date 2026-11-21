# Changed input: start at 10 instead of 3; the operations are unchanged.
# Run independently: elixir examples/002-bindings-changed.exs
# Output: 10, then 11, on separate lines.
# IO.inspect(saved) prints and returns 10. IO.inspect(count) prints and returns 11.
count = 10
saved = count
count = count + 1
IO.inspect(saved)
IO.inspect(count)
