# Run separately: elixir examples/014-guards-invalid.exs
# Intentionally invalid guard. Compiling the definition exercises the boundary,
# even without a call to classify/1.
defmodule Goal014InvalidQuantity do
  def valid_quantity?(quantity) do
    is_integer(quantity) and quantity >= 0
  end

  def classify(quantity) when valid_quantity?(quantity) do
    {:ok, quantity}
  end

  def classify(_quantity) do
    {:error, :invalid_quantity}
  end
end
