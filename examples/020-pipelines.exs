# Run: elixir examples/020-pipelines.exs
# Optional reference links (Elixir 1.19.5):
# https://hexdocs.pm/elixir/1.19.5/Kernel.html#%7C%3E/2
# https://hexdocs.pm/elixir/1.19.5/Enum.html#filter/2
# https://hexdocs.pm/elixir/1.19.5/Enum.html#map/2
# https://hexdocs.pm/elixir/1.19.5/Enum.html#sum/1
#
# For our finite integer lists, Enum.filter returns the original elements whose
# callback is truthy (not false or nil); Enum.map returns a list of callback
# results, one per retained element, in order. Enum.sum returns their numeric
# total, or 0 for an empty list. These callbacks assume integers: rem
# requires integers, and Enum.sum raises ArithmeticError on non-numeric values.

# Baseline, form 1: explicit named intermediates expose each result.
numbers = [1, 2, 3, 4]
evens = Enum.filter(numbers, fn number -> rem(number, 2) == 0 end)
squares = Enum.map(evens, fn number -> number * number end)
intermediate_total = Enum.sum(squares)
IO.inspect(evens)              # [2, 4]
IO.inspect(squares)            # [4, 16]
IO.inspect(intermediate_total) # 20

# Form 2: nested calls do the same work; read from the innermost call out.
nested_total = Enum.sum(
  Enum.map(
    Enum.filter(numbers, fn number -> rem(number, 2) == 0 end),
    fn number -> number * number end
  )
)
IO.inspect(nested_total) # 20

# Form 3: a pipeline reads in transformation order, top to bottom.
# x |> f(a) means f(x, a), NOT f(a, x). The operator inserts the entire
# left-hand result as the FIRST argument of the right-hand call.
# Explicit call parentheses avoid ambiguity, even for Enum.sum().
# Each step below is an ordinary call rewrite:
# numbers |> Enum.filter(fn number -> rem(number, 2) == 0 end)
#   = Enum.filter(numbers, fn number -> rem(number, 2) == 0 end) -> evens
# evens |> Enum.map(fn number -> number * number end)
#   = Enum.map(evens, fn number -> number * number end) -> squares
# squares |> Enum.sum() = Enum.sum(squares) -> 20
pipeline_total =
  numbers
  |> Enum.filter(fn number -> rem(number, 2) == 0 end)
  |> Enum.map(fn number -> number * number end)
  |> Enum.sum()

IO.inspect(pipeline_total) # 20
IO.inspect({intermediate_total, nested_total, pipeline_total} == {20, 20, 20}) # true

# These Enum calls remain eager and sequential in ALL three forms:
# filter finishes constructing [2, 4] before map begins; map constructs
# [4, 16] before sum begins. Piping neither fuses these traversals nor
# eliminates the intermediate lists. It implies neither laziness nor
# concurrency; it changes how we write calls, not these functions' behavior.

# Changed input: [1, 3]. Again: intermediates, nested calls, then pipeline.
odd_numbers = [1, 3]
odd_evens = Enum.filter(odd_numbers, fn number -> rem(number, 2) == 0 end)
odd_squares = Enum.map(odd_evens, fn number -> number * number end)
odd_intermediate_total = Enum.sum(odd_squares)
IO.inspect(odd_evens)              # []
IO.inspect(odd_squares)            # []
IO.inspect(odd_intermediate_total) # 0

odd_nested_total = Enum.sum(
  Enum.map(
    Enum.filter(odd_numbers, fn number -> rem(number, 2) == 0 end),
    fn number -> number * number end
  )
)
IO.inspect(odd_nested_total) # 0

# The same first-argument rewrites apply with odd_numbers, odd_evens and
# odd_squares: filtering yields [], mapping yields [], summing yields 0.
odd_pipeline_total =
  odd_numbers
  |> Enum.filter(fn number -> rem(number, 2) == 0 end)
  |> Enum.map(fn number -> number * number end)
  |> Enum.sum()

IO.inspect(odd_pipeline_total) # 0
IO.inspect({odd_intermediate_total, odd_nested_total, odd_pipeline_total} == {0, 0, 0}) # true

# Argument position matters: subtract(amount, deduction) returns amount minus
# deduction. With numbers it is ordinary arithmetic, not a special pipe API.
defmodule PipelineArithmetic do
  def subtract(amount, deduction) do
    amount - deduction
  end
end

# 10 |> subtract(3) means subtract(10, 3) -> 7, NOT
# subtract(3, 10) -> -7. The module-qualified calls below follow that rule.
IO.inspect(10 |> PipelineArithmetic.subtract(3)) # 7
IO.inspect(PipelineArithmetic.subtract(10, 3))   # 7
IO.inspect(PipelineArithmetic.subtract(3, 10))   # -7

# Prefer a pipeline when each result naturally becomes the next first
# argument: it avoids reading deeply nested calls inside out. Keep named
# intermediates when names such as evens and squares explain an important
# domain value, when inspecting/reusing a stage, or when the desired argument
# position is awkward. A pipe is not a reason to reverse a function's meaning.
