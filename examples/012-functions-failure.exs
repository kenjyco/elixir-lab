# Run separately: elixir examples/012-functions-failure.exs
# Intentional failure: call the local copy of Goal012Math with one argument.
defmodule Goal012Math do
  def add(first, second) do
    first + second
  end

  def add(first, second, third) do
    first + second + third
  end
end

Goal012Math.add(2)
