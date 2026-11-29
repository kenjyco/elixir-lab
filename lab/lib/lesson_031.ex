defmodule ElixirLab.FixtureReader do
  # Read a named, declared lesson fixture, preserving the result from File.read:
  # {:ok, exact_bytes} or {:error, reason}. This is a small resource reader,
  # not a general path validator; callers here supply only fixed fixture names.
  def read_fixture(name) do
    directory = Path.join(__DIR__, "../examples/fixtures/031")
    File.read(Path.join(directory, name))
  end
end
