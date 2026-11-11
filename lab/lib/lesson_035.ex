defmodule Lesson035 do
  # Input: an integer initial value. Output: a fresh counter PID.
  # Capture the caller before spawn: only this one controlled owner sends
  # requests. Each operation must finish before the owner starts the next.
  # No request references, concurrent clients, or retry protocol are provided.
  def start(initial) when is_integer(initial) do
    owner = self()
    spawn(fn -> loop(owner, initial) end)
  end

  # Input: counter PID and an addition. Output: {:ok, updated_integer}, or
  # {:error, :not_integer}. send/2 returns the sent message, not completion;
  # the explicit reply below acknowledges that the loop handled the operation.
  def add(counter, amount) do
    send(counter, {:add, self(), amount})
    await(counter, :add)
  end

  # Input: counter PID. Output: its current integer, delivered by a message.
  def read(counter) do
    send(counter, {:read, self()})
    await(counter, :read)
  end

  # Input: counter PID. Output: :ok acknowledging the stop clause was reached.
  # The child still has to return: this acknowledgement is NOT proof of exit.
  # A driver can independently verify termination with a parent-side monitor.
  def stop(counter) do
    send(counter, {:stop, self()})
    await(counter, :stop)
  end

  # Replies use {counter_pid, operation, result}. Pins require the particular
  # counter and operation; unrelated mailbox messages remain queued. PID tags
  # suffice only for our one-owner, sequential demonstration, not overlapping
  # requests. A missing reply raises after 1000 ms; that does not roll back work.
  defp await(counter, operation) do
    receive do
      {^counter, ^operation, result} -> result
    after
      1000 -> raise "counter reply did not arrive"
    end
  end

  # defp makes this helper private. Each receive handles one owner message.
  # A guard selects integer additions before the unguarded rejection clause.
  # Every continuing branch calls loop/2 as its LAST expression (tail position):
  # no work waits for that recursive call to return, so loop iterations do not
  # accumulate pending returns. The stop/idle branches return without recursing.
  # https://www.erlang.org/doc/system/eff_guide_processes.html
  defp loop(owner, state) do
    receive do
      {:add, ^owner, amount} when is_integer(amount) ->
        next_state = state + amount
        send(owner, {self(), :add, {:ok, next_state}})
        loop(owner, next_state)

      {:add, ^owner, _amount} ->
        send(owner, {self(), :add, {:error, :not_integer}})
        loop(owner, state)

      {:read, ^owner} ->
        send(owner, {self(), :read, state})
        loop(owner, state)

      {:stop, ^owner} ->
        send(owner, {self(), :stop, :ok})
        :finished
    after
      # A finite idle safety lifecycle if the owner fails or forgets cleanup.
      # This resets on each handled request; it is not persistence or rollback.
      5000 -> :idle_stop
    end
  end

  # The process owns a sequence of immutable values: 0 -> 2 -> 5. Addition
  # creates a new integer passed to the NEXT invocation; it never mutates the
  # old integer or the caller's binding. Immutable data does not forbid state.
  # The receive loop serializes updates, reads and rejection. Raw loops expose
  # ownership and lifecycle obligations; standard OTP facilities come later
  # to handle those mechanics, rather than growing this into a server framework.
end
