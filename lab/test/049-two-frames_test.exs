defmodule ElixirLab.TwoFrameTraceTest do
  use ExUnit.Case

  test "two different frames hand off exact rest and consume header plus body" do
    cases = [
      {<<1, "A", 1, "B">>, ["A", "B"], <<1, "B">>, <<>>, {2, 2}},
      {<<0, 1, "B", 9>>, [<<>>, "B"], <<1, "B", 9>>, <<9>>, {1, 2}},
      {<<2, 255, 128, 1, 0, 254, 0>>, [<<255, 128>>, <<0>>], <<1, 0, 254, 0>>, <<254, 0>>,
       {3, 2}},
      {<<0, 0, 1, "C">>, [<<>>, <<>>], <<0, 1, "C">>, <<1, "C">>, {1, 1}}
    ]

    Enum.each(cases, fn {input, payloads, expected_first_rest, expected_final_rest, counts} ->
      assert {:ok, [first, second], first_rest, final_rest} = ElixirLab.TwoFrameTrace.take_two(input)
      assert [first, second] == payloads
      assert first_rest == expected_first_rest
      assert final_rest == expected_final_rest

      assert {byte_size(input) - byte_size(first_rest),
              byte_size(first_rest) - byte_size(final_rest)} == counts

      assert byte_size(input) - byte_size(first_rest) == 1 + byte_size(first)
      assert byte_size(first_rest) - byte_size(final_rest) == 1 + byte_size(second)
      assert input == <<byte_size(first), first::binary, first_rest::binary>>
      assert first_rest == <<byte_size(second), second::binary, final_rest::binary>>
    end)
  end

  test "unfinished second frame retains first payload and all unfinished bytes" do
    Enum.each([<<1>>, <<3, 255>>, <<3, 255, 128>>], fn unfinished ->
      total = if unfinished == <<1>>, do: 2, else: 4
      input = <<1, "A", unfinished::binary>>
      assert ElixirLab.TwoFrameTrace.take_two(input) == {:incomplete, ["A"], unfinished, total}
      assert byte_size(input) - byte_size(unfinished) == 2
    end)
  end

  test "absent second header differs from completed empty second payload" do
    assert ElixirLab.TwoFrameTrace.take_two(<<0>>) == {:incomplete, [<<>>], <<>>, :undefined}
    assert ElixirLab.TwoFrameTrace.take_two(<<0, 0>>) == {:ok, [<<>>, <<>>], <<0>>, <<>>}
  end

  test "unfinished first frame preserves original bytes and no completed payloads" do
    Enum.each([<<3>>, <<3, 255>>, <<3, 255, 128>>], fn input ->
      assert ElixirLab.TwoFrameTrace.take_two(input) == {:incomplete, [], input, 4}
    end)

    assert ElixirLab.TwoFrameTrace.take_two(<<>>) == {:incomplete, [], <<>>, :undefined}
  end
end
