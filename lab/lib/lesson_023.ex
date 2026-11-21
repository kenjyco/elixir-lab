defmodule Lesson023 do
  # A small option consumer: count and :limit are nonnegative integers here.
  # options is an ordinary atom-key tuple list, not a special argument type.
  # Return whether count fits the supplied limit (2 when :limit is absent).
  # Keyword.get(options, :limit, 2) uses the first :limit if the key repeats.
  # This function does not validate option values or reject unknown keys.
  def within_limit?(count, options) do
    count <= Keyword.get(options, :limit, 2)
  end
end
