defmodule Lesson037 do
  # One controlled owner is BOTH client and coordinator. The server holds at
  # most one reply, not a queue of jobs. Input: integer initial state; output:
  # owned PID. Only the finite sequences in this lesson are supported.
  def start(initial) when is_integer(initial) do
    owner = self()
    spawn(fn -> loop(owner, initial, nil) end)
  end

  # Input: server and integer addition. Output: fresh correlation reference,
  # but ONLY AFTER the coordinator receives evidence of application. This is
  # not the client reply: that remains held until release(server, ref) (or cleanup).
  def add(server, amount) when is_integer(amount) do
    ref = make_ref()
    send(server, {self(), ref, {:add, amount}})
    evidence(server, ref, :applied)
    ref
  end

  # receive's after expression is a duration in milliseconds. If no matching
  # reply is selected within that wait, return :timeout, NOT an operation
  # outcome. Existing/new nonmatching messages remain in the mailbox.
  # Pins correlate both server and ORIGINAL reference. A later call can select
  # the late reply using that same reference; timeout does not invalidate it.
  # Input: PID, reference, finite nonnegative milliseconds. Output: {:ok, state}
  # or :timeout. This is the timeout being taught, not a retry mechanism.
  # Underscores group digits; 4_294_967_295 is receive's largest finite timeout.
  # https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#receive/1
  def await(server, ref, milliseconds)
      when is_integer(milliseconds) and milliseconds >= 0 and milliseconds <= 4_294_967_295 do
    receive do
      {^server, ^ref, {:reply, state}} -> {:ok, state}
    after
      milliseconds -> :timeout
    end
  end

  # State queries stay responsive while a reply is held. Input: PID; output:
  # current integer. The separate reference cannot select an addition reply.
  def read(server) do
    ref = make_ref()
    send(server, {self(), ref, :read})
    evidence(server, ref, :state)
  end

  # Input: PID and held reference; output: :ok after a queued-reply barrier.
  # The server sends the client reply BEFORE this acknowledgement to the SAME
  # owner. Per-sender ordering means the reply is already in our mailbox when
  # :queued is selected. Thus the success case does not race the scheduler.
  def release(server, ref) do
    send(server, {self(), ref, :release})
    :ok = evidence(server, ref, :queued)
  end

  # try/after callers always use this, even after a failed assertion. Stop
  # releases any held reply, then sends a marker. Drain only this owned server's
  # protocol messages up to that marker (not arbitrary mailbox traffic). This
  # also handles an application/release acknowledgement left by a failed body.
  # :ok acknowledges the stop clause, not observed process termination.
  def stop(server) do
    ref = make_ref()
    send(server, {self(), ref, :stop})
    finish(server, ref)
  end

  # `tag in [...]` is a guard membership check against these four protocol
  # atoms; `_ref`/`_value` deliberately ignore fields of owned cleanup traffic.
  defp finish(server, stop_ref) do
    receive do
      {^server, ^stop_ref, :stopped} ->
        :ok

      {^server, _ref, {tag, _value}} when tag in [:applied, :reply, :queued, :state] ->
        finish(server, stop_ref)
    after
      1000 -> raise "timeout fixture stop marker did not arrive"
    end
  end

  # All other receive deadlines are finite failure guards, not timing evidence.
  defp evidence(server, ref, tag) do
    receive do
      {^server, ^ref, {^tag, value}} -> value
    after
      1000 -> raise "timeout fixture acknowledgement did not arrive"
    end
  end

  # nil means no held work; {ref, result} is the single pending reply. The
  # addition is performed BEFORE :applied is sent. Recursing with the updated
  # integer keeps reads available: we never block inside a release-only receive.
  defp loop(owner, state, pending) do
    receive do
      {^owner, ref, {:add, amount}} when pending == nil and is_integer(amount) ->
        next = state + amount
        send(owner, {self(), ref, {:applied, next}})
        loop(owner, next, {ref, next})

      {^owner, ref, :read} ->
        send(owner, {self(), ref, {:state, state}})
        loop(owner, state, pending)

      {^owner, ref, :release} when pending != nil ->
        # Match the pending reference too; correlation is not authorization.
        {^ref, result} = pending
        send(owner, {self(), ref, {:reply, result}})
        send(owner, {self(), ref, {:queued, :ok}})
        loop(owner, state, nil)

      {^owner, ref, :stop} ->
        case pending do
          nil -> :ok
          {held_ref, result} -> send(owner, {self(), held_ref, {:reply, result}})
        end

        send(owner, {self(), ref, :stopped})
        :finished
    after
      # Finite orphan-lifetime guard, not an operation deadline or rollback.
      5000 -> :idle_stop
    end
  end

  # A timeout normally bounds caller waiting, not server execution. References
  # identify replies; they do not cancel, reverse state, authorize, deduplicate,
  # or establish exactly-once execution. Repeating an addition here applies it
  # again. Safe retries need an explicit operation contract beyond correlation;
  # this tiny fixture deliberately implements neither retries nor persistence.
end
