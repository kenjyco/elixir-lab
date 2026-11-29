# Run independently: elixir examples/013-clauses-failure.exs
# Intentional failure: this file defines its own copy of the function.
defmodule ShapeDispatch do
  def describe([]) do
    :empty
  end

  def describe([head | _tail]) do
    {:head, head}
  end

  def describe({:ok, value}) do
    {:value, value}
  end
end

# Keep the arity and try a new argument shape.
ShapeDispatch.describe(:unexpected)
