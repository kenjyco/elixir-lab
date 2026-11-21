# Run: elixir examples/012-functions.exs
# Optional reference links (Elixir 1.19.5):
# https://hexdocs.pm/elixir/1.19.5/Kernel.html#defmodule/2
# https://hexdocs.pm/elixir/1.19.5/Kernel.html#def/2
# https://hexdocs.pm/elixir/1.19.5/Kernel.html#defp/2
#
# defmodule groups named functions under a module name (here, Goal012Math).
# def defines a public function; do/end enclose its body. Parameters are
# local names bound to the arguments supplied by each call. A function
# returns its final expression's value, without a return keyword.
# These functions accept numbers and return their sum; they do not validate
# other inputs. Arithmetic on a non-number raises ArithmeticError.
defmodule Goal012Math do
  def add(first, second) do
    first + second
  end

  def add(first, second, third) do
    first + second + third
  end
end

# Within a module, name PLUS arity identifies a function. Arity is the
# number of arguments: Goal012Math.add/2 and Goal012Math.add/3 are distinct.
# The dot in Goal012Math.add(...) selects the module's public function.
# A .exs script can define the module and call it in the same execution.
#
# Named functions have their own lexical scope: their bodies cannot read
# the caller's local bindings. Pass needed values explicitly as arguments.
# Parameter names need not match caller names, and computing a sum does
# not mutate the caller's inputs.

# Baseline: inputs 2, 3, 4. Outputs: 5, 9, then retained inputs {2, 3, 4}.
first = 2
second = 3
third = 4
IO.inspect(Goal012Math.add(first, second))
IO.inspect(Goal012Math.add(first, second, third))
IO.inspect({first, second, third})

# Changed input: only first is rebound to -2. The same functions now return
# 1 and 5. The caller still holds {-2, 3, 4} after both calls.
first = -2
IO.inspect(Goal012Math.add(first, second))
IO.inspect(Goal012Math.add(first, second, third))
IO.inspect({first, second, third})

# Choose named functions to reuse a transformation without copying its body.
# defp instead defines a private function, callable only within its defining
# module; an external call raises UndefinedFunctionError. No helper is needed
# here. A genuinely shared internal step could justify a private helper later.
# Neither supported arity implies add/1 exists: run 012-functions-failure.exs
# separately to see that wrong-arity call raise UndefinedFunctionError.
