defmodule ElixirLab.TraversalMarkers do
  # These helpers take finite integer lists. The marker is deliberate IO so
  # traversal is visible; the doubling callback assumes numeric elements.

  def eager_double(numbers) do
    Enum.map(numbers, fn number -> marked_double(number) end)
  end

  def lazy_double(numbers) do
    Stream.map(numbers, fn number -> marked_double(number) end)
  end

  defp marked_double(number) do
    IO.inspect(number, label: "double")
    number * 2
  end
end
