# From the repository root:
# (cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/025-parse-results.exs)

# Each pair shows the native parser result followed by the whole-input policy.
IO.inspect({Integer.parse("42"), ElixirLab.WholeIntegerParser.parse_integer("42")})

# Changed input: the library recognizes a prefix and leaves its unit.
IO.inspect({Integer.parse("42kg"), ElixirLab.WholeIntegerParser.parse_integer("42kg")})

IO.inspect({Integer.parse("tea"), ElixirLab.WholeIntegerParser.parse_integer("tea")})
IO.inspect({Integer.parse(""), ElixirLab.WholeIntegerParser.parse_integer("")})

# Compare leading and trailing spaces without trimming either.
IO.inspect({Integer.parse(" 42"), ElixirLab.WholeIntegerParser.parse_integer(" 42")})
IO.inspect({Integer.parse("42 "), ElixirLab.WholeIntegerParser.parse_integer("42 ")})

IO.inspect(Float.parse("3.5kg"))
