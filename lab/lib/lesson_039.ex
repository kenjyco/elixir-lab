defmodule Lesson039 do
  # with_pair runs a small, scoped experiment. The caller is the OUTER
  # observer: it monitors, but is never linked to either fixture process.
  # Modes: :spawn_link, :monitor, or :trap_link. The callback gets exact PIDs,
  # monitor references and a fresh protocol token; its return value is returned.
  # try/after runs cleanup even when the callback raises an assertion failure.
  def with_pair(mode, reason, check)
      when mode in [:spawn_link, :monitor, :trap_link] do
    owner = self()
    token = make_ref()
    {parent, parent_ref} = spawn_monitor(fn -> parent(owner, token, mode, reason) end)

    try do
      {child, parent_child_ref} = message(parent, token, :ready)
      child_ref = Process.monitor(child)

      pair = %{
        parent: parent,
        parent_ref: parent_ref,
        child: child,
        child_ref: child_ref,
        parent_child_ref: parent_child_ref,
        token: token
      }

      try do
        send(parent, {token, :owned})
        :armed = message(parent, token, :armed)
        check.(pair)
      after
        # Fresh witnesses work even if check already consumed the original DOWN.
        stop(child, token)
        Process.demonitor(child_ref, [:flush])
      end
    after
      # The parent also owns child cleanup during startup, before the outer
      # observer has received its PID. There is no unowned startup interval.
      stop(parent, token)
      Process.demonitor(parent_ref, [:flush])
      drain(token, 8)
    end
  end

  # The child cannot exit deliberately before :release. The ack proves that
  # it processed release, not that either death notification has arrived.
  def release(pair) do
    send(pair.child, {pair.token, :release})
    :released = message(pair.child, pair.token, :ack)
    :ok
  end

  def message(pid, token, tag) do
    receive do
      {^pid, ^token, ^tag, value} -> value
    after
      1000 -> raise "missing #{tag} from fixture"
    end
  end

  def down(pid, ref) do
    receive do
      {:DOWN, ^ref, :process, ^pid, reason} -> reason
    after
      1000 -> raise "missing fixture DOWN"
    end
  end

  # A reply establishes that the parent processed a request AFTER the observed
  # child death. Process.alive? alone would only give a momentary snapshot.
  def ping(pair) do
    send(pair.parent, {pair.token, :ping})
    message(pair.parent, pair.token, :pong)
  end

  defp stop(pid, token) do
    witness = Process.monitor(pid)
    send(pid, {token, :stop})
    down(pid, witness)
    :ok
  end

  defp parent(owner, token, mode, reason) do
    if mode == :trap_link do
      # Process.flag(:trap_exit, true) affects ONLY the calling process and returns its old
      # value. after restores it here, never in the observer or test runner.
      previous = Process.flag(:trap_exit, true)

      try do
        own_child(owner, token, mode, reason)
      after
        Process.flag(:trap_exit, previous)
        # Process.info(pid, key) returns {key, value}, or nil for a dead PID.
        # Here the owning process reads back its restored flag before replying.
        {:trap_exit, restored} = Process.info(self(), :trap_exit)
        send(owner, {self(), token, :restored, restored})
      end
    else
      own_child(owner, token, mode, reason)
    end
  end

  defp own_child(owner, token, mode, reason) do
    parent = self()
    work = fn -> child(owner, parent, token, reason) end

    # spawn_link(work) atomically creates a process AND a bidirectional link.
    # Process.link links an existing PID and returns true. Our new child is
    # held at a barrier, so it cannot die before this explicit link is installed.
    child = if mode == :spawn_link, do: spawn_link(work), else: spawn(work)

    try do
      child_ref = Process.monitor(child)
      if mode == :trap_link, do: Process.link(child)
      :waiting = message(child, token, :child_ready)
      send(owner, {self(), token, :ready, {child, child_ref}})

      receive do
        {^token, :owned} ->
          send(owner, {self(), token, :armed, :armed})
          observe(owner, token, mode, child, child_ref)

        {^token, :stop} ->
          :ok
      after
        5000 -> :startup_expired
      end
    after
      # Normal stop messages, not forced exit signals. Every child also has a
      # finite idle guard in case its parent is unexpectedly lost.
      stop(child, token)
    end
  end

  defp observe(owner, token, mode, child, ref) do
    # Exact tuple matching: a DOWN identifies its monitor, entity type, PID and
    # reason; EXIT identifies the linked sender and reason (no monitor ref).
    event =
      receive do
        {:EXIT, ^child, reason} when mode == :trap_link ->
          {:EXIT, child, reason}

        {:DOWN, ^ref, :process, ^child, reason} when mode != :trap_link ->
          {:DOWN, ref, :process, child, reason}

        {^token, :stop} ->
          :stopped
      after
        5000 -> :observation_expired
      end

    if event != :stopped do
      send(owner, {self(), token, :event, event})

      receive do
        {^token, :ping} ->
          send(owner, {self(), token, :pong, :alive})

          receive do
            {^token, :stop} -> :ok
          after
            5000 -> :idle_expired
          end

        {^token, :stop} ->
          :ok
      after
        5000 -> :idle_expired
      end
    end
  end

  defp child(owner, parent, token, reason) do
    send(parent, {self(), token, :child_ready, :waiting})

    receive do
      {^token, :release} ->
        send(owner, {self(), token, :ack, :released})
        # exit(reason) stops THIS process with the chosen reason. :normal also models
        # ordinary function completion; the abnormal reason models failed work.
        exit(reason)

      {^token, :stop} ->
        :ok
    after
      5000 -> :idle_expired
    end
  end

  # At most eight protocol replies exist in this fixed two-process fixture.
  # Drain only this invocation's token, after both processes have died.
  defp drain(_token, 0), do: :ok

  defp drain(token, remaining) do
    receive do
      {_pid, ^token, _tag, _value} -> drain(token, remaining - 1)
    after
      0 -> :ok
    end
  end

  # Links express two-way fate, regardless of which process created the link:
  # an abnormal exit propagates with the same reason to a nontrapping peer.
  # :normal is ignored by an ordinary linked peer. Monitors are one-way
  # observation and never propagate the observed failure back to the observer.
  # Trapping converts a catchable signal to {:EXIT, sender, reason}; handling
  # this lifecycle message does NOT recover failed work or restart anything.
  # Process.exit(pid, :kill) is untrappable. It is not used here, even for cleanup.
end
