# Run: elixir examples/015-closures.exs
# Optional reference links (Elixir 1.19.5):
# https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#fn/1
# https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#&/1
# https://hexdocs.pm/elixir/1.19.5/Function.html

defmodule Goal015Arithmetic do
  # apply_twice takes a one-argument function and an initial value.
  # It returns the second call's result, passing the first result as input.
  # The supplied function must accept both inputs; errors propagate.
  def apply_twice(operation, value) do
    first_result = operation.(value)
    operation.(first_result)
  end

  # double takes a number and returns twice that number.
  # Like the adders below, it does not validate inputs: nonnumbers raise
  # ArithmeticError. No state is changed by this arithmetic.
  def double(number) do
    number * 2
  end
end

# Baseline: build the long-form closure with increment 2, then rebind.
# `fn number -> ... end` creates a function value, not a named definition.
# `number` is its single parameter; -> separates parameters from the body,
# and the body's result is returned. Each call supplies a fresh argument.
# This adder takes a number and returns that number plus the captured value.
increment = 2
old_adder = fn number -> number + increment end
increment = 10

# `.()` invokes a function VALUE held in a variable. The dot distinguishes
# this from a named call such as Goal015Arithmetic.apply_twice(...).
# The closure retains access to increment's lexical binding at creation:
# rebinding the outer name to 10 does not replace the captured 2.
IO.inspect(old_adder.(3))                              # 5
IO.inspect(Goal015Arithmetic.apply_twice(old_adder, 3)) # 7 (3 + 2 + 2)

# Changed: a new closure sees the current outer binding, 10.
new_adder = fn number -> number + increment end
IO.inspect(new_adder.(3)) # 13
IO.inspect(old_adder.(3)) # 5, still unchanged
IO.inspect(increment)    # 10, the outer binding is unchanged by calls

# After the long form: capture an existing named arithmetic function.
# `&Module.function/arity` creates a function value without calling it.
# Here & captures public double/1; /1 specifies one argument, not division.
# The explicit fn forwards its argument to the same named function.
captured_double = &Goal015Arithmetic.double/1
explicit_double = fn number -> Goal015Arithmetic.double(number) end
IO.inspect(captured_double.(3)) # 6
IO.inspect(explicit_double.(3)) # 6

# Choose fn for behavior that uses nearby lexical values; choose a named
# capture when an existing function already provides the operation.
# apply_twice is higher-order: it accepts behavior as an ordinary argument.
# This separates the two-call recipe from the arithmetic. The same idea can
# separate a traversal from its per-item operation (no traversal here).
# A closure retains a lexical environment, not a mutable cell; passing or
# calling it does not start a process. Arity must match (.() with the wrong
# argument count raises BadArityError); these examples provide no validation
# or recovery for unsuitable arguments.
