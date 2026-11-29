# Run: elixir examples/013-clauses.exs
defmodule ShapeDispatch do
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

# Each pair compares the function with a case on the same input.
# Empty list.
input = []
case_result =
  case input do
    [] -> :empty
    [head | _tail] -> {:head, head}
    {:ok, value} -> {:value, value}
  end
IO.inspect({ShapeDispatch.describe(input), case_result})

# Nonempty list with another element in its tail.
input = [10, 20]
case_result =
  case input do
    [] -> :empty
    [head | _tail] -> {:head, head}
    {:ok, value} -> {:value, value}
  end
IO.inspect({ShapeDispatch.describe(input), case_result})

# Tagged tuple with a payload.
input = {:ok, 12}
case_result =
  case input do
    [] -> :empty
    [head | _tail] -> {:head, head}
    {:ok, value} -> {:value, value}
  end
IO.inspect({ShapeDispatch.describe(input), case_result})

# Changed list: the singleton still has a head, but its tail is empty.
input = [20]
case_result =
  case input do
    [] -> :empty
    [head | _tail] -> {:head, head}
    {:ok, value} -> {:value, value}
  end
IO.inspect({ShapeDispatch.describe(input), case_result})
