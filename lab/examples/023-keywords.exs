# From the repository root:
# (cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/023-keywords.exs)
# Optional reference links (Elixir 1.19.5):
# https://hexdocs.pm/elixir/1.19.5/Keyword.html
# https://hexdocs.pm/elixir/1.19.5/Map.html

IO.puts("Baseline: keyword syntax is tuple-list data")
options = [mode: :fast, mode: :safe, limit: 2]
expanded = [{:mode, :fast}, {:mode, :safe}, {:limit, 2}]
# key: value abbreviates {:key, value} inside this list. Keys must be atoms;
# values can be any terms. Sequence and repeated keys are retained.
# inspect normally prints either form as keyword shorthand; the equality
# below verifies that the two source spellings produce identical values.
IO.inspect(options)
IO.inspect(expanded)
# The label: option prints "identical values" before the comparison result.
# The final keyword list can be written without its brackets.
IO.inspect(options == expanded, label: "identical values")

# Keyword.get picks the first :mode value, :fast. Keyword.get_values
# collects both values in order, giving [:fast, :safe].
IO.inspect(Keyword.get(options, :mode, :missing), label: "first mode")
IO.inspect(Keyword.get_values(options, :mode), label: "all modes")

IO.puts("Changed: replace every mode, preserve the original")
# Keyword.put returns a new list with exactly one entry for this key, removing all
# its old duplicates. Unrelated values survive; the original is immutable.
# Do not rely on where put places entries, even though this run prints them.
changed = Keyword.put(options, :mode, :steady)
IO.inspect(changed, label: "replacement")
IO.inspect(Keyword.get_values(changed, :mode), label: "replacement modes")
IO.inspect(Keyword.get(changed, :limit, :missing), label: "preserved limit")
IO.inspect(options, label: "original")

# A missing key returns the explicit fallback from Keyword.get and [] from
# Keyword.get_values. A present nil would remain nil, not use the fallback.
IO.inspect(Keyword.get(options, :timeout, :not_supplied), label: "missing default")
IO.inspect(Keyword.get_values(options, :timeout), label: "missing values")

IO.puts("Comparison: a map has one current value per key")
# Each Map.put returns a new map with the new value at :mode. Map.get
# reads that value or returns the fallback if the key is absent.
# Maps do not promise entry order.
map = %{mode: :fast, limit: 2}
map_safe = Map.put(map, :mode, :safe)
map_steady = Map.put(map_safe, :mode, :steady)
IO.inspect(Map.get(map, :mode, :missing), label: "original map mode")
IO.inspect(Map.get(map_safe, :mode, :missing), label: "next map mode")
IO.inspect(map_steady, label: "replacement map")

IO.puts("Final-argument brackets may be omitted")
# Both calls have TWO arguments: a count and a keyword list. Omitting only
# the final list's brackets is call syntax, not named parameters or another
# type. Our function consumes :limit to check a count, with an explicit
# fallback in its body; it has no default-argument declaration.
IO.inspect(Lesson023.within_limit?(3, [limit: 2]), label: "bracketed")
IO.inspect(Lesson023.within_limit?(3, limit: 2), label: "same arguments")
IO.inspect(Lesson023.within_limit?(3, limit: 4), label: "changed limit")
IO.inspect(Lesson023.within_limit?(3, []), label: "fallback limit 2")

# Choose keyword lists for small option sequences, especially when repeated
# options carry meaning. Read each consumer's duplicate policy: get's first
# match does NOT mean put preserves other matches. Keyword operations scan
# lists; choose maps for unique keyed lookup rather than positional meaning.
# Neither representation validates what option values mean for a consumer.
