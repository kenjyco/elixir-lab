# Run: elixir examples/013-clauses.exs
# Contracts (Elixir 1.19.5):
# https://hexdocs.pm/elixir/1.19.5/Kernel.html#def/2
# https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#case/2
#
# Repeated def clauses with the same name and arity define ONE function.
# describe/1 accepts an empty list, a head/tail shape, or a two-element
# tuple tagged :ok, returning :empty, {:head, head}, or {:value, value}.
# Parameter patterns match arguments and bind local names before the body
# runs. The first matching clause of that arity runs, in source order.
defmodule Goal013Shapes do
  def describe([]) do
    :empty
  end

  def describe([head | _tail]) do
    {:head, head}
  end

  def describe({:ok, value}) do
    {:value, value}
  end
end

# [] and [head | tail] do not overlap: the latter needs at least one head.
# _tail names an intentionally unused tail; it is not a type restriction.
# The tuple pattern requires exactly two elements and the literal tag :ok.
# These three patterns are disjoint, so reordering them would not change
# results. With overlapping patterns, put specific ones before broad ones:
# a plain variable parameter first would match everything and hide the rest.
# There is deliberately no such catch-all here.
#
# These are shape constraints, not inner type checks. Neither head nor value
# must be a number: {:ok, nil} would return {:value, nil}. The head/tail
# pattern even accepts an improper list; it does not validate the tail.
# Nothing here traverses the tail or validates a payload.
#
# Each printed pair is {function_result, case_result}. case tries its
# branches in order too and returns the selected branch's final expression.
# The identical results below compare both forms for every example input.

# Baseline 1: [] -> :empty in both forms.
input = []
case_result =
  case input do
    [] -> :empty
    [head | _tail] -> {:head, head}
    {:ok, value} -> {:value, value}
  end
IO.inspect({Goal013Shapes.describe(input), case_result})

# Baseline 2: [10, 20] -> {:head, 10}; the ignored tail is [20].
input = [10, 20]
case_result =
  case input do
    [] -> :empty
    [head | _tail] -> {:head, head}
    {:ok, value} -> {:value, value}
  end
IO.inspect({Goal013Shapes.describe(input), case_result})

# Baseline 3: {:ok, 12} -> {:value, 12}.
input = {:ok, 12}
case_result =
  case input do
    [] -> :empty
    [head | _tail] -> {:head, head}
    {:ok, value} -> {:value, value}
  end
IO.inspect({Goal013Shapes.describe(input), case_result})

# Changed input: [20] -> {:head, 20}; its tail is [], not [20].
input = [20]
case_result =
  case input do
    [] -> :empty
    [head | _tail] -> {:head, head}
    {:ok, value} -> {:value, value}
  end
IO.inspect({Goal013Shapes.describe(input), case_result})

# Choose function clauses to expose supported argument shapes at a reusable
# function boundary; use case for the same decision inside an expression.
# A requirement to validate inner types would need more than these patterns.
# Unsupported shapes raise FunctionClauseError at describe/1 (see the
# independent failure companion); an unmatched case raises CaseClauseError.
# A wrong arity instead names a different, undefined function and raises
# UndefinedFunctionError, as in Goal 012.
