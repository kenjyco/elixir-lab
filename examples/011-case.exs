# Run: elixir examples/011-case.exs
# Contracts (Elixir 1.19.5):
# https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#case/2
# https://hexdocs.pm/elixir/1.19.5/Map.html#fetch/2
#
# Map.fetch/2 takes a map and key, returning {:ok, value} for a present key
# or :error for an absent key. case evaluates that result and selects the
# FIRST matching clause. do/end enclose the clauses; -> separates each
# pattern from its body. The body's last expression is the case's value.
values = %{"full" => "tea", "empty" => "", "unset" => nil}

# Baseline: a full payload. The first pattern does not match; trying the
# next clause is normal selection, not an error. In Goal 007 a failed
# top-level = instead raises MatchError.
# The branch binds its own value to "tea" and reads it inside the branch.
# This does not change the outer value. Bind the case result outside to
# retain its returned message, rather than trying to export branch names.
value = "outside"
message =
  case Map.fetch(values, "full") do
    {:ok, ""} -> "empty"
    {:ok, value} ->
      IO.inspect(value)
      "found"
    :error -> "missing"
  end

# Outputs so far: "tea"; then "outside", true, "found" below.
IO.inspect(value)
IO.inspect(value == "outside")
IO.inspect(message)

# Changed input: an empty payload. The specific empty pattern must come
# before {:ok, value}, which also matches "" (and every other payload).
# _value is an intentionally unused binding; {:ok, _value} still requires
# a two-element tuple tagged :ok.
# Output: "empty".
message =
  case Map.fetch(values, "empty") do
    {:ok, ""} -> "empty"
    {:ok, _value} -> "found"
    :error -> "missing"
  end
IO.inspect(message)

# Changed input: an absent key. Both tuple patterns fail normally, then
# the bare :error atom matches. Output: "missing".
message =
  case Map.fetch(values, "missing") do
    {:ok, ""} -> "empty"
    {:ok, _value} -> "found"
    :error -> "missing"
  end
IO.inspect(message)

# Changed input: present nil is still a success, not absence or "".
# Outputs: {:ok, nil}, "found". These messages classify presence and
# emptiness; they do not validate that the payload is a nonempty string.
IO.inspect(Map.fetch(values, "unset"))
message =
  case Map.fetch(values, "unset") do
    {:ok, ""} -> "empty"
    {:ok, _value} -> "found"
    :error -> "missing"
  end
IO.inspect(message)

# Choose case when expected result shapes need different behavior.
# All fetch result shapes are handled here without a blanket catch-all.
# If no clause matches, case raises CaseClauseError; run the separate
# 011-case-failure.exs companion to see that limitation without stopping
# this successful script.
