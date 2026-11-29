defmodule ElixirLab.WholeIntegerParser do
  # Keep the integer only when no input remains. Do not trim before parsing.
  # A prefix with more text returns {:error, :trailing_input}.
  # Without an integer prefix the result is {:error, :no_number}.
  def parse_integer(text) when is_binary(text) do
    case Integer.parse(text) do
      {integer, ""} -> {:ok, integer}
      {_integer, _remainder} -> {:error, :trailing_input}
      :error -> {:error, :no_number}
    end
  end
end
