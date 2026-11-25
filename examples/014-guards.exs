# Run: elixir examples/014-guards.exs
defmodule Goal014Quantity do
  def classify(quantity) when is_integer(quantity) and quantity >= 0 do
    {:ok, quantity}
  end

  def classify(_quantity) do
    {:error, :invalid_quantity}
  end

  # The body below can call this helper. Putting the same call after when
  # prevents compilation, as the separate 014-guards-invalid.exs demonstrates.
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

# Compare guard and body at the lower bound and above it.
quantity = 0
IO.inspect({Goal014Quantity.classify(quantity), Goal014Quantity.classify_in_body(quantity)})
quantity = 3
IO.inspect({Goal014Quantity.classify(quantity), Goal014Quantity.classify_in_body(quantity)})

# Changed inputs fail the bound or the integer check.
quantity = -1
IO.inspect({Goal014Quantity.classify(quantity), Goal014Quantity.classify_in_body(quantity)})
# A numeric-looking string still has a different type.
quantity = "3"
IO.inspect({Goal014Quantity.classify(quantity), Goal014Quantity.classify_in_body(quantity)})
quantity = 3.0
IO.inspect({Goal014Quantity.classify(quantity), Goal014Quantity.classify_in_body(quantity)})

# Try the comparison on its own, without an integer check.
quantity = "3"
IO.inspect(quantity >= 0)
quantity = 3.0
IO.inspect(quantity >= 0)
