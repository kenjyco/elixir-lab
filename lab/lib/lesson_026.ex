defmodule ElixirLab.IntegerConversion do
  def convert_integer(text) do
    convert_integer(text, &String.to_integer/1)
  end

  # Limit recovery to the converter. The fallback below reports caller mistakes.
  def convert_integer(text, converter) when is_binary(text) and is_function(converter, 1) do
    try do
      {:ok, converter.(text)}
    rescue
      ArgumentError -> {:error, :invalid_integer}
    end
  end

  def convert_integer(_text, _converter) do
    raise ArgumentError, "expected a string and a one-argument conversion function"
  end
end
