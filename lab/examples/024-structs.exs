# From the repository root:
# (cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/024-structs.exs)
# Optional reference links (Elixir 1.19.5):
# https://hexdocs.pm/elixir/1.19.5/Kernel.html#defstruct/1
# https://hexdocs.pm/elixir/1.19.5/Kernel.html#struct!/2
# https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#%25/2
#
# Struct literals and patterns need the struct definition at compile time.
# mix run compiles lib/ before this script; defining a struct and using its
# literal at the same top level in one script does not supply that ordering.

IO.puts("Baseline: validated named reading")
{:ok, original} = Lesson024.Reading.new(20, :celsius)
IO.inspect(original, label: "validated")
IO.inspect(%Lesson024.Reading{}, label: "defaults")

# %Module{field: pattern} checks the struct name and selected fields; omitted
# fields need not be listed. Here it extracts value while requiring :celsius.
%Lesson024.Reading{value: value, unit: :celsius} = original
IO.inspect(value, label: "matched value")
# A struct is a map tagged with its module name. An ordinary map pattern can
# match its fields, but an ordinary map with those fields is not this struct.
ordinary = %{value: 20, unit: :celsius}
IO.inspect(match?(%{value: 20}, original), label: "map pattern matches struct")
IO.inspect(match?(%Lesson024.Reading{}, ordinary), label: "ordinary map is named struct")
# match? returns a boolean for whether its first-argument pattern matches
# its second argument, without binding pattern variables for later use.

IO.puts("Changed: update without mutation")
# %Module{existing | field: value} returns an updated struct, checking its
# name and known fields. It does not run the constructor or validate domain values.
changed = %Lesson024.Reading{original | value: 21}
# record.field reads a known atom-key field (a missing field raises KeyError).
IO.inspect(changed.value, label: "changed value")
IO.inspect(original.value, label: "preserved original value")
IO.inspect(changed.unit, label: "preserved unit")

IO.puts("Counterexample: known shape is not domain validation")
bypass = %Lesson024.Reading{value: "20", unit: :celsius}
IO.inspect(bypass, label: "direct construction succeeds")
IO.inspect(Lesson024.Reading.new("20", :celsius), label: "constructor rejects string")
IO.inspect(Lesson024.Reading.new(20, :fahrenheit), label: "constructor rejects unit")

# struct! takes a module (or existing struct) and key/value entries at
# runtime, returning a struct but raising KeyError for an unknown field.
# The test uses struct!(Lesson024.Reading, unknown: 1) with assert_raise;
# no invalid compile-time literal or rescue is needed in this passing script.
# Neither struct! nor literal construction checks field value types.
# Choose a struct for a named record with known fields; an ordinary map is
# simpler for open-ended keys. Choose the constructor when this domain
# contract matters. Structs alone do not imply all readings are valid.
