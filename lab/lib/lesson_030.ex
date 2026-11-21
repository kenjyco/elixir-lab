defmodule Lesson030 do
  # Optional reference links (Elixir 1.19.5):
  # https://hexdocs.pm/elixir/1.19.5/Enum.html#map/2
  # https://hexdocs.pm/elixir/1.19.5/Stream.html#map/2
  # These helpers take finite integer lists. The marker is deliberate IO so
  # traversal is visible; the doubling callback assumes numeric elements.

  # Enum.map calls the function for every element now and returns a list
  # of transformed values in order. A later take cannot undo this work.
  def eager_double(numbers) do
    Enum.map(numbers, fn number -> marked_double(number) end)
  end

  # Stream.map returns a lazy enumerable: a recipe, not a result list.
  # Construction calls no doubling callbacks. A consumer drives the work.
  def lazy_double(numbers) do
    Stream.map(numbers, fn number -> marked_double(number) end)
  end

  defp marked_double(number) do
    IO.inspect(number, label: "double")
    number * 2
  end

  # Laziness delays work and can skip unused transformations. It does not
  # automatically make code faster, cache results, run in parallel or bound
  # every downstream buffer. This finite list still exists in memory.
  # Prefer Enum when all of a small input is needed; a stream earns its place
  # here because we only need a prefix of the transformed input.
end
