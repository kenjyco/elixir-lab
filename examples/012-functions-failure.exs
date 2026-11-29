# Run separately: elixir examples/012-functions-failure.exs
# Intentional failure: call the local copy of ArityMath with one argument.
defmodule ArityMath do
  def add(first, second) do
    first + second
  end

  def add(first, second, third) do
    first + second + third
  end
end

ArityMath.add(2)
