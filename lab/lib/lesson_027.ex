defmodule ElixirLab.QuantityValidation do
  # Both public paths preserve missing, invalid text and nonpositive as distinct reasons.
  def quantity_case(params) when is_map(params) do
    case fetch_quantity_text(params) do
      {:ok, text} ->
        case parse_quantity(text) do
          {:ok, integer} ->
            case require_positive(integer) do
              :ok -> {:ok, integer}
              {:error, :nonpositive} = error -> error
            end

          {:error, :invalid_text} = error ->
            error
        end

      {:error, reason} ->
        {:error, reason}
    end
  end

  def quantity_with(params) when is_map(params) do
    with {:ok, text} <- fetch_quantity_text(params),
         {:ok, integer} <- parse_quantity(text),
         :ok <- require_positive(integer) do
      {:ok, integer}
    end
  end

  # Keep a present nonbinary value distinct from an absent key.
  defp fetch_quantity_text(params) do
    case Map.fetch(params, "quantity") do
      {:ok, text} when is_binary(text) -> {:ok, text}
      {:ok, _nonstring} -> {:error, :invalid_text}
      :error -> {:error, :missing}
    end
  end

  defp parse_quantity(text) do
    case ElixirLab.WholeIntegerParser.parse_integer(text) do
      {:ok, integer} -> {:ok, integer}
      {:error, :no_number} -> {:error, :invalid_text}
      {:error, :trailing_input} -> {:error, :invalid_text}
    end
  end

  defp require_positive(integer) when integer > 0, do: :ok
  defp require_positive(_integer), do: {:error, :nonpositive}

  # Deliberately incomplete so the focused test can exercise an unmatched else.
  def incomplete_else_demo(result) do
    with {:ok, integer} <- result do
      {:ok, integer}
    else
      {:error, :missing} -> {:error, :missing}
    end
  end
end
