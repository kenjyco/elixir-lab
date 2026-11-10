# Run separately: elixir examples/011-case-failure.exs
# This lookup returns :error, but neither clause matches that bare atom.
# Omitting the missing branch raises CaseClauseError, unrescued, with a
# nonzero exit. Skipping one nonmatching clause is normal; exhausting all
# clauses is the failure. A failed top-level = instead raises MatchError.
case Map.fetch(%{"full" => "tea"}, "missing") do
  {:ok, ""} -> "empty"
  {:ok, _value} -> "found"
end
