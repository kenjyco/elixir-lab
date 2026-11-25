# Run: elixir examples/019-aggregation.exs
# Trace the new state on each visit; the last expression feeds it back to reduce.
step = fn number, {sum, count} ->
  next = {sum + number, count + 1}
  IO.inspect(next)
  next
end

# Baseline: start the trace before the first visit.
numbers = [2, 4, 6]
initial = {0, 0}
IO.inspect(initial)
summary = Enum.reduce(numbers, initial, step)
IO.inspect(summary)
IO.inspect(initial)

{total, count} = summary
library_sum = Enum.sum(numbers)
IO.inspect({total, count})
IO.inspect(library_sum)
IO.inspect(total == library_sum)

# A frequency map preserves a count for each drink.
drinks = [:tea, :tea, :coffee]
frequencies = Enum.frequencies(drinks)
IO.inspect(Map.get(frequencies, :tea))
IO.inspect(Map.get(frequencies, :coffee))
IO.inspect(frequencies == %{tea: 2, coffee: 1}) # Map equality ignores entry order.

# Changed input: with no visits, compare each operation’s empty result.
empty = []
empty_summary = Enum.reduce(empty, initial, step)
empty_sum = Enum.sum(empty)
empty_frequencies = Enum.frequencies(empty)
IO.inspect(empty_summary)
IO.inspect(empty_sum)
IO.inspect(empty_frequencies)
{empty_total, empty_count} = empty_summary
IO.inspect({empty_total, empty_count} == {0, 0})
IO.inspect(empty_total == empty_sum)
IO.inspect(empty_frequencies == %{})
