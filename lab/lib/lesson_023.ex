defmodule ElixirLab.KeywordLimit do
  # First :limit wins; counts and limits are assumed to be nonnegative integers.
  def within_limit?(count, options) do
    count <= Keyword.get(options, :limit, 2)
  end
end
