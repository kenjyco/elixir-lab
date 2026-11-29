defmodule ElixirLab.MonitoredWorkerTest do
  use ExUnit.Case

  test "atomic spawn-monitor gives exact identities; result and normal DOWN are distinct" do
    {pid, ref} = ElixirLab.MonitoredWorker.start({:result, 42})
    unrelated = {:DOWN, make_ref(), :process, self(), :keep}
    send(self(), unrelated)

    try do
      assert is_pid(pid)
      assert is_reference(ref)
      assert ElixirLab.MonitoredWorker.ready(pid) == :ok
      assert ElixirLab.MonitoredWorker.go(pid) == :ok
      assert ElixirLab.MonitoredWorker.result(pid) == 42
      assert ElixirLab.MonitoredWorker.down(pid, ref) == :normal
      refute Process.alive?(pid)
    after
      assert ElixirLab.MonitoredWorker.stop(pid, ref) == :ok
    end

    assert_receive ^unrelated, 1000
  end

  test "chosen abnormal reason is observed without terminating the caller" do
    {pid, ref} = ElixirLab.MonitoredWorker.start({:fail, {:chosen_failure, 7}})
    caller = self()

    try do
      assert ElixirLab.MonitoredWorker.ready(pid) == :ok
      assert ElixirLab.MonitoredWorker.go(pid) == :ok
      assert ElixirLab.MonitoredWorker.down(pid, ref) == {:chosen_failure, 7}
      assert self() == caller
      assert Process.alive?(caller)
      refute Process.alive?(pid)
    after
      assert ElixirLab.MonitoredWorker.stop(pid, ref) == :ok
    end
  end

  test "demonitor live worker before go; independent witness proves eventual death" do
    {pid, ref} = ElixirLab.MonitoredWorker.start({:result, :released})
    witness = Process.monitor(pid)
    unrelated = {:DOWN, make_ref(), :process, self(), :keep}
    send(self(), unrelated)

    try do
      assert witness != ref
      assert ElixirLab.MonitoredWorker.ready(pid) == :ok
      assert Process.alive?(pid)
      assert Process.demonitor(ref, [:flush]) == true
      assert Process.demonitor(ref, [:flush]) == true
      # The worker remains at its barrier, not stopped by demonitoring.
      assert ElixirLab.MonitoredWorker.go(pid) == :ok
      assert ElixirLab.MonitoredWorker.result(pid) == :released
      assert ElixirLab.MonitoredWorker.down(pid, witness) == :normal
      refute Process.alive?(pid)
      # This zero-wait check follows proven death and demonitor's guarantee;
      # it does not infer worker cleanup from a short timed absence.
      # refute_receive fails if this pattern is found within the given bound.
      refute_receive {:DOWN, ^ref, :process, ^pid, _reason}, 0
    after
      assert ElixirLab.MonitoredWorker.stop(pid, ref) == :ok
      Process.demonitor(witness, [:flush])
    end

    assert_receive ^unrelated, 1000
  end

  test "flush removes an already queued owned DOWN but retains unrelated traffic" do
    {pid, ref} = ElixirLab.MonitoredWorker.start({:result, :done})
    unrelated = {:DOWN, make_ref(), :process, self(), :keep}
    send(self(), unrelated)

    try do
      assert ElixirLab.MonitoredWorker.ready(pid) == :ok
      assert ElixirLab.MonitoredWorker.go(pid) == :ok
      assert ElixirLab.MonitoredWorker.result(pid) == :done
      # DOWN can still be in transit, so use receive to establish arrival, then
      # put that exact owned notification back to exercise flush deterministically.
      assert_receive down = {:DOWN, ^ref, :process, ^pid, :normal}, 1000
      send(self(), down)
      assert Process.demonitor(ref, [:flush]) == true
      assert Process.demonitor(ref, [:flush]) == true
      refute_receive {:DOWN, ^ref, :process, ^pid, _reason}, 0
    after
      assert ElixirLab.MonitoredWorker.stop(pid, ref) == :ok
    end

    assert_receive ^unrelated, 1000
  end

  test "failed assertion cleanup normally stops a still-held owned worker" do
    {pid, ref} = ElixirLab.MonitoredWorker.start({:fail, :must_not_run})
    unrelated = {:unrelated, make_ref(), :keep}
    send(self(), unrelated)

    assert_raise ExUnit.AssertionError, fn ->
      try do
        assert ElixirLab.MonitoredWorker.ready(pid) == :ok
        assert false
      after
        assert ElixirLab.MonitoredWorker.stop(pid, ref) == :ok
      end
    end

    refute Process.alive?(pid)
    refute_receive {:DOWN, ^ref, :process, ^pid, _reason}, 0
    assert_receive ^unrelated, 1000
    assert Process.info(self(), :messages) == {:messages, []}
  end
end
