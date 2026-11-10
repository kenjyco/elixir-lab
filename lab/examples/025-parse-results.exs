# From the repository root:
# (cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/025-parse-results.exs)
# Each pair below is {underlying_result, public_result}. Library return
# shapes differ: inspect the documented contract before matching a result.

# Baseline: a complete integer.
IO.inspect({Integer.parse("42"), Lesson025.parse_integer("42")})
# {{42, ""}, {:ok, 42}}

# Changed: a useful numeric prefix, but not a whole integer input.
IO.inspect({Integer.parse("42kg"), Lesson025.parse_integer("42kg")})
# {{42, "kg"}, {:error, :trailing_input}}

# Changed: no numeric prefix, including empty input.
IO.inspect({Integer.parse("tea"), Lesson025.parse_integer("tea")})
IO.inspect({Integer.parse(""), Lesson025.parse_integer("")})
# Both: {:error, {:error, :no_number}}

# Boundary: no implicit trimming. A leading space prevents a numeric
# prefix; a trailing space remains after the parsed number.
IO.inspect({Integer.parse(" 42"), Lesson025.parse_integer(" 42")})
IO.inspect({Integer.parse("42 "), Lesson025.parse_integer("42 ")})
# {:error, {:error, :no_number}}; {{42, " "}, {:error, :trailing_input}}

# Float.parse/1 likewise returns {float, remainder} or :error. It is useful
# for decimal prefixes; this observation does not add a float wrapper.
# It can also return :error for out-of-range floats, even well-formed text.
# https://hexdocs.pm/elixir/1.19.5/Float.html#parse/1
IO.inspect(Float.parse("3.5kg")) # {3.5, "kg"}
