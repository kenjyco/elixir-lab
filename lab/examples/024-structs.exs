# From the repository root:
# (cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/024-structs.exs)

IO.puts("Baseline: validated named reading")
{:ok, original} = Lesson024.Reading.new(20, :celsius)
IO.inspect(original, label: "validated")
IO.inspect(%Lesson024.Reading{}, label: "defaults")

%Lesson024.Reading{value: value, unit: :celsius} = original
IO.inspect(value, label: "matched value")
ordinary = %{value: 20, unit: :celsius}
IO.inspect(match?(%{value: 20}, original), label: "map pattern matches struct")
IO.inspect(match?(%Lesson024.Reading{}, ordinary), label: "ordinary map is named struct")

IO.puts("Changed: update without mutation")
changed = %Lesson024.Reading{original | value: 21}
IO.inspect(changed.value, label: "changed value")
IO.inspect(original.value, label: "preserved original value")
IO.inspect(changed.unit, label: "preserved unit")

IO.puts("Counterexample: known shape is not domain validation")
# Direct construction deliberately bypasses new/2.
bypass = %Lesson024.Reading{value: "20", unit: :celsius}
IO.inspect(bypass, label: "direct construction succeeds")
IO.inspect(Lesson024.Reading.new("20", :celsius), label: "constructor rejects string")
IO.inspect(Lesson024.Reading.new(20, :fahrenheit), label: "constructor rejects unit")
