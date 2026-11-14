defmodule ElixirCore.A01.Left do
  def value, do: :left
end

defmodule ElixirCore.A01.Right do
  def value, do: :right
end

defmodule ElixirCore.A01.Reader do
  # Each alias is a lexical spelling for an existing module, not a new module.
  # An alias inside one function does not change another function's scope.
  def left do
    alias ElixirCore.A01.Left, as: Choice
    Choice.value()
  end

  def right do
    alias ElixirCore.A01.Right, as: Choice
    Choice.value()
  end

  def qualified do
    Elixir.ElixirCore.A01.Left.value()
  end

  # Separate positive variation: only the first of these functions has an alias.
  def scoped_right do
    alias ElixirCore.A01.Right, as: Choice
    Choice.value()
  end

  def outside_scope do
    Elixir.ElixirCore.A01.Left.value()
  end
end
