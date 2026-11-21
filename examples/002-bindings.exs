# Run: elixir examples/002-bindings.exs
# Baseline output: 3, then 4, on separate lines.
# Variable names associate with immutable values. The = match operator matches
# the value on the right against the pattern on the left; here a variable
# pattern binds a name to that value.
count = 3
saved = count

# Evaluate the right side before the left pattern binds: count + 1 uses the
# current count (3), producing 4, then count is rebound to 4. Rebinding is useful
# for naming a next calculation's result; it does not mutate the earlier value.
# saved retains its earlier value, 3, and the literal 3 remains 3.
count = count + 1

# IO.inspect(saved) prints and returns 3. IO.inspect(count) prints and returns 4.
IO.inspect(saved)
IO.inspect(count)
