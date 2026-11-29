# From the repository root:
# (cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/026-exceptions.exs)

IO.puts("Baseline: complete integer")
IO.inspect(Integer.parse("42"), label: "Integer.parse")
IO.inspect(String.to_integer("42"), label: "String.to_integer")
IO.inspect(ElixirLab.WholeIntegerParser.parse_integer("42"), label: "ElixirLab.WholeIntegerParser parser")
IO.inspect(ElixirLab.IntegerConversion.convert_integer("42"), label: "conversion boundary")

IO.puts("Changed: trailing input")

text = "42kg"
IO.inspect(Integer.parse(text), label: "Integer.parse")
IO.inspect(ElixirLab.WholeIntegerParser.parse_integer(text), label: "ElixirLab.WholeIntegerParser parser")

# Display the anticipated class without aborting this example. Only the
# conversion call is inside try; the class-specific rescue returns a value.
conversion =
  try do
    String.to_integer(text)
  rescue
    ArgumentError -> {:raised, ArgumentError}
  end

IO.inspect(conversion, label: "String.to_integer")
IO.inspect(ElixirLab.IntegerConversion.convert_integer(text), label: "lossy conversion boundary")

IO.puts("Programmer contract: supply a string, even when it is invalid user text")
IO.inspect(ElixirLab.IntegerConversion.convert_integer("tea"), label: "valid call, invalid text")
# Separate unrescued probes (each intentionally exits nonzero), run from lab/:
# MIX_BUILD_PATH=../../runs/mix-build mix run -e 'String.to_integer("42kg")'
# MIX_BUILD_PATH=../../runs/mix-build mix run -e 'ElixirLab.IntegerConversion.convert_integer(42)'
# MIX_BUILD_PATH=../../runs/mix-build mix run -e 'ElixirLab.IntegerConversion.convert_integer("42", fn _ -> raise RuntimeError, "conversion defect" end)'
