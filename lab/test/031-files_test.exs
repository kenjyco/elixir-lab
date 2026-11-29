defmodule ElixirLab.FixtureReaderTest do
  use ExUnit.Case

  test "existing fixture returns exact bytes through ordinary and raising reads" do
    path = Path.join(__DIR__, "../examples/fixtures/031/drinks.txt")
    expected = <<116, 101, 97, 10, 99, 111, 102, 102, 101, 101, 10>>

    assert expected == "tea\ncoffee\n"
    assert File.read(path) == {:ok, expected}
    assert ElixirLab.FixtureReader.read_fixture("drinks.txt") == {:ok, expected}
    assert File.read!(path) == expected
    assert byte_size(File.read!(path)) == 11
  end

  test "empty fixture is a successful empty binary, not a missing file" do
    path = Path.join(__DIR__, "../examples/fixtures/031/empty.txt")

    assert File.read(path) == {:ok, ""}
    assert ElixirLab.FixtureReader.read_fixture("empty.txt") == {:ok, ""}
    assert File.read!(path) == ""
    assert byte_size(File.read!(path)) == 0
  end

  test "deliberately absent sibling returns enoent or raises File.Error" do
    path = Path.join(__DIR__, "../examples/fixtures/031/missing.txt")

    assert File.read(path) == {:error, :enoent}
    assert ElixirLab.FixtureReader.read_fixture("missing.txt") == {:error, :enoent}
    # Check the exception class, not OS-specific prose or an absolute path.
    assert_raise File.Error, fn -> File.read!(path) end
  end
end
