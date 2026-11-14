# Run in a fresh VM from the repository root:
# elixir extensions/core/fixtures/ec_a02/missing-require.exs
# Intentionally invalid; kept outside normal Mix lib/test discovery.
defmodule ElixirCore.A02.MissingRequireFixture do
  # Same guard and fallback as the positive Guard module, but no require Integer.
  # Without macro expansion, this remote call is not allowed in guard context.
  def classify(n) when Integer.is_even(n), do: :even
  def classify(_n), do: :other
end
