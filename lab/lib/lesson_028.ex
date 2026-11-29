defmodule ElixirLab.TextUnitCounts do
  # Supported input: a valid UTF-8 binary, including "". Return
  # {byte_count, codepoint_count, grapheme_count}; no printing or mutation.
  # Invalid binaries and nonbinary values are outside this function's contract.
  # This is not a validator: String functions do not all reject invalid UTF-8.
  # Check String.valid?(text) separately when validity is not already guaranteed.
  def counts(text) do
    {byte_size(text), length(String.codepoints(text)), String.length(text)}
  end
end
