numerator = 7
denominator = 2
fraction = numerator / denominator
quotient = div(numerator, denominator)
remainder = rem(numerator, denominator)
IO.inspect(fraction)
IO.inspect(quotient)
IO.inspect(remainder)

IO.inspect(is_integer(fraction))
IO.inspect(is_float(fraction))
IO.inspect(is_integer(quotient))
IO.inspect(is_float(quotient))
IO.inspect(is_integer(remainder))
IO.inspect(is_float(remainder))

# Keep the same denominator for the second division.
numerator = 8
fraction = numerator / denominator
quotient = div(numerator, denominator)
remainder = rem(numerator, denominator)
IO.inspect(fraction)
IO.inspect(quotient)
IO.inspect(remainder)

IO.inspect(is_integer(fraction))
IO.inspect(is_float(fraction))
IO.inspect(is_integer(quotient))
IO.inspect(is_float(quotient))
IO.inspect(is_integer(remainder))
IO.inspect(is_float(remainder))

IO.inspect(1 == 1.0)
IO.inspect(1 === 1.0)
IO.inspect(1 < 1.5)

IO.inspect(0.1 + 0.2 == 0.3)
