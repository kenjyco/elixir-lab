# Run: elixir examples/017-list-traversal.exs
defmodule Goal017Double do
  def double(list) do
    accumulate(list, [])
  end

  # The visited prefix is doubled in reverse order. Restore its order once.
  defp accumulate([], acc) do
    Enum.reverse(acc)
  end

  defp accumulate([head | tail], acc) do
    accumulate(tail, [head * 2 | acc])
  end

  # Readable body recursion builds the result in input order directly.
  def body_double([]), do: []

  def body_double([head | tail]) do
    [head * 2 | body_double(tail)]
  end

  def compare(input) do
    accumulated = double(input)
    body = body_double(input)
    mapped = Enum.map(input, fn number -> number * 2 end)
    {accumulated, body, mapped, accumulated === body and body === mapped}
  end
end

# Baseline: compare accumulator, body recursion and Enum.map in that order.
original = [10, 20, 30]
IO.inspect(Goal017Double.compare(original))
IO.inspect(original)

# Boundary cases: no heads, one head, then a repeated value.
IO.inspect(Goal017Double.compare([]))

IO.inspect(Goal017Double.compare([10]))

IO.inspect(Goal017Double.compare([10, 20, 10]))
