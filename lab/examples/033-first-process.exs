# From the repository root:
# (cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/033-first-process.exs)
# The parent sends the child a request and receives the child's result.

# self() returns the current process PID. Calling an ordinary function that
# returns self() stays in this same process; no child exists yet.
parent = self()
IO.inspect(parent, label: "caller PID (varies by run)")
IO.inspect(Lesson033.identity() == parent, label: "direct call is caller") # true

# Each iteration runs in the caller. The child captures number, rebinds its
# own copy to number + 3, and sends that value explicitly back to the caller.
Enum.each([{"Baseline: 2 + 3", 2}, {"Changed: 10 + 3", 10}], fn {label, number} ->
  IO.puts(label)
  child = Lesson033.spawn_add(number)

  # The request goes to this child. The tuple tells it where to send its
  # result. The PID in the tuple does not authenticate the sender.
  send(child, {:calculate, parent})

  IO.inspect(child, label: "spawn returned PID, not child's function return")
  # != checks that these two values differ.
  IO.inspect(child != parent, label: "child differs from caller") # true

  # receive waits for the result tuple. ^child requires the PID returned by
  # THIS spawn, rather than rebinding child to any incoming PID. The branch
  # value becomes result; after bounds the wait and raises if evidence is
  # missing. Neither this wait nor the child's handshake wait is infinite.
  result =
    receive do
      {:calculated, ^child, value} -> value
    after
      1000 -> raise "child result did not arrive within the safety deadline"
    end

  IO.inspect(result, label: "explicitly delivered result") # 5, then 13
  IO.inspect(number, label: "parent binding after child's rebind") # 2, then 10
end)

# Only the caller prints: no scheduler-dependent child/parent print ordering.
# :discarded_return is the child's final expression, not spawn's return or a
# second automatic reply. Receiving the explicit result does not prove child
# termination; separate lifetime observation is outside this lesson.
