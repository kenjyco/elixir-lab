# The first position is the tag and the second is its payload.
pair = {:ok, "tea"}

IO.inspect(tuple_size(pair))
IO.inspect(elem(pair, 0))
IO.inspect(elem(pair, 1))

updated_pair = put_elem(pair, 1, "coffee")
IO.inspect(pair)
IO.inspect(updated_pair)

# Keep the same shape with an empty payload.
empty_pair = {:ok, ""}
IO.inspect(tuple_size(empty_pair))
IO.inspect(elem(empty_pair, 0))
IO.inspect(elem(empty_pair, 1))
