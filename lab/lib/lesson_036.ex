defmodule ElixirLab.CorrelatedEcho do
  # The echo loop records its starting caller as the protocol owner.
  def start do
    owner = self()
    spawn(fn -> loop(owner) end)
  end

  # Return a fresh request reference immediately after sending the echo request.
  def request(server, payload) do
    ref = make_ref()
    send(server, {self(), ref, {:echo, payload}})
    ref
  end

  # Select the echo payload for this server and reference, leaving other messages queued.
  # A missing reply raises at the safety deadline.
  def await(server, ref) do
    receive do
      {^server, ^ref, {:echo, payload}} -> payload
    after
      1000 -> raise "echo reply did not arrive"
    end
  end

  # Stop has its own correlation token and acknowledgement. :ok means the stop
  # clause ran. To observe the server's exit, the caller can monitor its PID.
  def stop(server) do
    ref = make_ref()
    send(server, {self(), ref, :stop})

    receive do
      {^server, ^ref, :stopped} -> :ok
    after
      1000 -> raise "echo stop acknowledgement did not arrive"
    end
  end

  # Requests in this fixture carry the owner PID in the first field.
  # Idle expiry bounds the loop’s lifetime if the owner misses cleanup.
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
end
