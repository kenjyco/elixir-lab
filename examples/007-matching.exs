{:ok, value} = {:ok, 12}
IO.inspect(value)

[head | tail] = [10, 20, 30]
IO.inspect(head)
IO.inspect(tail)

{tag, _} = {:ok, 12}
IO.inspect(tag)

# Both positions must agree within this one pattern.
{same, same} = {4, 4}
IO.inspect(same)

expected = 12
IO.inspect(^expected = value)

IO.inspect(value == 12)
IO.inspect(value == 13)

# Keep the earlier value across the unpinned match.
saved = value
value = value + 1
IO.inspect(saved)
IO.inspect(value)
