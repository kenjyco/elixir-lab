# From the repository root:
# (cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/033-first-process.exs)
# The parent sends the child a request and receives the child's result.

parent = self()
IO.inspect(parent, label: "caller PID (varies by run)")
IO.inspect(ElixirLab.OneShotCalculation.identity() == parent, label: "direct call is caller")

# Each iteration runs in the caller. The child captures number, rebinds its
# own copy to number + 3, and sends that value explicitly back to the caller.
Enum.each([{"Baseline: 2 + 3", 2}, {"Changed: 10 + 3", 10}], fn {label, number} ->
  IO.puts(label)
  child = ElixirLab.OneShotCalculation.spawn_add(number)

  # The request goes to this child. The tuple tells it where to send its
  # result. The PID in the tuple does not authenticate the sender.
  send(child, {:calculate, parent})

  IO.inspect(child, label: "spawn returned PID, not child's function return")
  IO.inspect(child != parent, label: "child differs from caller")

  result =
    receive do
      {:calculated, ^child, value} -> value
    after
      1000 -> raise "child result did not arrive within the safety deadline"
    end

  IO.inspect(result, label: "explicitly delivered result")
  IO.inspect(number, label: "parent binding after child's rebind")
end)

# Only the caller prints: no scheduler-dependent child/parent print ordering.
# :discarded_return is the child's final expression, not spawn's return or a
# second automatic reply. Receiving the explicit result does not prove child
# termination; separate lifetime observation is outside this lesson.
