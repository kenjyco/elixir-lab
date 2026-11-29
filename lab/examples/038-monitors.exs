# From the repository root:
# (cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/038-monitors.exs)
# The result is an application message. The monitor separately tells its owner
# how the worker exited in {:DOWN, ref, :process, pid, reason}.
IO.puts("Baseline: application result, then separately observed normal death")
{pid, ref} = ElixirLab.MonitoredWorker.start({:result, 42})

try do
  :ok = ElixirLab.MonitoredWorker.ready(pid)
  :ok = ElixirLab.MonitoredWorker.go(pid)
  42 = value = ElixirLab.MonitoredWorker.result(pid)
  IO.inspect(value, label: "application result")
  :normal = reason = ElixirLab.MonitoredWorker.down(pid, ref)
  IO.inspect(reason, label: "DOWN reason (not the function's return value)")
after
  :ok = ElixirLab.MonitoredWorker.stop(pid, ref)
end

IO.puts("Changed: unlinked worker exits abnormally; caller continues")
{pid, ref} = ElixirLab.MonitoredWorker.start({:fail, :chosen_failure})

try do
  :ok = ElixirLab.MonitoredWorker.ready(pid)
  :ok = ElixirLab.MonitoredWorker.go(pid)
  :chosen_failure = reason = ElixirLab.MonitoredWorker.down(pid, ref)
  IO.inspect(reason, label: "DOWN reason")
  IO.puts("monitoring caller is still running")
after
  :ok = ElixirLab.MonitoredWorker.stop(pid, ref)
end

IO.puts("Separate live worker: remove one monitor BEFORE release")
{pid, ref} = ElixirLab.MonitoredWorker.start({:result, :released})
# Process.monitor(pid) returns another reference for an independent witness.
witness = Process.monitor(pid)

try do
  :ok = ElixirLab.MonitoredWorker.ready(pid)
  true = Process.alive?(pid)
  # alive? is only a local snapshot; the ready/go protocol controls this case.
  # [:flush] is a one-element list containing the atom :flush. demonitor turns
  # observation off, then removes one queued five-tuple with this reference in
  # its second field, if present. Other mailbox traffic stays in place.
  # Use the reference belonging to the monitor you intend to remove.
  true = Process.demonitor(ref, [:flush])
  true = Process.demonitor(ref, [:flush])
  # true even when already removed: this return value is NOT a liveness test.
  :ok = ElixirLab.MonitoredWorker.go(pid)
  :released = ElixirLab.MonitoredWorker.result(pid)
  :normal = ElixirLab.MonitoredWorker.down(pid, witness)

  # Termination is now proved by the witness, not inferred from a short silence.
  # after 0 inspects the mailbox without waiting. Demonitor's contract rules out
  # a future notification for ref; exact matching leaves other traffic intact.
  receive do
    {:DOWN, ^ref, :process, ^pid, _reason} -> raise "removed monitor left a DOWN"
  after
    0 -> IO.puts("witness observed normal death; removed reference has no DOWN")
  end
after
  :ok = ElixirLab.MonitoredWorker.stop(pid, ref)
  Process.demonitor(witness, [:flush])
end
