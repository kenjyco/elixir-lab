# From the repository root:
# (cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/037-timeouts.exs)
server = ElixirLab.DelayedReplyCounter.start(0)

# The caller is client AND coordinator. try/after runs cleanup even if a match
# fails; stop releases/drains this server's held or already-queued replies.
try do
  IO.puts("Baseline: application confirmed BEFORE the client starts waiting")
  ref = ElixirLab.DelayedReplyCounter.add(server, 5)
  5 = ElixirLab.DelayedReplyCounter.read(server)
  :timeout = result = ElixirLab.DelayedReplyCounter.await(server, ref, 10)
  IO.inspect(result, label: "client wait")
  5 = state = ElixirLab.DelayedReplyCounter.read(server)
  IO.inspect(state, label: "state despite timeout (reply still held)")

  # Release happens ONLY AFTER timeout and the responsive state query.
  :ok = ElixirLab.DelayedReplyCounter.release(server, ref)
  {:ok, 5} = late = ElixirLab.DelayedReplyCounter.await(server, ref, 1000)
  IO.inspect(late, label: "late reply selected under original reference")

  IO.puts("Changed: retry the same logical +5 without deduplication")
  retry_ref = ElixirLab.DelayedReplyCounter.add(server, 5)
  true = retry_ref != ref
  10 = state = ElixirLab.DelayedReplyCounter.read(server)
  IO.inspect(state, label: "second application")
  :ok = ElixirLab.DelayedReplyCounter.release(server, retry_ref)
  {:ok, 10} = ElixirLab.DelayedReplyCounter.await(server, retry_ref, 1000)
after
  :ok = ElixirLab.DelayedReplyCounter.stop(server)
end

# On the fresh server, use release as a queued-reply barrier before the wait.
fresh = ElixirLab.DelayedReplyCounter.start(0)

try do
  IO.puts("Contrast: fresh run, reply queued BEFORE the client wait")
  ref = ElixirLab.DelayedReplyCounter.add(fresh, 5)
  :ok = ElixirLab.DelayedReplyCounter.release(fresh, ref)
  {:ok, 5} = reply = ElixirLab.DelayedReplyCounter.await(fresh, ref, 10)
  IO.inspect(reply, label: "reply before wait deadline")
  5 = ElixirLab.DelayedReplyCounter.read(fresh)
after
  :ok = ElixirLab.DelayedReplyCounter.stop(fresh)
end
