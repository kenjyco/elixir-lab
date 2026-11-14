defmodule ElixirCore.A02 do
  @moduledoc """
  Qualified and selectively imported calls to the same ordinary function.

  Imports select names/arities in lexical scope; they do not create functions.
  The import inside `imported_reverse/1` does not affect `qualified_reverse/1`.
  Ordinary qualified function calls need no `require`.
  """

  def qualified_reverse(list) do
    Enum.reverse(list)
  end

  def imported_reverse(list) do
    import Enum, only: [reverse: 1]
    reverse(list)
  end
end

defmodule ElixirCore.A02.Guard do
  @moduledoc """
  Requiring Integer makes its macros available for expansion at compile time.

  `Integer.is_even/1` expands into guard-compatible expressions here; it is
  not a runtime callback or an imported ordinary function. Removing only the
  require in this guard context is demonstrated by the missing-require fixture.
  """
  require Integer

  def classify(n) when Integer.is_even(n), do: :even
  def classify(_n), do: :other
end

defmodule ElixirCore.A02.QualifiedControl do
  @moduledoc """
  Competing imports alone are not an ambiguous call.

  Qualification selects Enum explicitly, even with both reverse/1 imports.
  Unused-import warnings are incidental; the ambiguous-import fixture instead
  actually uses the unqualified name and is rejected during compilation.
  """

  def reverse(list) do
    import Enum, only: [reverse: 1]
    import String, only: [reverse: 1]
    Enum.reverse(list)
  end
end
