# Run: elixir examples/003-numbers.exs
# Integer and Float guides (Elixir 1.19.5):
# https://hexdocs.pm/elixir/1.19.5/Integer.html
# https://hexdocs.pm/elixir/1.19.5/Float.html
# Operator/function contracts: https://hexdocs.pm/elixir/1.19.5/Kernel.html
#
# A literal with a decimal point, such as 1.0 or 0.1, is a float, not an
# integer. Floats use finite binary floating-point representation; most decimal
# fractions are approximations. Integers support exact whole-number arithmetic.
#
# Kernel is available automatically: div(a, b) means Kernel.div(a, b) here;
# rem, is_integer and is_float are also unqualified Kernel functions. /, +
# and the comparison operators below come from Kernel too. /2 in documentation
# means two arguments, not division; / itself is the division operator.
#
# Contracts: / takes two numbers and always returns a float, even for an exact
# whole-number quotient. div takes two integers and returns an integer quotient
# truncated toward zero. rem takes two integers and returns the remainder of
# that truncated division (zero or the same sign as the numerator).
# Choose / for fractional results; choose div and rem for exact whole-number
# quotient/remainder work. A fractional requirement would justify switching to /.
# Division by zero raises ArithmeticError for all three operations. div and
# rem also raise ArithmeticError for noninteger arguments, even 2.0. Arithmetic
# requires numbers, not arbitrary values. These valid cases keep the run normal;
# no exception-handling syntax is needed here.
#
# Baseline: numerator 7, denominator 2. First print 3.5, 3, 1.
numerator = 7
denominator = 2
fraction = numerator / denominator
quotient = div(numerator, denominator)
remainder = rem(numerator, denominator)
IO.inspect(fraction)
IO.inspect(quotient)
IO.inspect(remainder)

# Each predicate accepts any value and returns true or false, without converting
# it. Check both predicates for each result: false, true, true, false, true, false.
IO.inspect(is_integer(fraction))
IO.inspect(is_float(fraction))
IO.inspect(is_integer(quotient))
IO.inspect(is_float(quotient))
IO.inspect(is_integer(remainder))
IO.inspect(is_float(remainder))

# Changed input: only the numerator becomes 8. Print 4.0, 4, 0.
# Rebinding these names does not change the values already printed.
numerator = 8
fraction = numerator / denominator
quotient = div(numerator, denominator)
remainder = rem(numerator, denominator)
IO.inspect(fraction)
IO.inspect(quotient)
IO.inspect(remainder)

# Even a whole-number result from / is a float. The predicate outputs remain
# false, true, true, false, true, false, as in the baseline.
IO.inspect(is_integer(fraction))
IO.inspect(is_float(fraction))
IO.inspect(is_integer(quotient))
IO.inspect(is_float(quotient))
IO.inspect(is_integer(remainder))
IO.inspect(is_float(remainder))

# Comparisons produce the boolean values true or false (their relationship to
# atoms comes next lesson). == compares numeric value across integer/float
# types; === requires the same value AND type. < asks whether the left number
# is smaller. These operators accept other values too, but here compare numbers.
# Choose == for numeric equality, === when the type distinction matters, and
# < for ordering. Outputs: true, false, true.
IO.inspect(1 == 1.0)
IO.inspect(1 === 1.0)
IO.inspect(1 < 1.5)

# Floating equality counterexample: false. Binary approximations and rounding
# in arithmetic make 0.1 + 0.2 differ from the float represented by 0.3.
# Neither == nor === provides a tolerance for approximations. Rounded display
# is not evidence of exact equality; this comparison checks the actual values.
# When exact whole-number results are required, prefer integer arithmetic;
# approximate measurements may instead require an explicitly chosen tolerance.
IO.inspect(0.1 + 0.2 == 0.3)
