# Run: elixir examples/017-list-traversal.exs
# Optional reference links (Elixir 1.19.5):
# https://hexdocs.pm/elixir/1.19.5/Enum.html#reverse/1
# https://hexdocs.pm/elixir/1.19.5/Enum.html#map/2
#
# These doubling functions accept short proper lists of numbers (integers
# or floats), including []. They return a new list in the original order,
# retaining duplicates. A proper list ends in []; each recursive step
# consumes one head, so its remaining tail gets shorter toward that base.
# These are not validators: nonnumeric heads raise ArithmeticError at *,
# and non-list inputs or improper tails eventually have no matching clause
# (FunctionClauseError). No tagged error or arbitrary-enumerable support is
# promised by these custom functions.
defmodule Goal017Double do
  def double(list) do
    accumulate(list, [])
  end

  # defp defines a private helper, callable only inside this module.
  # The accumulator holds the doubled, already-visited prefix in REVERSE
  # order. Enum.reverse(acc) returns a list in reversed enumeration order;
  # calling it once at the base case restores the original input order.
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

  # A tiny display helper keeps all four comparisons identical. Enum.map
  # takes an enumerable and a one-argument function; it returns the list of
  # corresponding results in enumeration order. For our lists this retains
  # input order and duplicates. fn number -> ... end is the long-form
  # anonymous function; multiplying a nonnumber still raises ArithmeticError.
  def compare(input) do
    accumulated = double(input)
    body = body_double(input)
    mapped = Enum.map(input, fn number -> number * 2 end)
    {accumulated, body, mapped, accumulated === body and body === mapped}
  end
end

# Accumulator trace for baseline [10, 20, 30]:
# Remaining input     Accumulator (doubled visited prefix, reversed)
# [10, 20, 30]        []
# [20, 30]            [20]
# [30]                [40, 20]
# []                  [60, 40, 20]
# Base case: Enum.reverse([60, 40, 20]) -> [20, 40, 60].
# Each call receives NEW immutable arguments, not an updated mutable acc.
# Prepending adds a new front cell; it neither mutates acc nor the input.
# The recursive call in accumulate is in tail position: its caller has
# no work left after it returns. The final reverse is done at the base case.
# By contrast, body_double has a pending cons at each recursive step:
# [20 | body_double([20, 30])], then [40 | body_double([30])],
# then [60 | body_double([])]. Returns build [] -> [60] -> [40, 60]
# -> [20, 40, 60]. The recursive call is NOT in tail position there.

# Each printed tuple is {accumulated, body, mapped, all_three_equivalent?}.
# === checks exact equality, including list order.
# Baseline: the three results are [20, 40, 60]; original stays [10, 20, 30].
original = [10, 20, 30]
IO.inspect(Goal017Double.compare(original))
IO.inspect(original) # [10, 20, 30], still unchanged

# Changed: empty input reaches both base cases immediately; all return [].
IO.inspect(Goal017Double.compare([]))

# Changed: singleton tail is []; all return [20].
IO.inspect(Goal017Double.compare([10]))

# Changed: duplicates are neither removed nor moved. All return [20, 40, 20],
# NOT [20, 20, 40].
IO.inspect(Goal017Double.compare([10, 20, 10]))

# Prefer Enum.map for ordinary mapping: it states the transformation
# without maintaining recursive clauses or accumulator ordering yourself.
# Explicit recursion is useful when custom traversal/stopping rules are
# required; here it exposes state and order for learning. Tail recursion
# is a technique, not a blanket speed or memory guarantee over body recursion
# or Enum.map. No benchmark or performance superiority is claimed here.
