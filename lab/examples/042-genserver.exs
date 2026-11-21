# Run from lab: MIX_BUILD_PATH=../../runs/mix-build mix run examples/042-genserver.exs
IO.puts("baseline: capacity 2, full rejection, then release and reserve")
{:ok, server} = Lesson042.start_link(2)

# try/after owns cleanup even if a match or diagnostic check fails.
try do
  IO.inspect(Lesson042.status(server), label: "initial status")
  IO.inspect(Lesson042.reserve(server), label: "first reservation")
  IO.inspect(Lesson042.reserve(server), label: "second reservation")
  IO.inspect(Lesson042.reserve(server), label: "third reservation")
  IO.inspect(Lesson042.status(server), label: "full status")
  :ok = Lesson042.release(server)
  # This call and the preceding cast come from the SAME sender. Their ordering
  # makes the call a barrier: release is processed before this reservation.
  IO.inspect(Lesson042.reserve(server), label: "reservation after release")

  IO.puts("changed: cast returns while server cannot process it")
  # :sys is an Erlang module. Its suspend call pauses ordinary messages while
  # system messages run, showing that release can return before its cast runs.
  # This is a diagnostic probe, not a production backpressure strategy.
  try do
    :ok = :sys.suspend(server, 1000)
    IO.inspect(Lesson042.release(server), label: "cast returned while suspended")
    # No sleeps or timed absence inference: suspension itself proves that the
    # ordinary cast has not been processed, despite returning :ok already.
  after
    # Always resume BEFORE the outer cleanup tries to stop the server, even
    # on failure. It is safe to resume an already-running server.
    :ok = :sys.resume(server, 1000)
  end

  IO.inspect(Lesson042.status(server), label: "same-sender call barrier after resume")

  IO.puts("failure: invalid capacity and malformed reservation preserve policy")
  IO.inspect(Lesson042.start_link(0), label: "invalid capacity (no server started)")
  IO.inspect(Lesson042.reserve(server, "one"), label: "malformed reservation")
  IO.inspect(Lesson042.status(server), label: "unchanged status after rejection")
  :ok = Lesson042.release(server)
  :ok = Lesson042.release(server)
  IO.inspect(Lesson042.status(server), label: "extra release at zero is harmless")
after
  # GenServer.stop waits for this server to terminate normally.
  if Process.alive?(server), do: GenServer.stop(server, :normal, 1000)
end

IO.inspect(Process.alive?(server), label: "owned server still alive")
# A GenServer call waits for a reply. A timeout exits the caller and leaves
# the operation's outcome uncertain. A cast can return :ok while its message
# is still waiting in the server's mailbox.
