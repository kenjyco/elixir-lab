# Run: elixir examples/004-atoms.exs
# Optional reference links (Elixir 1.19.5):
# https://hexdocs.pm/elixir/1.19.5/Atom.html
# https://hexdocs.pm/elixir/1.19.5/Kernel.html
#
# A leading colon writes an atom literal: :ready names a symbolic state, not
# text. Double quotes write a string literal: "ready" is binary text. Choose
# atoms for a fixed vocabulary of states; choose strings for arbitrary text.
# Atoms are not garbage-collected and their table is limited: never create
# atoms from arbitrary incoming strings. This script uses only literal atoms.
# true, false and nil are special atom literals that need no leading colon.
# true and false are booleans; nil conventionally represents an absent value.
#
# Baseline predicates: Kernel's is_atom and is_binary accept any value and
# return a boolean without converting it. Strings are binaries, but not every
# binary is text (binary details come later). Outputs: true four times, then
# false, true, false, false. Use predicates to check types, not to convert them.
IO.inspect(is_atom(:ready))
IO.inspect(is_atom(true))
IO.inspect(is_atom(false))
IO.inspect(is_atom(nil))
IO.inspect(is_atom("ready"))
IO.inspect(is_binary("ready"))
IO.inspect(is_binary(:ready))
IO.inspect(:ready == "ready")

# if accepts any condition; only nil and false are falsey. do starts the
# truthy branch, else starts the falsey branch, and end closes the block.
# Only the selected branch runs. if returns its last expression's value,
# which we bind outside the block and print. Without else, a falsey condition
# returns nil. Choose if for a simple truthiness-based choice, not a type test.
# Baseline nil selects else and returns :not_ready.
condition = nil
selected =
  if condition do
    :ready
  else
    :not_ready
  end

IO.inspect(selected)

# Other falsey input: false also returns :not_ready.
condition = false
selected =
  if condition do
    :ready
  else
    :not_ready
  end

IO.inspect(selected)

# Changed input: 0 is truthy, unlike in some languages. Returns :ready.
condition = 0
selected =
  if condition do
    :ready
  else
    :not_ready
  end

IO.inspect(selected)

# Changed input: even the empty string is truthy. Returns :ready.
condition = ""
selected =
  if condition do
    :ready
  else
    :not_ready
  end

IO.inspect(selected)

# Kernel's ! accepts any value and always returns a boolean: true for nil or
# false, false otherwise. Use it to negate truthiness, not to test emptiness.
# Outputs: true, true, false, false.
IO.inspect(!nil)
IO.inspect(!false)
IO.inspect(!0)
IO.inspect(!"")

# && accepts any left value: if falsey it returns that value without evaluating
# the right expression; otherwise it evaluates and returns the right value.
# and also short-circuits, but requires a BOOLEAN LEFT operand or raises
# BadBooleanError. Its right operand/result need not be boolean: false on the
# left returns false; true on the left returns the right value unchanged.
# Choose && for truthiness-based chaining, and for a boolean-left contract.
# Keep both scripted and inputs boolean. Neither operator necessarily converts
# its result to a boolean. The specified comparison prints nil, then false.
IO.inspect(nil && :ready)
IO.inspect(true and false)
