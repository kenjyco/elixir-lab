defmodule Lesson036 do
  # A tiny echo server, not a generic RPC layer. Input: no arguments. Output:
  # a fresh PID owned by this caller. Only this controlled owner sends requests.
  def start do
    owner = self()
    spawn(fn -> loop(owner) end)
  end

  # make_ref/0 takes no arguments and returns a reference value: an opaque,
  # practically unique correlation token, not a number to increment or parse.
  # Each call creates a fresh token; retain it to identify that operation later.
  # https://hexdocs.pm/elixir/1.19.5/Kernel.html#make_ref/0
  # Input: server PID and any echo payload. Output: its reference, WITHOUT waiting.
  # The envelope is {caller_pid, reference, request}; {:echo, payload} names the
  # operation. send/2 returns the message, not evidence that it was processed.
  def request(server, payload) do
    ref = make_ref()
    send(server, {self(), ref, {:echo, payload}})
    ref
  end

  # Input: server PID and a previously returned reference. Output: the original
  # echo payload. Pins require BOTH identities in {server_pid, ref, reply}.
  # No catch-all clause: other requests' replies and unrelated traffic stay in
  # the mailbox, unchanged. Selection order need not be request/arrival order.
  # This finite deadline is a test safety guard, not a timeout recovery policy.
  def await(server, ref) do
    receive do
      {^server, ^ref, {:echo, payload}} -> payload
    after
      1000 -> raise "echo reply did not arrive"
    end
  end

  # Stop has its own correlation token and acknowledgement. :ok means the stop
  # clause ran, NOT that process termination has already been observed. A driver
  # can monitor the PID separately to verify actual exit.
  def stop(server) do
    ref = make_ref()
    send(server, {self(), ref, :stop})

    receive do
      {^server, ^ref, :stopped} -> :ok
    after
      1000 -> raise "echo stop acknowledgement did not arrive"
    end
  end

  # The owner pin selects this one caller. Each echo returns exactly its request
  # token and payload; tail recursion handles the next message without state.
  # The stop branch returns rather than recursing. Idle expiry bounds an orphan's
  # lifetime if the owner fails or forgets cleanup; it is not cancellation.
  # is_reference/1 is a type check, allowed in guards like is_integer/1.
  defp loop(owner) do
    receive do
      {^owner, ref, {:echo, payload}} when is_reference(ref) ->
        send(owner, {self(), ref, {:echo, payload}})
        loop(owner)

      {^owner, ref, :stop} when is_reference(ref) ->
        send(owner, {self(), ref, :stopped})
        :finished
    after
      5000 -> :idle_stop
    end
  end

  # References solve correlation: which operation does this reply describe?
  # They do NOT authenticate a sender, cancel work, or prove exactly-once
  # execution. Even a PID field is data, not proof of who sent a message.
  # Fresh references are normally chosen to avoid accidental token collisions.
  # Overlapping requests expose why Goal035's PID/operation-only replies are
  # insufficient; retries, deduplication and timeout recovery are separate work.
end
