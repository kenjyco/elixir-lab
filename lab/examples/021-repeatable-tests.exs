# From the repository root:
# (cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/021-repeatable-tests.exs)

# Baseline: inspect the tuple returned by the compiled module.
IO.inspect(ElixirLab.IntegerSummary.summarize([2, 4, 6]))

IO.inspect(ElixirLab.IntegerSummary.summarize([]))

# Cancellation separates the sum from the number of visits.
IO.inspect(ElixirLab.IntegerSummary.summarize([-2, 2]))
