# Run: elixir examples/006-lists.exs
# Optional reference links (Elixir 1.19.5):
# https://hexdocs.pm/elixir/1.19.5/List.html
# https://hexdocs.pm/elixir/1.19.5/Kernel.html#hd/1
# https://hexdocs.pm/elixir/1.19.5/Kernel.html#tl/1
# https://hexdocs.pm/elixir/1.19.5/Kernel.html#length/1
# https://hexdocs.pm/elixir/1.19.5/Kernel.html#++/2
# https://hexdocs.pm/elixir/1.19.5/List.html#first/1
#
# Square brackets make an ordered list literal: [10, 20, 30]. [] is the
# empty list. [head | tail] constructs one cons cell holding an element and
# a tail. A proper list is linked cons cells ending in []; a non-list tail
# would make an improper list, outside this example's proper-list contract.
tail = [20, 30]
list = [10 | tail]

# Baseline hand trace: [10 | [20 | [30 | []]]] is [10, 20, 30].
# First cell: head 10, tail [20, 30]. Next: head 20, tail [30].
# Last: head 30, tail []. The terminator [] has no head or tail.
# hd(list) returns the first element; tl(list) returns the remaining list. Both take
# constant time on a nonempty list; both raise ArgumentError on [].
# length(list) counts the elements in this proper list by traversing
# every cell (linear time). Indexing also requires walking to the position,
# unlike direct tuple access; a list is not an array.
# Outputs: [10, 20, 30], 10, [20, 30], 3.
IO.inspect(list)
IO.inspect(hd(list))
IO.inspect(tl(list))
IO.inspect(length(list))

# Prepending makes one new cell and shares the existing tail: constant time.
# ++ concatenates two proper lists here, traversing/copying the left spine
# and sharing the right list. Appending costs linear time in the left length.
# Neither changes list. Outputs: [5, 10, 20, 30], [10, 20, 30, 40],
# then the preserved original [10, 20, 30].
prepended = [5 | list]
appended = list ++ [40]
IO.inspect(prepended)
IO.inspect(appended)
IO.inspect(list)

# Lists may mix value types; they need not be numeric or homogeneous.
# These small integers avoid a printable-character-list display.
IO.inspect([10, :ok, "tea", nil])

# Changed input: [] has length 0. List.first returns the first element of
# a nonempty list, or nil for [], in constant time rather than raising.
# nil can itself be an element, so it is not a unique empty-list marker.
# Outputs: [], 0, nil, nil, 1. The failure companion separately calls hd([]).
empty = []
IO.inspect(empty)
IO.inspect(length(empty))
IO.inspect(List.first(empty))
IO.inspect(List.first([nil]))
IO.inspect(length([nil]))

# Choose lists for ordered collections and cheap front insertion. Frequent
# positional reads or repeated append would motivate a different collection
# or construction strategy; no timing experiment is needed for this contract.
