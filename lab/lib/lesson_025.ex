defmodule Lesson025 do
  # Installed contract (Elixir 1.19.5): Integer.parse/1 uses base 10 and
  # returns {integer, remainder} or :error, NOT {:ok, integer}.
  # https://hexdocs.pm/elixir/1.19.5/Integer.html#parse/2
  # Prefix parsing is useful when a caller wants to interpret a suffix such
  # as a unit separately. Leftover text is not a library bug; our domain
  # policy instead requires the whole input to be an integer.

  # parse_integer/1 takes a string and returns exactly:
  #   {:ok, integer}             -- a number with no remaining input
  #   {:error, :trailing_input}  -- a numeric prefix followed by more input
  #   {:error, :no_number}       -- no numeric prefix (including "")
  # No implicit trimming or locale support is provided.
  # Strings are binaries: is_binary/1 restricts the input representation,
  # not UTF-8 validity. The full text/byte distinction comes in Goal 028.
  # Nonstring inputs are outside this public contract; no catch-all clause.
  def parse_integer(text) when is_binary(text) do
    # case returns the first matching branch's value. The exact empty
    # remainder must precede the general tuple pattern. Underscore-prefixed
    # bindings name values we deliberately do not use.
    case Integer.parse(text) do
      {integer, ""} -> {:ok, integer}
      {_integer, _remainder} -> {:error, :trailing_input}
      :error -> {:error, :no_number}
    end
  end

  # Expected invalid strings return ordinary values for callers to handle
  # with case, rather than raising. Keep the library parser when suffixes
  # are useful; choose this wrapper only for the whole-input policy.
end
