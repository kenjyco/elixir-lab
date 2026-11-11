defmodule Lesson040Test do
  use ExUnit.Case, async: false
  # import makes capture_log/1 callable without its module prefix.
  import ExUnit.CaptureLog

  test "direct and async return the same squares with Task metadata" do
    assert [Lesson040.square(2), Lesson040.square(3)] == [4, 9]
    assert Lesson040.async_squares() == {{true, true, true}, [4, 9]}
  end

  test "lazy stream is not a collected list and preserves input order" do
    stream = Lesson040.square_stream()
    refute is_list(stream)
    assert Enum.to_list(stream) == [{:ok, 1}, {:ok, 4}, {:ok, 9}]
  end

  test "independent start/finish acknowledgements prove overlap and bound" do
    probe = Lesson040.observed_stream()
    assert probe.results == [{:ok, 1}, {:ok, 4}, {:ok, 9}]
    assert probe.first_completed == 2
    assert [{:start, a}, {:start, b}, {:finish, finished_first} | _] = probe.trace
    assert a != b
    assert finished_first in [a, b]

    {active, finished, peak} =
      Enum.reduce(probe.trace, {[], [], 0}, fn
        {:start, pid}, {active, finished, peak} ->
          refute pid in active
          refute pid in finished
          active = [pid | active]
          assert length(active) <= 2
          {active, finished, max(peak, length(active))}

        {:finish, pid}, {active, finished, peak} ->
          assert pid in active
          {Enum.filter(active, fn other -> other != pid end), [pid | finished], peak}
      end)

    assert length(active) == 0
    assert length(finished) == 3
    assert peak == 2
    # All jobs returned only after their finish acknowledgement. The stream
    # consumer has been awaited/shut down before assertions execute here.
    Enum.each(finished, fn pid -> refute Process.alive?(pid) end)
  end

  test "nil yield is followed by shutdown, independently witnessed" do
    assert Lesson040.timeout_probe() == %{yielded: nil, shutdown: nil, death: :shutdown}
  end

  test "async failure propagates only within the isolated linked pair" do
    # Capture only this intentional crash's log, not global logger suppression.
    # Monitor reasons, not log ordering/stack formatting, prove propagation.
    log =
      capture_log(fn ->
        assert Lesson040.crash_probe() == %{task: :goal040_crash, caller: :goal040_crash}
      end)

    assert log =~ "goal040_crash"
  end

  test "probes leave unrelated caller messages alone" do
    marker = make_ref()
    send(self(), {:unrelated, marker})
    Lesson040.async_squares()
    Lesson040.observed_stream()
    Lesson040.timeout_probe()
    assert_receive {:unrelated, ^marker}
    refute_receive {:DOWN, _, :process, _, _}, 0
  end
end
