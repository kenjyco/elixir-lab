# From the repository root:
# (cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/027-with.exs)
# Read Lesson027.quantity_case/1 first, then quantity_with/1: same steps,
# same results, less nesting. Each printed pair is {nested_case, with}.

IO.puts("Baseline: string quantity 3 -> {:ok, 3} in both forms")
params = %{"quantity" => "3"}
IO.inspect({Lesson027.quantity_case(params), Lesson027.quantity_with(params)})

IO.puts("Changed cases: distinct failures, including the nonstring boundary")

cases = [
  {"missing -> :missing", %{}},
  {"3x -> :invalid_text", %{"quantity" => "3x"}},
  {"0 -> :nonpositive", %{"quantity" => "0"}},
  {"tea -> :invalid_text", %{"quantity" => "tea"}},
  {"empty -> :invalid_text", %{"quantity" => ""}},
  {"-2 -> :nonpositive", %{"quantity" => "-2"}},
  {"present nil -> :invalid_text", %{"quantity" => nil}},
  {"present integer -> :invalid_text", %{"quantity" => 3}}
]

# Enum.each runs these display callbacks; we do not need a list of results.
Enum.each(cases, fn {label, input} ->
  IO.inspect({Lesson027.quantity_case(input), Lesson027.quantity_with(input)}, label: label)
end)

# Do not abort this main example with the deliberately incomplete else.
# Tests isolate it with assert_raise WithClauseError. Independently runnable
# unrescued probe from lab/ (expected nonzero exit and WithClauseError):
# MIX_BUILD_PATH=../../runs/mix-build mix run -e 'Lesson027.incomplete_else_demo({:error, :invalid_text})'
