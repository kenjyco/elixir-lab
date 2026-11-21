defmodule Lesson027 do
  # Both entry points take a map with a string key "quantity" and return:
  #   {:ok, positive_integer}
  #   {:error, :missing}       -- key absent (an atom :quantity is not this key)
  #   {:error, :invalid_text}  -- nonstring, no number, or leftover text
  #   {:error, :nonpositive}   -- complete integer <= 0
  # Present nil is invalid_text, NOT missing; never pass it to Lesson025.
  # is_map(params) restricts these entry points to maps; other arguments raise
  # FunctionClauseError as programmer-contract violations.
  # No trimming or coercion: the whole-input policy comes from Lesson025.

  # First: nested case keeps each failure beside the step that produced it.
  def quantity_case(params) when is_map(params) do
    case fetch_quantity_text(params) do
      {:ok, text} ->
        case parse_quantity(text) do
          {:ok, integer} ->
            case require_positive(integer) do
              :ok -> {:ok, integer}
              # This pattern also binds the complete matched tuple as error.
              {:error, :nonpositive} = error -> error
            end

          {:error, :invalid_text} = error ->
            error
        end

      {:error, reason} ->
        {:error, reason}
    end
  end

  # Then: with reads the same dependent success path linearly.
  # PATTERN <- expression continues on a match; the FIRST nonmatch skips
  # all remaining steps and the do block, returning that value unchanged
  # when there is no else. Success returns the do block's value.
  # Unlike <-, ordinary = still raises MatchError on a failed match, even inside with;
  # it is not a validation/short-circuit operator. text and integer are available to
  # later steps and do, but do not leak outside with and are not available in else. A
  # failed step here returns its error tuple directly to the caller.
  # https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#with/1
  def quantity_with(params) when is_map(params) do
    with {:ok, text} <- fetch_quantity_text(params),
         {:ok, integer} <- parse_quantity(text),
         :ok <- require_positive(integer) do
      {:ok, integer}
    end
  end

  # defp keeps these shared normalization steps private to this module. Map.fetch returns
  # {:ok, value} for ANY present value, or :error for an absent key. A binary guard enforces
  # the parser's input contract first. A present "quantity" key can still hold nil.
  # https://hexdocs.pm/elixir/1.19.5/Map.html#fetch/2
  defp fetch_quantity_text(params) do
    case Map.fetch(params, "quantity") do
      {:ok, text} when is_binary(text) -> {:ok, text}
      {:ok, _nonstring} -> {:error, :invalid_text}
      :error -> {:error, :missing}
    end
  end

  defp parse_quantity(text) do
    case Lesson025.parse_integer(text) do
      {:ok, integer} -> {:ok, integer}
      {:error, :no_number} -> {:error, :invalid_text}
      {:error, :trailing_input} -> {:error, :invalid_text}
    end
  end

  defp require_positive(integer) when integer > 0, do: :ok
  defp require_positive(_integer), do: {:error, :nonpositive}

  # Isolated teaching demo, NOT a production validator. else matches the
  # nonmatching value like case; it does not receive the failed step's name.
  # This deliberately incomplete else handles missing only. invalid_text or
  # nonpositive raises WithClauseError, rather than silently hiding a defect.
  def incomplete_else_demo(result) do
    with {:ok, integer} <- result do
      {:ok, integer}
    else
      {:error, :missing} -> {:error, :missing}
    end
  end

  # One shared else flattens failures and can lose their source context.
  # Normalizing BEFORE with keeps missing, invalid text, and nonpositive
  # distinct without reconstructing their origins in else. We intentionally
  # collapse the parser's no-number/trailing-input detail for this quantity
  # policy. Prefer case when different steps need different local recovery;
  # here dependent successes justify with's shorter, linear presentation.
end
