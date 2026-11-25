# Run: elixir examples/020-pipelines.exs

# Baseline: give each intermediate list a name.
numbers = [1, 2, 3, 4]
evens = Enum.filter(numbers, fn number -> rem(number, 2) == 0 end)
squares = Enum.map(evens, fn number -> number * number end)
intermediate_total = Enum.sum(squares)
IO.inspect(evens)
IO.inspect(squares)
IO.inspect(intermediate_total)

# Same input: read nested calls from the inside out.
nested_total = Enum.sum(
  Enum.map(
    Enum.filter(numbers, fn number -> rem(number, 2) == 0 end),
    fn number -> number * number end
  )
)
IO.inspect(nested_total)

# Same input: each pipe supplies the next call’s first argument.
pipeline_total =
  numbers
  |> Enum.filter(fn number -> rem(number, 2) == 0 end)
  |> Enum.map(fn number -> number * number end)
  |> Enum.sum()

IO.inspect(pipeline_total)
IO.inspect({intermediate_total, nested_total, pipeline_total} == {20, 20, 20})

# Changed input: repeat all three forms when no even numbers survive.
odd_numbers = [1, 3]
odd_evens = Enum.filter(odd_numbers, fn number -> rem(number, 2) == 0 end)
odd_squares = Enum.map(odd_evens, fn number -> number * number end)
odd_intermediate_total = Enum.sum(odd_squares)
IO.inspect(odd_evens)
IO.inspect(odd_squares)
IO.inspect(odd_intermediate_total)

odd_nested_total = Enum.sum(
  Enum.map(
    Enum.filter(odd_numbers, fn number -> rem(number, 2) == 0 end),
    fn number -> number * number end
  )
)
IO.inspect(odd_nested_total)

odd_pipeline_total =
  odd_numbers
  |> Enum.filter(fn number -> rem(number, 2) == 0 end)
  |> Enum.map(fn number -> number * number end)
  |> Enum.sum()

IO.inspect(odd_pipeline_total)
IO.inspect({odd_intermediate_total, odd_nested_total, odd_pipeline_total} == {0, 0, 0})

# Subtraction makes the position of the piped argument observable.
defmodule PipelineArithmetic do
  def subtract(amount, deduction) do
    amount - deduction
  end
end

IO.inspect(10 |> PipelineArithmetic.subtract(3))
IO.inspect(PipelineArithmetic.subtract(10, 3))
IO.inspect(PipelineArithmetic.subtract(3, 10))
