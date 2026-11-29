# Run: elixir examples/015-closures.exs

defmodule ClosureArithmetic do
  # The second call receives the first call’s result.
  def apply_twice(operation, value) do
    first_result = operation.(value)
    operation.(first_result)
  end

  def double(number) do
    number * 2
  end
end

# Create the first adder before rebinding increment.
increment = 2
old_adder = fn number -> number + increment end
increment = 10

IO.inspect(old_adder.(3))
IO.inspect(ClosureArithmetic.apply_twice(old_adder, 3))

# Create a second adder after the rebinding and compare both on 3.
new_adder = fn number -> number + increment end
IO.inspect(new_adder.(3))
IO.inspect(old_adder.(3))
IO.inspect(increment)

captured_double = &ClosureArithmetic.double/1
explicit_double = fn number -> ClosureArithmetic.double(number) end
IO.inspect(captured_double.(3))
IO.inspect(explicit_double.(3))
