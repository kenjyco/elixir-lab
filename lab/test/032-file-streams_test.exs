defmodule ElixirLab.FileByteTotalTest do
  use ExUnit.Case

  test "declared fixtures preserve exact raw bytes" do
    assert File.read!(fixture_path("six.bin")) == "abcdef"
    assert File.read!(fixture_path("empty.bin")) == <<>>
    assert File.read!(fixture_path("drinks-crlf.txt")) == "tea\r\ncoffee\r\n"
  end

  # Full collection in these tests is limited to the declared 0/6/13-byte
  # fixtures. It checks exact contents, not production memory usage or OS reads.
  test "two-byte chunks, finite prefix, and repeat enumeration" do
    path = fixture_path("six.bin")
    stream = File.stream!(path, 2, [])

    assert Enum.to_list(stream) == ["ab", "cd", "ef"]
    assert Enum.take(stream, 2) == ["ab", "cd"]
    assert Enum.take(stream, 2) == ["ab", "cd"]
    assert Enum.take(stream, 0) == []
  end

  test "four-byte chunks leave a final short chunk" do
    path = fixture_path("six.bin")
    chunks = path |> File.stream!(4, []) |> Enum.to_list()

    assert chunks == ["abcd", "ef"]
    assert Enum.map(chunks, &byte_size/1) == [4, 2]
  end

  test "empty input emits no chunks and reduces to zero" do
    path = fixture_path("empty.bin")

    assert path |> File.stream!(2, []) |> Enum.to_list() == []
    assert path |> File.stream!(:line, []) |> Enum.to_list() == []
    assert ElixirLab.FileByteTotal.byte_total(path, 2) == 0
  end

  test "full scalar reductions equal fixture byte sizes across chunk boundaries" do
    Enum.each([{"six.bin", 6}, {"empty.bin", 0}, {"drinks-crlf.txt", 13}], fn {name, expected} ->
      path = fixture_path(name)

      Enum.each([1, 2, 4, 5, 20], fn size ->
        assert ElixirLab.FileByteTotal.byte_total(path, size) == expected
        assert ElixirLab.FileByteTotal.byte_total(path, size) == byte_size(File.read!(path))
      end)
    end)
  end

  test "line mode normalizes CRLF while byte mode retains every raw byte" do
    path = fixture_path("drinks-crlf.txt")

    lines = path |> File.stream!(:line, []) |> Enum.to_list()
    assert lines == ["tea\n", "coffee\n"]
    assert Enum.reduce(lines, 0, fn line, total -> total + byte_size(line) end) == 11
    chunks = path |> File.stream!(5, []) |> Enum.to_list()
    assert chunks == ["tea\r\n", "coffe", "e\r\n"]
    assert ElixirLab.FileByteTotal.byte_total(path, 5) == 13
  end

  test "missing-file construction and take zero succeed, take one raises" do
    path = fixture_path("missing.bin")
    assert File.read(path) == {:error, :enoent}

    # Reaching take zero proves construction succeeded; no struct internals
    # or OS-specific exception text are part of this timing assertion.
    stream = File.stream!(path, 2, [])
    assert Enum.take(stream, 0) == []
    assert_raise File.Error, fn -> Enum.take(stream, 1) end
    assert_raise File.Error, fn -> ElixirLab.FileByteTotal.byte_total(path, 2) end
  end

  # __DIR__ resolves the fixture paths relative to this test source file.
  defp fixture_path(name) do
    Path.join(Path.join(__DIR__, "../examples/fixtures/032"), name)
  end
end
