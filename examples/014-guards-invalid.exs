# Run separately: elixir examples/014-guards-invalid.exs
# Intentionally invalid source: expect a nonzero compilation exit and a
# diagnostic naming the disallowed local valid_quantity?/1 guard call.
# No call to classify/1 is needed: compilation itself rejects the definition.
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
