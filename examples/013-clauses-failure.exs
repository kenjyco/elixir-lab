# Run independently: elixir examples/013-clauses-failure.exs
# Expected: unrescued FunctionClauseError and a nonzero exit status.
# This script defines the same module itself; no earlier script is needed.
defmodule Goal013Shapes do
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

# describe/1 exists, but :unexpected matches none of its parameter patterns.
# This is not a wrong-arity call: describe/2 would be a different, undefined
# function and would raise UndefinedFunctionError instead (see Goal 012).
Goal013Shapes.describe(:unexpected)
