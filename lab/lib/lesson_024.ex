defmodule ElixirLab.TemperatureReading do
  defstruct value: 0, unit: :celsius

  # Check the value before reporting a unit error when both are unsupported.
  def new(value, unit) when is_number(value) and unit == :celsius do
    {:ok, %ElixirLab.TemperatureReading{value: value, unit: unit}}
  end

  def new(value, _unit) when not is_number(value) do
    {:error, :invalid_value}
  end

  def new(_value, _unit) do
    {:error, :invalid_unit}
  end
end
