# From the repository root:
# (cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=dev mix run --no-start examples/ec_a01.exs)
# --no-start skips target application startup, not compilation or applications
# already running in the Mix VM.
alias ElixirCore.A01.Reader

IO.inspect({Reader.left(), Reader.right(), Reader.qualified()}, label: "baseline")

# Only scoped_right/0 aliases Right; the other function still calls Left.
IO.inspect({Reader.scoped_right(), Reader.outside_scope()}, label: "positive scope variation")

# No Elixir.Choice module is defined: alias changes source name resolution only.
IO.inspect(Code.ensure_loaded?(Elixir.Choice), label: "Choice module available?")
