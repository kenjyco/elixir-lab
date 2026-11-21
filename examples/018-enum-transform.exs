# Run: elixir examples/018-enum-transform.exs
# Optional reference links (Elixir 1.19.5):
# https://hexdocs.pm/elixir/1.19.5/Enum.html#filter/2
# https://hexdocs.pm/elixir/1.19.5/Enum.html#map/2
# https://hexdocs.pm/elixir/1.19.5/Kernel.html#rem/2
# https://hexdocs.pm/elixir/1.19.5/Range.html
#
# An enumerable is a collection Enum knows how to traverse. Lists and ranges
# both qualify; we need no custom traversal implementation to use them.
# Enum supplies traversal; each long-form fn supplies one-argument behavior.
# Enum.filter keeps the ORIGINAL elements whose callback returns a truthy value:
# only false and nil reject an element (even 0 is truthy). Our comparison
# returns true or false, deciding whether to keep, not what value to store.
# Enum.map instead returns a list of the callback's transformed values, one per
# input element. For these lists and the ascending range, both operations
# preserve enumeration order and duplicates; neither sorts nor deduplicates.
#
# Here inputs contain integers. rem(number, 2) returns the integer remainder;
# == 0 recognizes even integers. rem requires two integers and a nonzero
# divisor; a noninteger argument or zero divisor raises ArithmeticError.
# Squaring uses number * number; these callbacks are not input validators.

# Baseline: select even integers, THEN square only the selected values.
original = [1, 2, 3, 4]
evens = Enum.filter(original, fn number -> rem(number, 2) == 0 end)
# Eager construction: filter visits 1, 2, 3, 4 and finishes constructing
# [2, 4] before this subsequent map call begins. map then visits 2, 4.
# The calls do not interleave callbacks or defer work until IO.inspect.
squares = Enum.map(evens, fn number -> number * number end)
IO.inspect(evens)    # [2, 4]
IO.inspect(squares)  # [4, 16]
IO.inspect(original) # [1, 2, 3, 4], retained unchanged

# Changed: all odd. No elements survive, so map has no callback calls.
all_odd = [1, 3, 5]
odd_evens = Enum.filter(all_odd, fn number -> rem(number, 2) == 0 end)
odd_squares = Enum.map(odd_evens, fn number -> number * number end)
IO.inspect(odd_evens)   # []
IO.inspect(odd_squares) # []
IO.inspect(all_odd)     # [1, 3, 5], retained unchanged

# Changed: duplicates survive filtering and each gets its own mapped result.
duplicates = [2, 2]
duplicate_evens = Enum.filter(duplicates, fn number -> rem(number, 2) == 0 end)
duplicate_squares = Enum.map(duplicate_evens, fn number -> number * number end)
IO.inspect(duplicate_evens)   # [2, 2]
IO.inspect(duplicate_squares) # [4, 4]
IO.inspect(duplicates)        # [2, 2], retained unchanged

# Changed: 1..4 is a finite inclusive integer range, stepping by 1 here:
# its enumeration visits 1, 2, 3, 4, including BOTH endpoints. The range
# describes the sequence without being a list; filter and map RETURN lists.
range = 1..4
range_evens = Enum.filter(range, fn number -> rem(number, 2) == 0 end)
range_squares = Enum.map(range_evens, fn number -> number * number end)
IO.inspect(range_evens)   # [2, 4]
IO.inspect(range_squares) # [4, 16]
IO.inspect(range)         # 1..4, retained unchanged

# Prefer standard Enum for ordinary selection and transformation: intent is
# direct, without recursive clauses, an accumulator or an order-restoring
# reverse. Custom traversal/stopping rules could justify explicit recursion;
# none are needed here. These eager calls construct intermediate/final lists,
# so this example is limited to small finite inputs, not a bounded-memory
# recipe for arbitrarily large collections. No speed advantage is claimed.
