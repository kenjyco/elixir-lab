# From the repository root:
# (cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/021-repeatable-tests.exs)
# mix run compiles the project's lib/ modules before evaluating this script.
# Unlike the earlier standalone scripts, this script uses that compiled module;
# running it with plain elixir alone does not load the project automatically.
# The shared project supplies repeatable compilation and execution.
# Earlier lessons remain standalone.

# Baseline
IO.inspect(Lesson021.summarize([2, 4, 6])) # {12, 3}

# Empty input: the initial accumulator is also the result.
IO.inspect(Lesson021.summarize([])) # {0, 0}

# Changed input: cancellation affects the sum, not the element count.
IO.inspect(Lesson021.summarize([-2, 2])) # {0, 2}

# Invalid elements are checked with assert_raise in the tests, not rescued here.
# Assertions preserve observable contracts as implementations change; a green
# suite supports those cases, not every possible input or a claim of learning.
