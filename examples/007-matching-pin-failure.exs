# Run separately: elixir examples/007-matching-pin-failure.exs
# Intentional failure: keep the pin and change the incoming value.
value = 12
^value = 13
