# Run in a fresh VM from the repository root:
# elixir extensions/core/fixtures/ec_a01/alias-removed.exs
# This intentionally failing fixture stays outside Mix's lib/test discovery.
defmodule ElixirCore.A01.AliasRemovedFixture.Left do
  def value, do: :left
end

defmodule ElixirCore.A01.AliasRemovedFixture.Reader do
  def left do
    # Without alias ElixirCore.A01.AliasRemovedFixture.Left, as: Choice,
    # this spelling refers to Elixir.Choice, not the Left module above.
    Choice.value()
  end
end

IO.puts("module definitions completed; invoking missing Choice.value/0")
# A compiler warning about the call and its runtime exception are separate stages.
ElixirCore.A01.AliasRemovedFixture.Reader.left()
