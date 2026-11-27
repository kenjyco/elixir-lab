# Run separately: elixir examples/011-case-failure.exs
# Intentional failure: try a missing key with only the two success clauses.
case Map.fetch(%{"full" => "tea"}, "missing") do
  {:ok, ""} -> "empty"
  {:ok, _value} -> "found"
end
