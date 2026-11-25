values = %{"full" => "tea", "empty" => "", "unset" => nil}

# Compare this binding with the name used inside the clause.
value = "outside"
message =
  case Map.fetch(values, "full") do
    {:ok, ""} -> "empty"
    {:ok, value} ->
      IO.inspect(value)
      "found"
    :error -> "missing"
  end

IO.inspect(value)
IO.inspect(value == "outside")
IO.inspect(message)

message =
  case Map.fetch(values, "empty") do
    {:ok, ""} -> "empty"
    {:ok, _value} -> "found"
    :error -> "missing"
  end
IO.inspect(message)

message =
  case Map.fetch(values, "missing") do
    {:ok, ""} -> "empty"
    {:ok, _value} -> "found"
    :error -> "missing"
  end
IO.inspect(message)

# Inspect the fetch result before choosing a message.
IO.inspect(Map.fetch(values, "unset"))
message =
  case Map.fetch(values, "unset") do
    {:ok, ""} -> "empty"
    {:ok, _value} -> "found"
    :error -> "missing"
  end
IO.inspect(message)
