# From the repository root:
# (cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/023-keywords.exs)

IO.puts("Baseline: keyword syntax is tuple-list data")
options = [mode: :fast, mode: :safe, limit: 2]
expanded = [{:mode, :fast}, {:mode, :safe}, {:limit, 2}]
IO.inspect(options)
IO.inspect(expanded)
IO.inspect(options == expanded, label: "identical values")

IO.inspect(Keyword.get(options, :mode, :missing), label: "first mode")
IO.inspect(Keyword.get_values(options, :mode), label: "all modes")

IO.puts("Changed: replace every mode, preserve the original")
# Check the replacement values without depending on entry placement.
changed = Keyword.put(options, :mode, :steady)
IO.inspect(changed, label: "replacement")
IO.inspect(Keyword.get_values(changed, :mode), label: "replacement modes")
IO.inspect(Keyword.get(changed, :limit, :missing), label: "preserved limit")
IO.inspect(options, label: "original")

IO.inspect(Keyword.get(options, :timeout, :not_supplied), label: "missing default")
IO.inspect(Keyword.get_values(options, :timeout), label: "missing values")

IO.puts("Comparison: a map has one current value per key")
map = %{mode: :fast, limit: 2}
map_safe = Map.put(map, :mode, :safe)
map_steady = Map.put(map_safe, :mode, :steady)
IO.inspect(Map.get(map, :mode, :missing), label: "original map mode")
IO.inspect(Map.get(map_safe, :mode, :missing), label: "next map mode")
IO.inspect(map_steady, label: "replacement map")

IO.puts("Final-argument brackets may be omitted")
IO.inspect(ElixirLab.KeywordLimit.within_limit?(3, [limit: 2]), label: "bracketed")
IO.inspect(ElixirLab.KeywordLimit.within_limit?(3, limit: 2), label: "same arguments")
IO.inspect(ElixirLab.KeywordLimit.within_limit?(3, limit: 4), label: "changed limit")
IO.inspect(ElixirLab.KeywordLimit.within_limit?(3, []), label: "fallback limit 2")
