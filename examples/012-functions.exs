# Run: elixir examples/012-functions.exs
# The two public functions share a name. Argument count selects the body.
defmodule ArityMath do
  def add(first, second) do
    first + second
  end

  def add(first, second, third) do
    first + second + third
  end
end

# Baseline: pass the same bindings to both arities.
first = 2
second = 3
third = 4
IO.inspect(ArityMath.add(first, second))
IO.inspect(ArityMath.add(first, second, third))
IO.inspect({first, second, third})

# Change only the first argument for the second pair of calls.
first = -2
IO.inspect(ArityMath.add(first, second))
IO.inspect(ArityMath.add(first, second, third))
IO.inspect({first, second, third})
