# Run: elixir examples/016-recursion.exs

defmodule RecursiveSum do
  # Sum small nonnegative integers from n down to 1. Zero returns zero.
  # A negative integer returns {:error, :negative}; all nonintegers return
  # {:error, :not_integer}. Only a positive integer makes a smaller call.
  def sum(0), do: 0

  def sum(n) when is_integer(n) and n > 0 do
    n + sum(n - 1)
  end

  def sum(n) when is_integer(n) and n < 0, do: {:error, :negative}
  def sum(_n), do: {:error, :not_integer}
end

# Baseline and zero boundary.
n = 3
IO.inspect(RecursiveSum.sum(n))
IO.inspect(n)
IO.inspect(RecursiveSum.sum(0))

# Change the depth, then try three inputs outside the summation domain.
IO.inspect(RecursiveSum.sum(4))
IO.inspect(RecursiveSum.sum(-1))
IO.inspect(RecursiveSum.sum(3.0))
IO.inspect(RecursiveSum.sum("3"))

# first..last includes both endpoints. Compare positive inputs only.
# The descending range 1..0 includes 1 and 0, so it cannot model an empty sum.
IO.inspect({RecursiveSum.sum(3), Enum.sum(1..3)})
IO.inspect({RecursiveSum.sum(4), Enum.sum(1..4)})
