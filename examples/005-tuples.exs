# Run: elixir examples/005-tuples.exs
# Installed contracts (Elixir 1.19.5):
# https://hexdocs.pm/elixir/1.19.5/Tuple.html
# https://hexdocs.pm/elixir/1.19.5/Kernel.html#tuple_size/1
# https://hexdocs.pm/elixir/1.19.5/Kernel.html#elem/2
# https://hexdocs.pm/elixir/1.19.5/Kernel.html#put_elem/3
#
# Curly braces construct a tuple: a fixed-size group whose positions carry
# meaning by convention. Elements can have different types. Here position 0
# is a tag and position 1 is a payload. :ok does not enforce the payload's
# type or automatically handle failure; this is manually constructed data.
# Choose a tuple for a small, fixed shape, not a growing collection.
pair = {:ok, "tea"}

# Baseline: Kernel.tuple_size/1 accepts a tuple and returns its element count.
# Kernel.elem/2 accepts a tuple and a zero-based integer index and returns the
# element there. Size and access take constant time. Valid indices here are
# 0 and 1; a negative or out-of-range index raises ArgumentError (see companion).
# Outputs: 2, :ok, "tea".
IO.inspect(tuple_size(pair))
IO.inspect(elem(pair, 0))
IO.inspect(elem(pair, 1))

# Kernel.put_elem/3 takes a tuple, valid zero-based index and any replacement
# value. It returns a new tuple of the same size, not an insertion or mutation;
# an invalid index raises ArgumentError. Updating makes a shallow copy and
# takes linear time in tuple size. The original binding still holds the old
# value. Outputs: {:ok, "tea"}, then {:ok, "coffee"}.
updated_pair = put_elem(pair, 1, "coffee")
IO.inspect(pair)
IO.inspect(updated_pair)

# Changed input: an empty string is still one payload element, not a missing
# position. Outputs: 2, :ok, "".
empty_pair = {:ok, ""}
IO.inspect(tuple_size(empty_pair))
IO.inspect(elem(empty_pair, 0))
IO.inspect(elem(empty_pair, 1))

# Positional access requires remembering what each index means. For several
# fields or repeated access, destructuring (a later lesson) is often clearer.
# Tuples suit fixed shapes and direct reads, not collection traversal.
