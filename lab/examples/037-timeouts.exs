# From the repository root:
# (cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/037-timeouts.exs)
# Read Lesson037 for receive/after and the two distinct acknowledgements.
server = Lesson037.start(0)

# The caller is client AND coordinator. try/after runs cleanup even if a match
# fails; stop releases/drains this server's held or already-queued replies.
try do
  IO.puts("Baseline: application confirmed BEFORE the client starts waiting")
  ref = Lesson037.add(server, 5)
  5 = Lesson037.read(server)
  :timeout = result = Lesson037.await(server, ref, 10)
  IO.inspect(result, label: "client wait")
  5 = state = Lesson037.read(server)
  IO.inspect(state, label: "state despite timeout (reply still held)")

  # Release happens ONLY AFTER timeout and the responsive state query.
  :ok = Lesson037.release(server, ref)
  {:ok, 5} = late = Lesson037.await(server, ref, 1000)
  IO.inspect(late, label: "late reply selected under original reference")

  IO.puts("Changed: retry the same logical +5 without deduplication")
  retry_ref = Lesson037.add(server, 5)
  true = retry_ref != ref
  10 = state = Lesson037.read(server)
  IO.inspect(state, label: "second application")
  :ok = Lesson037.release(server, retry_ref)
  {:ok, 10} = Lesson037.await(server, retry_ref, 1000)
after
  :ok = Lesson037.stop(server)
end

# A separate fresh server: the success evidence does not depend on one process
# running faster than another. release/2 selects a queued acknowledgement sent
# AFTER the reply; the reply is already present before the client begins waiting.
fresh = Lesson037.start(0)

try do
  IO.puts("Contrast: fresh run, reply queued BEFORE the client wait")
  ref = Lesson037.add(fresh, 5)
  :ok = Lesson037.release(fresh, ref)
  {:ok, 5} = reply = Lesson037.await(fresh, ref, 10)
  IO.inspect(reply, label: "reply before wait deadline")
  5 = Lesson037.read(fresh)
after
  :ok = Lesson037.stop(fresh)
end

# The timeout reports only a wait outcome. The controlled barriers reveal what
# actually happened; a real timeout alone would not provide that knowledge.
