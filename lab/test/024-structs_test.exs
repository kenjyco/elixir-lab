defmodule Lesson024Test do
  use ExUnit.Case

  test "defaults and the validated baseline have the named shape" do
    assert %Lesson024.Reading{} == %Lesson024.Reading{value: 0, unit: :celsius}
    # assert can check a match: failure reports the mismatched values;
    # a successful match binds reading for the following assertions.
    assert {:ok, reading} = Lesson024.Reading.new(20, :celsius)
    assert %Lesson024.Reading{value: 20, unit: :celsius} = reading
    assert %{value: 20, unit: :celsius} = reading
    # Map.from_struct/1 returns the fields as an ordinary map, without the tag.
    ordinary = Map.from_struct(reading)
    assert ordinary == %{value: 20, unit: :celsius}
    assert match?(%Lesson024.Reading{}, ordinary) == false
  end

  test "updating to 21 preserves the original 20 and the unit" do
    {:ok, original} = Lesson024.Reading.new(20, :celsius)
    changed = %Lesson024.Reading{original | value: 21}

    assert changed.value == 21
    assert changed.unit == :celsius
    assert original == %Lesson024.Reading{value: 20, unit: :celsius}
  end

  test "runtime construction rejects an unknown field" do
    assert_raise KeyError, fn -> struct!(Lesson024.Reading, unknown: 1) end
    assert struct!(Lesson024.Reading, value: 20) ==
             %Lesson024.Reading{value: 20, unit: :celsius}
  end

  test "known-field construction bypasses numeric validation" do
    direct = %Lesson024.Reading{value: "20", unit: :celsius}
    assert %Lesson024.Reading{value: "20"} = direct
    assert struct!(Lesson024.Reading, value: "20") == direct
    assert Lesson024.Reading.new("20", :celsius) == {:error, :invalid_value}
  end

  test "constructor accepts zero, negatives and floats without a range rule" do
    assert Lesson024.Reading.new(0, :celsius) ==
             {:ok, %Lesson024.Reading{value: 0, unit: :celsius}}
    assert Lesson024.Reading.new(-300, :celsius) ==
             {:ok, %Lesson024.Reading{value: -300, unit: :celsius}}
    assert Lesson024.Reading.new(20.5, :celsius) ==
             {:ok, %Lesson024.Reading{value: 20.5, unit: :celsius}}
  end

  test "constructor rejects nonnumbers and any unit other than celsius" do
    assert Lesson024.Reading.new(nil, :celsius) == {:error, :invalid_value}
    assert Lesson024.Reading.new(:warm, :celsius) == {:error, :invalid_value}
    assert Lesson024.Reading.new(20, :fahrenheit) == {:error, :invalid_unit}
    assert Lesson024.Reading.new(20, "celsius") == {:error, :invalid_unit}
    assert Lesson024.Reading.new(20, nil) == {:error, :invalid_unit}
    assert Lesson024.Reading.new("20", :fahrenheit) == {:error, :invalid_value}
  end

  test "updates also bypass the constructor's domain contract" do
    {:ok, original} = Lesson024.Reading.new(20, :celsius)
    assert %Lesson024.Reading{original | value: "20"}.value == "20"
    assert %Lesson024.Reading{original | unit: :fahrenheit}.unit == :fahrenheit
    assert original.value == 20
  end
end
