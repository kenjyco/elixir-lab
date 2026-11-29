# From the repository root:
# (cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/030-streams.exs)
# mix run loads the compiled ElixirLab.TraversalMarkers module; no earlier script is needed.

numbers = [1, 2, 3, 4]

IO.puts("Baseline: eager map, then take two")
eager_prefix = numbers |> ElixirLab.TraversalMarkers.eager_double() |> Enum.take(2)
IO.inspect(eager_prefix, label: "eager result")

IO.puts("Baseline: construct lazy map")
stream = ElixirLab.TraversalMarkers.lazy_double(numbers)
IO.puts("Construction finished: no double markers")

IO.puts("Consume lazy map: take two")
IO.inspect(Enum.take(stream, 2), label: "lazy result")

IO.puts("Changed: take zero from the same stream")
IO.inspect(Enum.take(stream, 0), label: "zero result")

IO.puts("Repeat: take two from the same stream again")
IO.inspect(Enum.take(stream, 2), label: "repeated result")

IO.puts("Changed: infinite increasing source, bounded take three")
# This increasing source has no end. Keep the finite consumer attached.
# Negative take counts need the end and are not suitable for this source.
increasing_prefix =
  Stream.iterate(1, fn number -> number + 1 end)
  |> Enum.take(3)

IO.inspect(increasing_prefix, label: "increasing result")
