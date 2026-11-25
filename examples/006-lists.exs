# Use small integers so the numeric lists display as numbers.
tail = [20, 30]
list = [10 | tail]

IO.inspect(list)
IO.inspect(hd(list))
IO.inspect(tl(list))
IO.inspect(length(list))

prepended = [5 | list]
appended = list ++ [40]
IO.inspect(prepended)
IO.inspect(appended)
IO.inspect(list)

IO.inspect([10, :ok, "tea", nil])

# Compare an empty list with a list containing nil.
empty = []
IO.inspect(empty)
IO.inspect(length(empty))
IO.inspect(List.first(empty))
IO.inspect(List.first([nil]))
IO.inspect(length([nil]))
