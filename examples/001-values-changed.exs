# Changed input: only the operand 3 becomes 5 in each baseline expression.
# Run independently: elixir examples/001-values-changed.exs
# Output: 22, then 28, on separate lines. Multiplication still takes precedence
# unless grouping parentheses put addition first. See 001-values.exs for syntax.
IO.inspect(2 + 5 * 4)
IO.inspect((2 + 5) * 4)
