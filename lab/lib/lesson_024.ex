defmodule Lesson024.Reading do
  # Lesson024.Reading is this record's module name, not a wrapper module.
  # defstruct takes keyword defaults: [value: 0, unit: :celsius]. The final
  # argument is a keyword list, so its brackets can be omitted.
  # %Lesson024.Reading{} uses these defaults; known fields may be overridden.
  defstruct value: 0, unit: :celsius

  # new(value, unit) accepts any integer or float (including zero and negatives), but
  # only the unit atom :celsius. It returns {:ok, reading} or an error tuple.
  # A nonnumeric value wins if both inputs are invalid. No temperature range
  # or conversion is promised: this is deliberately a small numeric contract.
  # The constructor is an explicit choice, not a hook run by struct syntax.
  # is_number(value) accepts integers and floats; not negates its boolean result.
  def new(value, unit) when is_number(value) and unit == :celsius do
    {:ok, %Lesson024.Reading{value: value, unit: unit}}
  end

  def new(value, _unit) when not is_number(value) do
    {:error, :invalid_value}
  end

  def new(_value, _unit) do
    {:error, :invalid_unit}
  end
end
