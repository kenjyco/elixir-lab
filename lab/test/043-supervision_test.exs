defmodule ElixirLab.RestartExperimentTest do
  use ExUnit.Case, async: true
  import ExUnit.CaptureLog
  alias ElixirLab.RestartExperiment.Counter

  test "stable specification, new PID, lost state and surviving supervisor" do
    # Capture only this intentional crash experiment, not the entire suite.
    log =
      capture_log(fn ->
        {supervisor, starter, replacement} =
          ElixirLab.RestartExperiment.with_tree(3, fn tree ->
            old = ElixirLab.RestartExperiment.ready(tree)
            assert Counter.get(old) == 0
            assert Counter.set(old, 5) == :ok
            assert Counter.get(old) == 5
            assert ElixirLab.RestartExperiment.crash(old) == :lesson043_crash
            refute Process.alive?(old)
            replacement = ElixirLab.RestartExperiment.ready(tree)
            assert replacement != old
            assert Counter.get(replacement) == 0

            assert Supervisor.which_children(tree.supervisor) ==
                     [{:counter, replacement, :worker, [Counter]}]

            assert Process.alive?(tree.supervisor)
            {tree.supervisor, tree.starter, replacement}
          end)

        # with_tree returns only after standard Supervisor.stop/3 and settlement.
        for pid <- [supervisor, starter, replacement], do: refute(Process.alive?(pid))
      end)

    assert log =~ "lesson043_crash"
  end

  test "successive replacements exceed one restart in the ten-second window" do
    log =
      capture_log(fn ->
        {supervisor, starter, first, second} =
          ElixirLab.RestartExperiment.with_tree(1, fn tree ->
            first = ElixirLab.RestartExperiment.ready(tree)
            assert ElixirLab.RestartExperiment.crash(first) == :lesson043_crash
            second = ElixirLab.RestartExperiment.ready(tree)
            assert second != first
            assert Counter.get(second) == 0
            assert ElixirLab.RestartExperiment.crash(second) == :lesson043_crash
            assert ElixirLab.RestartExperiment.down(tree.supervisor, tree.supervisor_ref) == :shutdown
            refute Process.alive?(first)
            refute Process.alive?(second)
            {tree.supervisor, tree.starter, first, second}
          end)

        for pid <- [supervisor, starter, first, second], do: refute(Process.alive?(pid))
      end)

    assert log =~ "lesson043_crash"
  end

  test "failed check still stops the owned tree and leaves unrelated traffic" do
    caller = self()
    marker = make_ref()
    send(caller, {marker, :unrelated})

    assert_raise ExUnit.AssertionError, fn ->
      ElixirLab.RestartExperiment.with_tree(3, fn tree ->
        child = ElixirLab.RestartExperiment.ready(tree)
        send(caller, {marker, :owned, tree.supervisor, tree.starter, child})
        flunk("intentional check failure")
      end)
    end

    assert_receive {^marker, :owned, supervisor, starter, child}
    for pid <- [supervisor, starter, child], do: refute(Process.alive?(pid))
    assert_receive {^marker, :unrelated}
  end

  test "failure before consuming readiness still settles startup and its messages" do
    caller = self()
    marker = make_ref()

    assert_raise ExUnit.AssertionError, fn ->
      ElixirLab.RestartExperiment.with_tree(3, fn tree ->
        [{:counter, child, :worker, [Counter]}] = Supervisor.which_children(tree.supervisor)
        send(caller, {marker, tree.supervisor, tree.starter, child, tree.token})
        flunk("intentional startup check failure")
      end)
    end

    assert_receive {^marker, supervisor, starter, child, token}
    for pid <- [supervisor, starter, child], do: refute(Process.alive?(pid))
    refute_receive {^token, :initialized, _}, 0
  end

  test "child specification spells out start MFA and restart policy" do
    observer = {self(), make_ref()}
    spec = ElixirLab.RestartExperiment.child_spec(observer)
    assert spec.id == :counter
    assert spec.start == {Counter, :start_link, [observer]}
    assert spec.restart == :permanent
  end
end
