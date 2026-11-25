# Run: elixir examples/018-enum-transform.exs

# Baseline: print the selected values, their squares, and the input.
original = [1, 2, 3, 4]
evens = Enum.filter(original, fn number -> rem(number, 2) == 0 end)
squares = Enum.map(evens, fn number -> number * number end)
IO.inspect(evens)
IO.inspect(squares)
IO.inspect(original)

# All odd: the map receives the empty filter result.
all_odd = [1, 3, 5]
odd_evens = Enum.filter(all_odd, fn number -> rem(number, 2) == 0 end)
odd_squares = Enum.map(odd_evens, fn number -> number * number end)
IO.inspect(odd_evens)
IO.inspect(odd_squares)
IO.inspect(all_odd)

# Duplicate input: each occurrence gets its own visit.
duplicates = [2, 2]
duplicate_evens = Enum.filter(duplicates, fn number -> rem(number, 2) == 0 end)
duplicate_squares = Enum.map(duplicate_evens, fn number -> number * number end)
IO.inspect(duplicate_evens)
IO.inspect(duplicate_squares)
IO.inspect(duplicates)

# Use the same callbacks on a range to compare the result with the list.
range = 1..4
range_evens = Enum.filter(range, fn number -> rem(number, 2) == 0 end)
range_squares = Enum.map(range_evens, fn number -> number * number end)
IO.inspect(range_evens)
IO.inspect(range_squares)
IO.inspect(range)
