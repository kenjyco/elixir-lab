# Run: elixir examples/019-aggregation.exs
# Optional reference links (Elixir 1.19.5):
# https://hexdocs.pm/elixir/1.19.5/Enum.html#reduce/3
# https://hexdocs.pm/elixir/1.19.5/Enum.html#sum/1
# https://hexdocs.pm/elixir/1.19.5/Enum.html#frequencies/1
#
# Enum.reduce(enumerable, initial, callback) returns the final accumulator.
# The callback receives the ELEMENT FIRST, then the current accumulator.
# Here the second parameter's {sum, count} pattern unpacks the tuple into
# local names. The returned tuple becomes the next accumulator; it does not
# mutate the previous tuple or the caller's initial binding.
#
# Invariant: after each visited prefix, sum is the sum of that prefix and
# count is its length. Before any visit, the empty prefix has {0, 0}.
# Adding the current number and incrementing count preserves this invariant.
# IO.inspect below exposes each next state; the final expression returns it.
step = fn number, {sum, count} ->
  next = {sum + number, count + 1}
  IO.inspect(next)
  next
end

# Baseline: trace {0, 0} -> {2, 1} -> {6, 2} -> {12, 3}.
numbers = [2, 4, 6]
initial = {0, 0}
IO.inspect(initial)
summary = Enum.reduce(numbers, initial, step)
IO.inspect(summary) # {12, 3}, the returned final accumulator
IO.inspect(initial) # {0, 0}, retained unchanged

# Enum.sum takes a numeric enumerable and returns its sum. Prefer it when
# only a sum is needed; reduce earns its place here by combining sum/count
# in one traversal. Neither this callback nor Enum.sum validates input:
# summation requires numbers (integers or floats), not numeric strings or
# atoms. Non-numeric values cause ArithmeticError, not a tagged result.
{total, count} = summary
library_sum = Enum.sum(numbers)
IO.inspect({total, count})     # {12, 3}
IO.inspect(library_sum)       # 12
IO.inspect(total == library_sum) # true

# Separate baseline: Enum.frequencies takes an enumerable and returns a map
# from each distinct element to its occurrence count. Unlike summation,
# elements need not be numbers. This builtin already states our operation;
# there is no concrete need for a manual map accumulator here.
drinks = [:tea, :tea, :coffee]
frequencies = Enum.frequencies(drinks)
IO.inspect(Map.get(frequencies, :tea))    # 2
IO.inspect(Map.get(frequencies, :coffee)) # 1
IO.inspect(frequencies == %{tea: 2, coffee: 1}) # true; map order is irrelevant

# Changed input: empty. No callback runs, so reduce returns the initial
# accumulator directly (and prints no intermediate states). No mean or
# division is needed to represent the empty summary.
empty = []
empty_summary = Enum.reduce(empty, initial, step)
empty_sum = Enum.sum(empty)
empty_frequencies = Enum.frequencies(empty)
IO.inspect(empty_summary)     # {0, 0}
IO.inspect(empty_sum)         # 0
IO.inspect(empty_frequencies) # %{}
{empty_total, empty_count} = empty_summary
IO.inspect({empty_total, empty_count} == {0, 0}) # true
IO.inspect(empty_total == empty_sum)           # true
IO.inspect(empty_frequencies == %{})           # true
