# Elixir is an expression-oriented functional language on the BEAM virtual machine.
# An expression evaluates to a value. Here 2, 3 and 4 are integer literals;
# + adds and * multiplies. Multiplication takes precedence over addition.
#
# In IO.inspect(2 + 3 * 4), IO names the module, the dot selects its inspect
# function, and the call parentheses enclose one argument: the value of
# 2 + 3 * 4. IO.inspect/1 in documentation means inspect takes one argument
# (arity one). It prints a representation to standard output, then returns
# that same argument unchanged. Choose it to observe/debug values, not as a
# stable data serialization format; persistent data needs a suitable format.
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
