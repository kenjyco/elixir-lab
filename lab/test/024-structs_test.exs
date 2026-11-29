defmodule ElixirLab.TemperatureReadingTest do
  use ExUnit.Case

  test "defaults and the validated baseline have the named shape" do
    assert %ElixirLab.TemperatureReading{} == %ElixirLab.TemperatureReading{value: 0, unit: :celsius}
    # assert can check a match: failure reports the mismatched values;
    # a successful match binds reading for the following assertions.
    assert {:ok, reading} = ElixirLab.TemperatureReading.new(20, :celsius)
    assert %ElixirLab.TemperatureReading{value: 20, unit: :celsius} = reading
    assert %{value: 20, unit: :celsius} = reading
    # Map.from_struct/1 returns the fields as an ordinary map, without the tag.
    ordinary = Map.from_struct(reading)
    assert ordinary == %{value: 20, unit: :celsius}
    assert match?(%ElixirLab.TemperatureReading{}, ordinary) == false
  end

  test "updating to 21 preserves the original 20 and the unit" do
    {:ok, original} = ElixirLab.TemperatureReading.new(20, :celsius)
    changed = %ElixirLab.TemperatureReading{original | value: 21}

    assert changed.value == 21
    assert changed.unit == :celsius
    assert original == %ElixirLab.TemperatureReading{value: 20, unit: :celsius}
  end

  test "runtime construction rejects an unknown field" do
    assert_raise KeyError, fn -> struct!(ElixirLab.TemperatureReading, unknown: 1) end
    assert struct!(ElixirLab.TemperatureReading, value: 20) ==
             %ElixirLab.TemperatureReading{value: 20, unit: :celsius}
  end

  test "known-field construction bypasses numeric validation" do
    direct = %ElixirLab.TemperatureReading{value: "20", unit: :celsius}
    assert %ElixirLab.TemperatureReading{value: "20"} = direct
    assert struct!(ElixirLab.TemperatureReading, value: "20") == direct
    assert ElixirLab.TemperatureReading.new("20", :celsius) == {:error, :invalid_value}
  end

  test "constructor accepts zero, negatives and floats without a range rule" do
    assert ElixirLab.TemperatureReading.new(0, :celsius) ==
             {:ok, %ElixirLab.TemperatureReading{value: 0, unit: :celsius}}
    assert ElixirLab.TemperatureReading.new(-300, :celsius) ==
             {:ok, %ElixirLab.TemperatureReading{value: -300, unit: :celsius}}
    assert ElixirLab.TemperatureReading.new(20.5, :celsius) ==
             {:ok, %ElixirLab.TemperatureReading{value: 20.5, unit: :celsius}}
  end

  test "constructor rejects nonnumbers and any unit other than celsius" do
    assert ElixirLab.TemperatureReading.new(nil, :celsius) == {:error, :invalid_value}
    assert ElixirLab.TemperatureReading.new(:warm, :celsius) == {:error, :invalid_value}
    assert ElixirLab.TemperatureReading.new(20, :fahrenheit) == {:error, :invalid_unit}
    assert ElixirLab.TemperatureReading.new(20, "celsius") == {:error, :invalid_unit}
    assert ElixirLab.TemperatureReading.new(20, nil) == {:error, :invalid_unit}
    assert ElixirLab.TemperatureReading.new("20", :fahrenheit) == {:error, :invalid_value}
  end

  test "updates also bypass the constructor's domain contract" do
    {:ok, original} = ElixirLab.TemperatureReading.new(20, :celsius)
    assert %ElixirLab.TemperatureReading{original | value: "20"}.value == "20"
    assert %ElixirLab.TemperatureReading{original | unit: :fahrenheit}.unit == :fahrenheit
    assert original.value == 20
  end
end
