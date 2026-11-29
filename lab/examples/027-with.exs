# From the repository root:
# (cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/027-with.exs)
# Each pair shows the nested case result first and the with result second.

IO.puts("Baseline: string quantity 3 -> {:ok, 3} in both forms")
params = %{"quantity" => "3"}
IO.inspect({ElixirLab.QuantityValidation.quantity_case(params), ElixirLab.QuantityValidation.quantity_with(params)})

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
  IO.inspect({ElixirLab.QuantityValidation.quantity_case(input), ElixirLab.QuantityValidation.quantity_with(input)}, label: label)
end)

# Exercise the incomplete else outside the successful runner. The tests use
# assert_raise. Run the unrescued probe separately from lab/ (nonzero exit):
# MIX_BUILD_PATH=../../runs/mix-build mix run -e 'ElixirLab.QuantityValidation.incomplete_else_demo({:error, :invalid_text})'
