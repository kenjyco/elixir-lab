defmodule Lesson040 do
  # The two tasks in async_squares each call square in their own process.
  # Their owner collects the returned integers.
  # https://hexdocs.pm/elixir/1.19.5/Task.html
  def square(n) when is_integer(n), do: n * n

  # Two independent calculations, not a speed comparison. Task.async takes a
  # zero-arity closure. %Task{} is a struct: owner is the calling PID, pid is
  # the worker, ref is its monitor/result correlation reference (not a result).
  # Only the owner may await; Task.await returns the value, once. Its finite
  # timeout EXITS the caller, unlike yield's nil. Links propagate failures.
  def async_squares do
    first = Task.async(fn -> square(2) end)

    # try/after guarantees the after block on ordinary return or exception;
    # it is scoped cleanup, not rescue or failure isolation.
    try do
      second = Task.async(fn -> square(3) end)

      try do
        metadata = {first.owner == self(), first.pid != self(), is_reference(first.ref)}
        {metadata, [Task.await(first, 1000), Task.await(second, 1000)]}
      after
        Task.shutdown(second, 1000)
      end
    after
      # after runs even if a check raises. shutdown also tolerates an already
      # consumed task (:noproc); it does not await a result a second time.
      Task.shutdown(first, 1000)
    end
  end

  # Final keyword argument brackets are omitted: these are ordinary options.
  # This fixed finite input bounds ALL input too. max_concurrency only bounds
  # running tasks, not an arbitrary upstream queue or ordered result buffer.
  # Construction is lazy; Enum.to_list drives execution, yielding {:ok, value}.
  # ordered: true buffers later results if an earlier input is still running;
  # it does NOT order execution. Re-enumeration repeats work, not cached values.
  def square_stream do
    stream(fn n -> square(n) end)
  end

  defp stream(work) do
    Task.async_stream([1, 2, 3], work, max_concurrency: 2, ordered: true, timeout: 5000)
  end

  # A tiny fixture, not a scheduler: three jobs, start/finish acknowledgements.
  # Measured work interval: observer acknowledges :start through observer
  # acknowledging :finish. Each job waits for both acknowledgements. This
  # includes the release barrier and arithmetic, not process startup/teardown.
  # Holding both first jobs before releasing either proves overlap without
  # clocks. The full event trace lets a reader independently recount intervals.
  def observed_stream do
    observer = self()
    token = make_ref()
    lazy = stream(fn n -> observed_square(observer, token, n) end)
    # No consumer exists yet: no callback can have sent a start marker.
    receive do
      {^token, :start, _pid, _n} -> raise "stream ran during construction"
    after
      0 -> :ok
    end

    consumer = Task.async(fn -> Enum.to_list(lazy) end)

    try do
      first_start = started(token)
      second_start = started(token)
      # sort_by orders this two-item list by the callback result (input n),
      # without claiming an arrival order between the independent jobs.
      [{a, 1}, {b, 2}] = Enum.sort_by([first_start, second_start], fn {_pid, n} -> n end)
      # Both start acknowledgements precede either release. Finish the second
      # first deliberately; ordered output must still follow [1, 2, 3].
      witness = Process.monitor(b)

      trace =
        try do
          send(b, {token, :release})
          {first_pid, _} = first_start
          {second_pid, _} = second_start
          events = finish_second(token, b, [{:start, first_pid}, {:start, second_pid}])
          # Observe actual job-2 termination before releasing job 1: its result
          # must wait for input order, not merely finish the arithmetic first.
          :normal = down(b, witness)
          events
        after
          Process.demonitor(witness, [:flush])
        end

      send(a, {token, :release})
      trace = remaining(token, 6 - length(trace), trace)
      results = Task.await(consumer, 1000)
      %{results: results, trace: trace, first_completed: 2}
    after
      # Stopping the consumer stops its linked stream machinery and jobs.
      Task.shutdown(consumer, 1000)
      drain(token, 6)
    end
  end

  defp observed_square(observer, token, n) do
    send(observer, {token, :start, self(), n})
    wait(token, :start_ack)
    wait(token, :release)
    value = square(n)
    send(observer, {token, :finish, self(), n})
    wait(token, :finish_ack)
    value
  end

  defp started(token) do
    {pid, n} = event(token, :start)
    send(pid, {token, :start_ack})
    {pid, n}
  end

  # Do not selectively skip extra starts while awaiting job 2's finish: an
  # unexpected third start is acknowledged and appears in the trace as well.
  # Thus the observer does not itself impose a two-interval admission limit.
  defp finish_second(token, second, trace) do
    receive do
      {^token, :start, pid, _n} ->
        send(pid, {token, :start_ack})
        send(pid, {token, :release})
        finish_second(token, second, trace ++ [{:start, pid}])

      {^token, :finish, pid, _n} ->
        send(pid, {token, :finish_ack})
        trace = trace ++ [{:finish, pid}]
        if pid == second, do: trace, else: finish_second(token, second, trace)
    after
      1000 -> raise "missing second job finish"
    end
  end

  defp remaining(_token, 0, trace), do: trace

  defp remaining(token, count, trace) do
    receive do
      {^token, :start, pid, _n} ->
        send(pid, {token, :start_ack})
        send(pid, {token, :release})
        remaining(token, count - 1, trace ++ [{:start, pid}])

      {^token, :finish, pid, _n} ->
        send(pid, {token, :finish_ack})
        remaining(token, count - 1, trace ++ [{:finish, pid}])
    after
      1000 -> raise "missing stream barrier"
    end
  end

  # Task.yield returns {:ok, value}, {:exit, reason} in applicable cases, or nil
  # while leaving the monitor active. nil is not cancellation or failure.
  # This task never traps exits. shutdown(task, 1000) sends :shutdown and waits;
  # its fallback kills a task that ignores shutdown. We do not rely
  # on that fallback: an independent monitor must report exactly :shutdown.
  def timeout_probe do
    owner = self()
    token = make_ref()

    task =
      Task.async(fn ->
        send(owner, {token, :held, self(), :ready})
        wait(token, :never_released)
      end)

    witness = Process.monitor(task.pid)

    try do
      event(token, :held)
      yielded = Task.yield(task, 0)
      shutdown = Task.shutdown(task, 1000)
      %{yielded: yielded, shutdown: shutdown, death: down(task.pid, witness)}
    after
      Task.shutdown(task, 1000)
      Process.demonitor(witness, [:flush])
      drain(token, 1)
    end
  end

  # The outer caller monitors but is NOT linked to the isolated Task owner.
  # Knowing/monitoring the child PID before release prevents a :noproc race.
  # The owner calls await; its link propagates the exact
  # :goal040_crash reason. Task's expected error log remains visible.
  def crash_probe do
    observer = self()
    token = make_ref()

    {caller, caller_ref} =
      spawn_monitor(fn ->
        task =
          Task.async(fn ->
            wait(token, :crash)
            exit(:goal040_crash)
          end)

        try do
          send(observer, {token, :task, task.pid, :ready})
          Task.await(task, 5000)
        after
          # On an untrapped linked exit the VM terminates the owner directly;
          # no after clause can recover it. The linked task has already died.
          Task.shutdown(task, 1000)
        end
      end)

    try do
      {pid, :ready} = event(token, :task)
      ref = Process.monitor(pid)

      try do
        send(pid, {token, :crash})
        %{task: down(pid, ref), caller: down(caller, caller_ref)}
      after
        # Even if observation fails, witness the known child's death as well
        # as its owner's. Owner death alone is not a child-death receipt.
        child_witness = Process.monitor(pid)

        try do
          stop_caller(caller)
          down(pid, child_witness)
        after
          Process.demonitor(child_witness, [:flush])
          Process.demonitor(ref, [:flush])
        end
      end
    after
      # Also covers failure before the task PID reaches the observer.
      stop_caller(caller)
      Process.demonitor(caller_ref, [:flush])
      drain(token, 1)
    end
  end

  # This owned, unlinked caller does not trap exits. Its abnormal shutdown
  # propagates to any still-held linked task; no forced-kill fallback is used.
  defp stop_caller(caller) do
    witness = Process.monitor(caller)
    Process.exit(caller, :shutdown)
    down(caller, witness)
  end

  defp event(token, tag) do
    receive do
      {^token, ^tag, pid, value} -> {pid, value}
    after
      1000 -> raise "missing #{tag} barrier"
    end
  end

  defp wait(token, tag) do
    receive do
      {^token, ^tag} -> :ok
    after
      4000 -> exit(:goal040_barrier_expired)
    end
  end

  defp down(pid, ref) do
    receive do
      {:DOWN, ^ref, :process, ^pid, reason} -> reason
    after
      1000 -> raise "missing Task probe DOWN"
    end
  end

  defp drain(_token, 0), do: :ok

  defp drain(token, count) do
    receive do
      {^token, _tag, _pid, _value} -> drain(token, count - 1)
    after
      0 -> :ok
    end
  end

  # Compared with raw send/receive, Task supplies result correlation, ownership,
  # monitoring and linked lifetime handling. Our barriers are only evidence;
  # ordinary independent jobs need just async/await or async_stream. Direct
  # calls remain simplest for tiny squares; no throughput improvement is claimed.
  # Async is an extension of its caller, NOT failure isolation. A requirement
  # for independent failure handling would need a different lifecycle design.
end
