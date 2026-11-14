# From the repository root:
# (cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=dev mix run --no-start examples/ec_a02.exs)
# --no-start suppresses target application startup, not compilation or the
# applications already running in the Mix VM. No application callback is needed.
alias ElixirCore.A02
alias ElixirCore.A02.{Guard, QualifiedControl}

# The selective import is inside imported_reverse/1, in a separate lexical
# scope from the qualified call. Both are ordinary calls to Enum.reverse/1.
IO.inspect(A02.qualified_reverse([1, 2]), label: "qualified baseline")
IO.inspect(A02.imported_reverse([1, 2]), label: "imported baseline")
IO.inspect(A02.qualified_reverse([3, 1, 2]), label: "qualified changed list")
IO.inspect(A02.imported_reverse([3, 1, 2]), label: "imported changed list")

# The separate Guard module requires Integer. is_even/1 is expanded by the
# compiler into a guard, not called as a runtime callback.
IO.inspect({Guard.classify(4), Guard.classify(3)}, label: "guard baseline")
IO.inspect({Guard.classify(0), Guard.classify(-3)}, label: "guard changed values")

# Both reverse/1 names are imported here, but the call explicitly chooses Enum.
# Unused-import warnings do not mean rejection; using the ambiguous unqualified
# call does. Run each intentionally invalid fixture separately in a fresh VM:
# elixir extensions/core/fixtures/ec_a02/missing-require.exs
# elixir extensions/core/fixtures/ec_a02/ambiguous-import.exs
IO.inspect(QualifiedControl.reverse([1, 2]), label: "qualified competing-import control")
