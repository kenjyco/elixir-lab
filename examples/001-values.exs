# Elixir is an expression-oriented functional language on the BEAM virtual machine.
# An expression evaluates to a value. Here 2, 3 and 4 are integer literals;
# + adds and * multiplies. Multiplication takes precedence over addition.
#
# In IO.inspect(2 + 3 * 4), IO names the module and inspect is the function.
# Elixir evaluates the arithmetic first. The call receives 14, prints it,
# and returns 14. Grouping the addition in the second call makes the result
# 20, so that call prints and returns 20. The display is for inspection.
# Choose a serialization format when you need to store the value.
#
# Run: elixir examples/001-values.exs
# Baseline output: 14, then 20, on separate lines.
IO.inspect(2 + 3 * 4)
# These inner parentheses group the addition, so it happens before multiplication;
# the outer parentheses still delimit the function call's one argument.
IO.inspect((2 + 3) * 4)
#
# Scripts evaluate expressions in source order but need explicit output calls
# to display their values. IEx displays returned values automatically instead.
# Run iex, enter these bare expressions at its prompt (one per line):
#   2 + 3 * 4
#   (2 + 3) * 4
# IEx displays 14 and 20. Exit by pressing Ctrl-C twice.
# IO.inspect in IEx also returns its argument, so IEx displays that value after
# the inspection output; this is not a second evaluation of the arithmetic.
