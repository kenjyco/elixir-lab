defmodule ElixirLab.IntegerSummary do
  # Summarize a proper list of integers. Reject a bad element at the visit.
  def summarize(numbers) when is_list(numbers) do
    Enum.reduce(numbers, {0, 0}, fn
      number, {sum, count} when is_integer(number) ->
        {sum + number, count + 1}

      _noninteger, _accumulator ->
        raise ArgumentError, "expected an integer element"
    end)
  end
end
