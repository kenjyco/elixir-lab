defmodule Lesson031 do
  # Read a named, declared lesson fixture, preserving the result from File.read:
  # {:ok, exact_bytes} or {:error, reason}. This is a small resource reader,
  # not a general path validator; callers here supply only fixed fixture names.
  # __DIR__ is the absolute directory of THIS source file, not the caller's
  # current working directory. Path.join joins path components into a binary;
  # it neither opens a file nor verifies that the resource exists.
  def read_fixture(name) do
    directory = Path.join(__DIR__, "../examples/fixtures/031")
    File.read(Path.join(directory, name))
  end

  # File.read eagerly reads the ENTIRE file into memory as one binary. Prefer
  # this simple contract for tiny inputs; large inputs can require bounded
  # reads instead (a later lesson). Reading does not split or normalize lines,
  # validate UTF-8, or interpret bytes as characters.
  # Optional reference links (Elixir 1.19.5):
  # https://hexdocs.pm/elixir/1.19.5/File.html#read/1
  # https://hexdocs.pm/elixir/1.19.5/Path.html#join/2
  # https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#__DIR__/0
end
