defmodule ElixirLab.TraversalMarkersTest do
  use ExUnit.Case

  # import makes capture_io/1 available without a module prefix.
  # It runs a zero-argument fn and returns stdout as a binary, NOT the fn's
  # result. Assert returned values INSIDE the capture, then assert exact IO
  # outside. Exact strings check both callback counts and traversal order.
  # https://hexdocs.pm/ex_unit/1.19.5/ExUnit.CaptureIO.html#capture_io/1
  import ExUnit.CaptureIO

  test "eager mapping doubles all four values before taking two" do
    output =
      capture_io(fn ->
        mapped = ElixirLab.TraversalMarkers.eager_double([1, 2, 3, 4])
        assert mapped == [2, 4, 6, 8]
        assert Enum.take(mapped, 2) == [2, 4]
      end)

    assert output == "double: 1\ndouble: 2\ndouble: 3\ndouble: 4\n"
  end

  test "construction is silent and the later take doubles only two values" do
    # Nested captures isolate construction from consumption without asserting
    # any private Stream representation. The inner capture takes the markers;
    # the outer one would catch any work done during construction itself.
    construction_output =
      capture_io(fn ->
        stream = ElixirLab.TraversalMarkers.lazy_double([1, 2, 3, 4])

        consumption_output =
          capture_io(fn ->
            assert Enum.take(stream, 2) == [2, 4]
          end)

        assert consumption_output == "double: 1\ndouble: 2\n"
      end)

    assert construction_output == ""
  end

  test "taking zero produces no callbacks even on a fresh stream" do
    output =
      capture_io(fn ->
        stream = ElixirLab.TraversalMarkers.lazy_double([1, 2, 3, 4])
        assert Enum.take(stream, 0) == []
      end)

    assert output == ""
  end

  test "enumerating the same stream twice repeats work rather than caching" do
    stream = ElixirLab.TraversalMarkers.lazy_double([1, 2, 3, 4])

    first_output =
      capture_io(fn ->
        assert Enum.take(stream, 2) == [2, 4]
      end)

    second_output =
      capture_io(fn ->
        assert Enum.take(stream, 2) == [2, 4]
      end)

    assert first_output == "double: 1\ndouble: 2\n"
    assert second_output == "double: 1\ndouble: 2\n"
  end

  test "an infinite increasing stream is consumed only by a finite take" do
    assert Stream.iterate(1, fn number -> number + 1 end) |> Enum.take(3) == [1, 2, 3]
  end
end
