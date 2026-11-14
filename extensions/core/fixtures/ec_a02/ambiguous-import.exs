# Run in a fresh VM from the repository root:
# elixir extensions/core/fixtures/ec_a02/ambiguous-import.exs
# Intentionally invalid; kept outside normal Mix lib/test discovery.
defmodule ElixirCore.A02.AmbiguousImportFixture do
  def reverse do
    import Enum, only: [reverse: 1]
    import String, only: [reverse: 1]

    # Merely declaring both imports is not the rejection: this use is ambiguous.
    reverse([1, 2])
  end
end
