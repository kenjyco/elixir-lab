# Run: elixir examples/007-matching.exs
# Optional reference links (Elixir 1.19.5):
# https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#=/2
# https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#%5E/1
# https://hexdocs.pm/elixir/1.19.5/Kernel.html#==/2
#
# = evaluates the right expression first, then matches its value against the
# left pattern. A pattern can bind names and enforce structure and literals.
# Here {:ok, value} requires a two-element tuple with :ok first, then binds
# value to its payload. Destructuring names the parts without numeric indices.
# Baseline output: 12.
{:ok, value} = {:ok, 12}
IO.inspect(value)

# In expression position [head | tail] constructs a list; in pattern position
# it splits a nonempty list into its first element and remaining tail.
# [] cannot match this pattern. Outputs: 10, then [20, 30].
[head | tail] = [10, 20, 30]
IO.inspect(head)
IO.inspect(tail)

# _ ignores a part and introduces no readable binding: trying to read _ is
# invalid. The tuple must have two elements; tag binds its first value.
# Output: :ok.
{tag, _} = {:ok, 12}
IO.inspect(tag)

# Repeating a variable within one pattern requires consistent values in those
# positions. {4, 5} would fail this pattern; {4, 4} binds same to 4. Output: 4.
{same, same} = {4, 4}
IO.inspect(same)

# ^ uses an already-bound value rather than allowing rebinding. Pinning is
# useful when incoming data must agree with a value we already have.
# On success = returns the right-side value, not a boolean. Output: 12.
expected = 12
IO.inspect(^expected = value)

# == asks an equality question and returns true or false, without binding.
# Unlike matching, it considers integer/float equivalents equal (12 == 12.0).
# Outputs: true, false. A failed = instead raises MatchError here; see the
# independent pin-failure and shape-failure companions (no recovery yet).
IO.inspect(value == 12)
IO.inspect(value == 13)

# Changed input, unpinned: the right side uses the current value (12) to make
# 13, then the left variable rebinds. saved still holds 12; no value mutated.
# Outputs: 12, then 13. Pin value instead if rebinding must not be allowed.
saved = value
value = value + 1
IO.inspect(saved)
IO.inspect(value)

# Choose matching to extract parts while requiring a known shape or value.
# Choose == for a boolean equality question, not binding or destructuring.
# A direct match is appropriate when a mismatch should stop this script;
# data with several expected shapes would need later branching facilities.
