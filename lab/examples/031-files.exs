# From the repository root:
# (cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/031-files.exs)
# To run without Mix from a different directory in this checkout:
# (cd examples && elixir -r ../lab/lib/lesson_031.ex ../lab/examples/031-files.exs)
#
# Declared fixtures: drinks.txt is exactly tea\ncoffee\n (11 bytes);
# empty.txt is exactly zero bytes. missing.txt is deliberately NOT created.
# Paths identify resources; the current directory is ambient process state.
# A bare relative "fixtures/031/drinks.txt" would depend on that state.
# __DIR__ anchors these paths to THIS example's source directory instead.
# The module uses its own source directory to reach the same fixture folder.
directory = Path.join(__DIR__, "fixtures/031")
drinks_path = Path.join(directory, "drinks.txt")
empty_path = Path.join(directory, "empty.txt")
missing_path = Path.join(directory, "missing.txt")

IO.puts("Baseline: existing file, exact bytes")
IO.inspect(ElixirLab.FixtureReader.read_fixture("drinks.txt"), label: "File.read result")
bytes = File.read!(drinks_path)
IO.inspect(bytes, label: "File.read! binary")
IO.inspect(byte_size(bytes), label: "stored byte count")

IO.puts("Formatting: display is not stored data")
IO.puts(bytes)
IO.inspect(bytes == "tea\ncoffee\n", label: "bytes unchanged after printing")

IO.puts("Changed: empty file is a successful read")
IO.inspect(ElixirLab.FixtureReader.read_fixture("empty.txt"), label: "File.read result")
IO.inspect(File.read!(empty_path), label: "File.read! binary")

IO.puts("Changed: deliberately missing sibling")
IO.inspect(ElixirLab.FixtureReader.read_fixture("missing.txt"), label: "File.read result")
# :enoent denotes a missing file here. Other failures, such as denied access,
# have other reasons; callers should not turn every error into "missing".
# Only this named missing-file demonstration is rescued, only for File.Error.
# Display the class rather than OS-dependent prose or absolute resource paths.
missing_exception =
  try do
    File.read!(missing_path)
  rescue
    File.Error -> {:raised, File.Error}
  end

IO.inspect(missing_exception, label: "File.read! exception")
