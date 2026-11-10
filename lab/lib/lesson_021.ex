defmodule Lesson021 do
  # Mix compiles lib/*.ex into reusable BEAM modules and recompiles changed
  # source. .exs files are evaluated as scripts (including mix.exs and tests),
  # rather than retained as the project's compiled library artifacts.
  # Installed contracts: Elixir 1.19.5, Enum.reduce/3 and Kernel.raise/2.

  # summarize/1 takes a list of integers and returns {sum, count}, with
  # {0, 0} for []. It is pure: no printing, processes or caller mutation.
  # Other containers are outside this lesson's supported domain.
  def summarize(numbers) when is_list(numbers) do
    # One fn can have ordered clauses: parameter patterns and an optional
    # when guard precede ->; the first matching clause supplies the result.
    Enum.reduce(numbers, {0, 0}, fn
      number, {sum, count} when is_integer(number) ->
        {sum + number, count + 1}

      _noninteger, _accumulator ->
        # raise ExceptionModule, message stops this call with that exception;
        # numeric strings AND floats violate the integer-only contract.
        raise ArgumentError, "expected an integer element"
    end)
  end

  # The accumulator summarizes the visited prefix, just as in Goal 019.
  # reduce combines sum/count in one traversal; prefer Enum.sum when only
  # a sum is required.
end
