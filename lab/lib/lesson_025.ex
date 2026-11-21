defmodule Lesson025 do
  # Integer.parse(text) reads a base-ten integer prefix. It returns
  # {integer, remainder} when it finds one and :error otherwise.
  # https://hexdocs.pm/elixir/1.19.5/Integer.html#parse/2
  # Prefix parsing is useful when a caller wants to interpret a suffix such
  # as a unit separately. Leftover text is not a library bug; our domain
  # policy instead requires the whole input to be an integer.

  # parse_integer(text) takes a string and returns exactly:
  #   {:ok, integer}             -- a number with no remaining input
  #   {:error, :trailing_input}  -- a numeric prefix followed by more input
  #   {:error, :no_number}       -- no numeric prefix (including "")
  # No implicit trimming or locale support is provided.
  # The is_binary(text) guard checks the representation. A binary can
  # contain bytes that are invalid UTF-8.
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
