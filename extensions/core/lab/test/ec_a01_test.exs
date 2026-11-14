defmodule ElixirCore.A01Test do
  use ExUnit.Case, async: true

  alias ElixirCore.A01.{Left, Reader, Right}

  test "the two target modules return independent literal values" do
    assert Left.value() == :left
    assert Right.value() == :right
  end

  test "distinct local aliases and the qualified control retain their meanings" do
    assert Reader.left() == :left
    assert Reader.right() == :right
    assert Reader.qualified() == :left
    assert {Reader.left(), Reader.right(), Reader.qualified()} == {:left, :right, :left}
  end

  test "a function-local alias does not change a separate qualified scope" do
    assert Reader.scoped_right() == :right
    assert Reader.outside_scope() == :left
    assert {Reader.scoped_right(), Reader.outside_scope()} == {:right, :left}
  end

  test "Choice is not an additional module" do
    refute Code.ensure_loaded?(Elixir.Choice)
    refute Elixir.Choice in Application.spec(:elixir_core, :modules)
  end
end
