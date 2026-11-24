# Group the addition in the second call to compare evaluation orders.
IO.inspect(2 + 3 * 4)
IO.inspect((2 + 3) * 4)
