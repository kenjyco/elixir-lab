# From the repository root:
# (cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/030-streams.exs)
# mix run loads the compiled Lesson030 module; no earlier script is needed.

numbers = [1, 2, 3, 4]

IO.puts("Baseline: eager map, then take two")
# The pipe inserts the mapped list as Enum.take's first argument. It does
# not make Enum.map lazy: all four double markers appear before the result.
eager_prefix = numbers |> Lesson030.eager_double() |> Enum.take(2)
IO.inspect(eager_prefix, label: "eager result") # [2, 4]

IO.puts("Baseline: construct lazy map")
stream = Lesson030.lazy_double(numbers)
IO.puts("Construction finished: no double markers")

IO.puts("Consume lazy map: take two")
# Enum.take(enumerable, positive_count) returns a list of at most that many
# leading values. Here it drives only two mapped callbacks: double 1, then 2.
IO.inspect(Enum.take(stream, 2), label: "lazy result") # [2, 4]

IO.puts("Changed: take zero from the same stream")
# take(..., 0) returns [] without traversing, so no double markers appear.
IO.inspect(Enum.take(stream, 0), label: "zero result") # []

IO.puts("Repeat: take two from the same stream again")
# This list-backed stream is a reusable recipe, NOT cached results or a
# cursor advanced by the previous take. It repeats double 1 and double 2.
IO.inspect(Enum.take(stream, 2), label: "repeated result") # [2, 4]

IO.puts("Changed: infinite increasing source, bounded take three")
# Stream.iterate(start, next_fun) emits start, then repeatedly applies the
# one-argument function to the previous value. There is no end here, so keep
# an explicit finite consumer attached. Never collect the whole source.
# Negative take counts need the end and are not suitable for this source.
increasing_prefix =
  Stream.iterate(1, fn number -> number + 1 end)
  |> Enum.take(3)

IO.inspect(increasing_prefix, label: "increasing result") # [1, 2, 3]

# Delayed work is not automatic speed, caching or parallelism. Nor does it
# guarantee every downstream operation uses bounded memory. Enum is simpler
# when all of a small input is needed; here laziness avoids unused doubling.
