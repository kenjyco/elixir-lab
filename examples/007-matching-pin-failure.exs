# Run separately: elixir examples/007-matching-pin-failure.exs
# ^value requires the already-bound 12; it cannot match 13. This actual
# mismatch raises MatchError, unrescued, and the process exits nonzero.
# Without the pin, value = 13 would rebind value instead (see main lesson).
value = 12
^value = 13
