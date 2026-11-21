# Run: elixir examples/016-recursion.exs
# Optional reference links (Elixir 1.19.5):
# https://hexdocs.pm/elixir/1.19.5/Kernel.html#def/2
# https://hexdocs.pm/elixir/1.19.5/Kernel.html#is_integer/1
# https://hexdocs.pm/elixir/1.19.5/Enum.html#sum/1
# https://hexdocs.pm/elixir/1.19.5/Range.html
# https://hexdocs.pm/elixir/1.19.5/recursion.html

defmodule Goal016Sum do
  # sum(n) returns the integer sum n + ... + 1 for nonnegative integers.
  # Zero returns 0 immediately; negative integers return {:error, :negative}
  # before recursion. All nonintegers return {:error, :not_integer}, even 3.0.
  # This teaching example is intended for small inputs, not unbounded work.
  # The one-line `, do: expression` is shorthand for a do/end function body.
  def sum(0), do: 0

  def sum(n) when is_integer(n) and n > 0 do
    n + sum(n - 1)
  end

  def sum(n) when is_integer(n) and n < 0, do: {:error, :negative}
  def sum(_n), do: {:error, :not_integer}
end

# A named function calls itself by name: sum(n - 1) starts another call.
# Each call receives a new immutable argument; subtracting 1 does not mutate
# the caller's n. The decreasing measure is the nonnegative integer n:
# every positive step reduces it by exactly 1 until the base case n = 0.
# A base case alone is not enough: calls must also make progress toward it.
# Rejected inputs never enter this chain.
#
# Hand trace for sum(3):
# Arguments descend: 3 -> 2 -> 1 -> 0
#   sum(3) = 3 + sum(2)     (3 + ... is pending)
#   sum(2) = 2 + sum(1)     (2 + ... is pending)
#   sum(1) = 1 + sum(0)     (1 + ... is pending)
#   sum(0) = 0              (base case)
# Returns unwind: 0 -> 1 + 0 = 1 -> 2 + 1 = 3 -> 3 + 3 = 6
# This is NOT a tail call: each caller still must add its n after the
# recursive call returns. Pending additions grow with the input.

# Baseline: positive input, then the immediate zero base case.
n = 3
IO.inspect(Goal016Sum.sum(n)) # 6
IO.inspect(n)                # 3: the caller's argument is unchanged
IO.inspect(Goal016Sum.sum(0)) # 0

# Changed: one more step; invalid-domain inputs return without recursion.
IO.inspect(Goal016Sum.sum(4))   # 10
IO.inspect(Goal016Sum.sum(-1))  # {:error, :negative}
IO.inspect(Goal016Sum.sum(3.0)) # {:error, :not_integer}
IO.inspect(Goal016Sum.sum("3")) # {:error, :not_integer}

# Library comparison for POSITIVE inputs only:
# 1..n is an inclusive integer range: for n >= 1 it visits 1, 2, ..., n
# with step 1 (1..1 contains just 1). Enum.sum takes an enumerable and
# returns the sum of its numeric elements; nonnumeric elements raise
# ArithmeticError. These integer ranges contain only numbers.
# Do not use 1..0 for zero: it is descending, not empty (implicit descending
# ranges are deprecated). Our zero case is explicitly 0 above.
IO.inspect({Goal016Sum.sum(3), Enum.sum(1..3)}) # {6, 6}
IO.inspect({Goal016Sum.sum(4), Enum.sum(1..4)}) # {10, 10}

# Prefer Enum.sum for ordinary summing: it expresses the operation without
# maintaining custom recursive clauses. Explicit recursion is useful when
# a problem needs its own stopping/progress rules; here it exposes the call
# chain for learning, not a benchmark or an optimization claim.
