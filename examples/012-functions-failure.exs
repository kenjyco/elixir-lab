# Run separately: elixir examples/012-functions-failure.exs
# Expected: UndefinedFunctionError and a nonzero exit status (no rescue).
# This is the same minimal module as in 012-functions.exs, so this script
# needs no earlier execution. add/2 and add/3 do not define add/1.
defmodule Goal012Math do
  def add(first, second) do
    first + second
  end

  def add(first, second, third) do
    first + second + third
  end
end

Goal012Math.add(2)
