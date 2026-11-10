# From the repository root:
# (cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/026-exceptions.exs)

IO.puts("Baseline: complete integer")
IO.inspect(Integer.parse("42"), label: "Integer.parse")
IO.inspect(String.to_integer("42"), label: "String.to_integer")
IO.inspect(Lesson025.parse_integer("42"), label: "Lesson025 parser")
IO.inspect(Lesson026.convert_integer("42"), label: "conversion boundary")
# {42, ""}; 42; {:ok, 42}; {:ok, 42}

IO.puts("Changed: trailing input")

text = "42kg"
IO.inspect(Integer.parse(text), label: "Integer.parse")
IO.inspect(Lesson025.parse_integer(text), label: "Lesson025 parser")

# Display the anticipated class without aborting this example. Only the
# conversion call is inside try; the class-specific rescue returns a value.
conversion =
  try do
    String.to_integer(text)
  rescue
    ArgumentError -> {:raised, ArgumentError}
  end

IO.inspect(conversion, label: "String.to_integer")
IO.inspect(Lesson026.convert_integer(text), label: "lossy conversion boundary")

# "42kg": {42, "kg"}; {:error, :trailing_input}; {:raised, ArgumentError};
#           {:error, :invalid_integer}
# Tests also check "tea" and "": no-number parser results become the same
# :invalid_integer recovery result.
# A parser preserves ordinary failure reasons; this recovery policy discards them.
# Rescue only where that loss is meaningful, not around unrelated application code.

IO.puts("Programmer contract: supply a string, even when it is invalid user text")
IO.inspect(Lesson026.convert_integer("tea"), label: "valid call, invalid text")
# Lesson026.convert_integer(42) deliberately raises ArgumentError, not an error tuple.
# Tests assert that contract and that RuntimeError INSIDE conversion propagates.
# Separate unrescued probes (each intentionally exits nonzero), run from lab/:
# MIX_BUILD_PATH=../../runs/mix-build mix run -e 'String.to_integer("42kg")'
# MIX_BUILD_PATH=../../runs/mix-build mix run -e 'Lesson026.convert_integer(42)'
# MIX_BUILD_PATH=../../runs/mix-build mix run -e 'Lesson026.convert_integer("42", fn _ -> raise RuntimeError, "conversion defect" end)'
