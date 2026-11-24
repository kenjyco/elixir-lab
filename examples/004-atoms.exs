IO.inspect(is_atom(:ready))
IO.inspect(is_atom(true))
IO.inspect(is_atom(false))
IO.inspect(is_atom(nil))
IO.inspect(is_atom("ready"))
IO.inspect(is_binary("ready"))
IO.inspect(is_binary(:ready))
IO.inspect(:ready == "ready")

condition = nil
selected =
  if condition do
    :ready
  else
    :not_ready
  end

IO.inspect(selected)

condition = false
selected =
  if condition do
    :ready
  else
    :not_ready
  end

IO.inspect(selected)

condition = 0
selected =
  if condition do
    :ready
  else
    :not_ready
  end

IO.inspect(selected)

condition = ""
selected =
  if condition do
    :ready
  else
    :not_ready
  end

IO.inspect(selected)

IO.inspect(!nil)
IO.inspect(!false)
IO.inspect(!0)
IO.inspect(!"")

IO.inspect(nil && :ready)
# The left operand of and must be a boolean.
IO.inspect(true and false)
