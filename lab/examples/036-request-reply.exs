# From the repository root:
# (cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/036-request-reply.exs)
# Each request gets a fresh reference. The caller selects a reply by matching
# both the server PID in the tuple and that request's reference.
server = ElixirLab.CorrelatedEcho.start()

# try/after guarantees this owner's cleanup sends even if a match raises.
try do
  IO.puts("Baseline: two outstanding echoes, select the second reference first")
  first_ref = ElixirLab.CorrelatedEcho.request(server, {:first, "original payload"})
  second_ref = ElixirLab.CorrelatedEcho.request(server, {:second, 42})
  true = first_ref != second_ref
  IO.inspect(first_ref != second_ref, label: "references differ")

  # Send both requests before awaiting either reply.
  {:second, 42} = second = ElixirLab.CorrelatedEcho.await(server, second_ref)
  IO.inspect(second, label: "second reference selects")
  {:first, "original payload"} = first = ElixirLab.CorrelatedEcho.await(server, first_ref)
  IO.inspect(first, label: "first reference still selects")

  IO.puts("Changed: unrelated tagged reply is queued before the real request")
  # Queue a tuple with the server tag and a different reference before the real request.
  unrelated_ref = make_ref()
  unrelated = {server, unrelated_ref, {:echo, {:unrelated, "keep me"}}}
  send(self(), unrelated)
  real_ref = ElixirLab.CorrelatedEcho.request(server, {:real, "changed payload"})
  true = unrelated_ref != real_ref
  {:real, "changed payload"} = real = ElixirLab.CorrelatedEcho.await(server, real_ref)
  IO.inspect(real, label: "real reference selects")

  # Pin the entire original tuple to recover exactly what was queued, not just
  # something with a similar tag. There is no catch-all or mailbox flush.
  receive do
    ^unrelated -> IO.inspect(:unchanged, label: "unrelated reply recovered")
  after
    1000 -> raise "unrelated reply was lost"
  end

  :ok = ElixirLab.CorrelatedEcho.stop(server)
  IO.puts("Stop acknowledged (not a termination observation)")
after
  # Failure-path cleanup is narrowly addressed, nonblocking, and harmless if
  # normal stop already finished. The server's idle deadline is the fallback.
  send(server, {self(), make_ref(), :stop})
end
