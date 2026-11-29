# From the repository root:
# (cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/024-structs.exs)

IO.puts("Baseline: validated named reading")
{:ok, original} = ElixirLab.TemperatureReading.new(20, :celsius)
IO.inspect(original, label: "validated")
IO.inspect(%ElixirLab.TemperatureReading{}, label: "defaults")

%ElixirLab.TemperatureReading{value: value, unit: :celsius} = original
IO.inspect(value, label: "matched value")
ordinary = %{value: 20, unit: :celsius}
IO.inspect(match?(%{value: 20}, original), label: "map pattern matches struct")
IO.inspect(match?(%ElixirLab.TemperatureReading{}, ordinary), label: "ordinary map is named struct")

IO.puts("Changed: update without mutation")
changed = %ElixirLab.TemperatureReading{original | value: 21}
IO.inspect(changed.value, label: "changed value")
IO.inspect(original.value, label: "preserved original value")
IO.inspect(changed.unit, label: "preserved unit")

IO.puts("Counterexample: known shape is not domain validation")
# Direct construction deliberately bypasses new/2.
bypass = %ElixirLab.TemperatureReading{value: "20", unit: :celsius}
IO.inspect(bypass, label: "direct construction succeeds")
IO.inspect(ElixirLab.TemperatureReading.new("20", :celsius), label: "constructor rejects string")
IO.inspect(ElixirLab.TemperatureReading.new(20, :fahrenheit), label: "constructor rejects unit")
