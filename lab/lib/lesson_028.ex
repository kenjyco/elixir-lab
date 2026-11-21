defmodule Lesson028 do
  # Supported input: a valid UTF-8 binary, including "". Return
  # {byte_count, codepoint_count, grapheme_count}; no printing or mutation.
  # Invalid binaries and nonbinary values are outside this function's contract.
  # This is not a validator: String functions do not all reject invalid UTF-8.
  # Check String.valid?(text) separately when validity is not already guaranteed.
  # Optional reference links (Elixir 1.19.5):
  # https://hexdocs.pm/elixir/1.19.5/String.html
  # https://hexdocs.pm/elixir/1.19.5/Kernel.html#byte_size/1
  def counts(text) do
    {byte_size(text), length(String.codepoints(text)), String.length(text)}
  end

  # byte_size counts encoded bytes in constant time. String.codepoints
  # returns a list of binaries, one per code point (NOT integer values);
  # Kernel.length counts those list elements. String.length instead counts
  # graphemes, the user-facing units, and traverses the text.
  # Prefer these standard functions to a handwritten Unicode traversal.
  # Use byte counts for storage limits, not visible-character limits. A need
  # to count user-facing units is precisely why bytes alone are insufficient.
end
