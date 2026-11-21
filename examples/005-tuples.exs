# Run: elixir examples/005-tuples.exs
# Optional reference links (Elixir 1.19.5):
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

# tuple_size(pair) returns 2. elem(pair, 0) reads the tag and
# elem(pair, 1) reads the payload. Size and access take constant time.
# Only 0 and 1 are valid indices here. A negative or out-of-range index
# raises ArgumentError (see the failure companion).
# Outputs: 2, :ok, "tea".
IO.inspect(tuple_size(pair))
IO.inspect(elem(pair, 0))
IO.inspect(elem(pair, 1))

# put_elem(pair, 1, "coffee") replaces the payload in a new tuple
# of the same size. The index must already exist. As with elem,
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
