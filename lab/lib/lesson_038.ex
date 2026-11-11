defmodule Lesson038 do
  # Input: {:result, value} or {:fail, reason}; output: {pid, monitor_ref}.
  # spawn_monitor/1 takes a zero-argument function and atomically spawns AND
  # monitors it. The caller observes the child; they are not linked. Installing
  # the monitor at creation avoids missing the original exit reason in a gap
  # between separate spawn and monitor calls.
  # Monitoring an already-dead PID instead reports :noproc, not its old reason.
  # https://hexdocs.pm/elixir/1.19.5/Kernel.html#spawn_monitor/1
  def start(action) do
    owner = self()
    spawn_monitor(fn -> worker(owner, action) end)
  end

  # Ready proves the worker reached its go/stop barrier. It cannot perform the
  # action until released. All waits here are finite failure guards, not timing
  # evidence. Pins match this exact PID; unrelated messages remain available.
  def ready(pid) do
    receive do
      {^pid, :ready} -> :ok
    after
      1000 -> raise "worker did not become ready"
    end
  end

  # Input: owned PID; output: :ok after acknowledgement of go. An ack proves
  # release was processed, NOT that the result arrived or the worker died.
  def go(pid) do
    send(pid, {self(), :go})

    receive do
      {^pid, :ack} -> :ok
    after
      1000 -> raise "worker did not acknowledge go"
    end
  end

  # An application result is an ordinary message, not a termination signal.
  # The worker's function return value is not automatically sent to its owner.
  def result(pid) do
    receive do
      {^pid, {:result, value}} -> value
    after
      1000 -> raise "worker result did not arrive"
    end
  end

  # Process.monitor(pid) creates an independent, one-way monitor and returns a
  # reference. Each monitor has its own notification, even for the same PID.
  # Every field of {:DOWN, ref, :process, pid, reason} matters:
  # :DOWN is the notification tag; ref identifies THIS monitor; :process is the
  # monitored entity type; pid identifies the target (we monitor PIDs, not names);
  # reason describes its exit, e.g. :normal for ordinary function return.
  # Input: exact PID/reference; output: exit reason, separately from any result.
  def down(pid, ref) do
    receive do
      {:DOWN, ^ref, :process, ^pid, reason} -> reason
    after
      1000 -> raise "worker DOWN did not arrive"
    end
  end

  # Scoped cleanup for this tiny fixture, including failed assertions. A fresh
  # witness observes termination even if the original monitor was removed or
  # its DOWN already consumed. A dead target yields :noproc. Stop only our PID,
  # normally, then flush only our original reference and drain our protocol.
  # try/after at each call site guarantees this cleanup runs on body failure.
  def stop(pid, ref) do
    witness = Process.monitor(pid)
    send(pid, {self(), :stop})
    down(pid, witness)
    Process.demonitor(ref, [:flush])
    drain(pid)
  end

  defp drain(pid) do
    receive do
      {^pid, tag} when tag in [:ready, :ack] -> drain(pid)
      {^pid, {:result, _value}} -> drain(pid)
    after
      0 -> :ok
    end
  end

  defp worker(owner, action) do
    send(owner, {self(), :ready})

    receive do
      {^owner, :go} ->
        send(owner, {self(), :ack})

        case action do
          {:result, value} ->
            send(owner, {self(), {:result, value}})
            :returned

          {:fail, reason} ->
            # This unlinked worker calls exit/1 with the chosen reason; it never
            # returns. This deliberate failure is not cleanup.
            exit(reason)
        end

      {^owner, :stop} ->
        :stopped
    after
      5000 -> :idle_stop
    end
  end

  # Process.alive?/1 takes a LOCAL PID and returns a momentary boolean snapshot
  # (a nonlocal PID raises ArgumentError). It cannot promise a later send/call
  # succeeds. Monitors provide death notification, not success, cancellation or
  # restart. Prefer them when lifetime matters independently of application
  # replies; a timeout alone, as in Goal037, cannot establish an outcome.
end
