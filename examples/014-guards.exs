# Run: elixir examples/014-guards.exs
# Optional reference links (Elixir 1.19.5):
# https://hexdocs.pm/elixir/1.19.5/Kernel.html#module-guards
# https://hexdocs.pm/elixir/1.19.5/Kernel.html#is_integer/1
# https://hexdocs.pm/elixir/1.19.5/Kernel.html#and/2
# https://hexdocs.pm/elixir/1.19.5/Kernel.html#%3E=/2
#
# classify accepts any term, returning {:ok, quantity} only for a
# nonnegative integer; all other inputs return {:error, :invalid_quantity}.
# `when` refines the parameter pattern. Clauses are tried in source order:
# the first whose pattern matches AND whose guard returns true runs.
defmodule Goal014Quantity do
  def classify(quantity) when is_integer(quantity) and quantity >= 0 do
    {:ok, quantity}
  end

  def classify(_quantity) do
    {:error, :invalid_quantity}
  end

  # An ordinary helper does the actual validation and returns a boolean.
  # It is legal in a function body, but not as a local call in a guard.
  def valid_quantity?(quantity) do
    is_integer(quantity) and quantity >= 0
  end

  def classify_in_body(quantity) do
    case valid_quantity?(quantity) do
      true -> {:ok, quantity}
      false -> {:error, :invalid_quantity}
    end
  end
end

# is_integer returns true for integers, false for every other term.
# `and` short-circuits: if its boolean left operand is false, it returns
# false without evaluating the right operand; otherwise it returns the
# right result. Here both operands produce booleans. In an ordinary body,
# a non-boolean left operand would raise BadBooleanError.
#
# Guards allow only a restricted, predictable set of expressions, including
# these type checks, comparisons and boolean operators, not arbitrary local
# function calls or side effects. A false guard skips this clause. A guard
# expression that would raise instead makes the guard fail and selection
# continues; the same expression in a body can raise. Our rejection clause
# explicitly handles failed validation, so these calls do not raise.
#
# Each printed pair is {guarded_result, body_result}; both must agree.

# Baseline: zero boundary and a positive integer are accepted unchanged.
quantity = 0
IO.inspect({Goal014Quantity.classify(quantity), Goal014Quantity.classify_in_body(quantity)})
quantity = 3
IO.inspect({Goal014Quantity.classify(quantity), Goal014Quantity.classify_in_body(quantity)})

# Changed: a negative integer, a string and even a whole-valued float reject.
quantity = -1
IO.inspect({Goal014Quantity.classify(quantity), Goal014Quantity.classify_in_body(quantity)})
quantity = "3"
IO.inspect({Goal014Quantity.classify(quantity), Goal014Quantity.classify_in_body(quantity)})
quantity = 3.0
IO.inspect({Goal014Quantity.classify(quantity), Goal014Quantity.classify_in_body(quantity)})

# Comparison alone is NOT type validation: >= compares all Elixir terms
# structurally. A string orders above a number; 3.0 is also >= 0.
# Both print true despite being rejected as quantities above.
quantity = "3"
IO.inspect(quantity >= 0)
quantity = 3.0
IO.inspect(quantity >= 0)

# Prefer a guard for a small permitted check visible at the clause boundary.
# Use a body decision when validation needs an ordinary reusable helper or
# operations unavailable in guards. This body alternative keeps the same
# contract; it does not make the helper legal in guard context. See the
# independently compiled invalid companion for that restriction.
