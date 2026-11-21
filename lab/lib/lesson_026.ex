defmodule Lesson026 do
  # String.to_integer takes a complete integer string and returns an integer;
  # malformed strings raise ArgumentError. Unlike Integer.parse, it does not
  # return a numeric prefix and remainder. Choose it when complete conversion
  # is the contract, or Lesson025.parse_integer for ordinary, detailed failures.
  # The conversion below turns ArgumentError into an ordinary return value.
  # https://hexdocs.pm/elixir/1.19.5/String.html#to_integer/1
  # A trailing ! often names a raising variant, but no ! does NOT mean safe:
  # String.to_integer itself can raise.

  # This boundary returns {:ok, integer} or the deliberately lossy
  # {:error, :invalid_integer}: trailing text and no number become indistinguishable.
  # The ordinary one-argument entry supplies the standard converter.
  def convert_integer(text) do
    convert_integer(text, &String.to_integer/1)
  end

  # The two-argument entry permits testing the same rescue boundary with
  # another converter. It must have String.to_integer's contract.
  # Keep unrelated application work outside this boundary.
  # is_function(converter, 1) requires a function that accepts one argument.
  def convert_integer(text, converter) when is_binary(text) and is_function(converter, 1) do
    # try do encloses only conversion. rescue selects the exception CLASS;
    # ArgumentError -> returns our recovery value. Other classes propagate.
    # Exceptions interrupt evaluation (the success tuple is not constructed);
    # error tuples are ordinary values and do not interrupt their caller.
    try do
      {:ok, converter.(text)}
    rescue
      ArgumentError -> {:error, :invalid_integer}
    end
  end

  # A caller supplying a nonstring or non-converter violates our programmer
  # contract. raise names the exception class and supplies its message.
  # Keep this OUTSIDE the conversion rescue: this bug is not invalid user text.
  def convert_integer(_text, _converter) do
    raise ArgumentError, "expected a string and a one-argument conversion function"
  end
end
