# From the repository root:
# (cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/035-process-state.exs)
# Read ElixirLab.SequentialCounter for the protocol, tail recursion and finite safety deadlines.
original = 0
first = ElixirLab.SequentialCounter.start(original)
second = ElixirLab.SequentialCounter.start(10)

# try do runs the body; after runs cleanup whether the body succeeds or raises.
# Unlike receive's after timeout, this after is an unconditional cleanup block.
# It runs in this same process, so cleanup still uses the original owner PID.
try do
  IO.puts("Baseline: initial 0, add 2 then 3")
  0 = ElixirLab.SequentialCounter.read(first)
  {:ok, 2} = result = ElixirLab.SequentialCounter.add(first, 2)
  IO.inspect(result, label: "first add 2")
  {:ok, 5} = result = ElixirLab.SequentialCounter.add(first, 3)
  IO.inspect(result, label: "first add 3")
  5 = value = ElixirLab.SequentialCounter.read(first)
  IO.inspect(value, label: "first read")
  IO.inspect(original, label: "parent's original (unchanged)")
  0 = original

  IO.puts("Changed: independent counter at 10, add -1")
  10 = ElixirLab.SequentialCounter.read(second)
  {:ok, 9} = result = ElixirLab.SequentialCounter.add(second, -1)
  IO.inspect(result, label: "second add -1")
  9 = value = ElixirLab.SequentialCounter.read(second)
  IO.inspect(value, label: "second read")
  5 = value = ElixirLab.SequentialCounter.read(first)
  IO.inspect(value, label: "first remains")

  IO.puts("Rejected: noninteger addition leaves state unchanged")
  {:error, :not_integer} = result = ElixirLab.SequentialCounter.add(first, "2")
  IO.inspect(result, label: "invalid add")
  5 = value = ElixirLab.SequentialCounter.read(first)
  IO.inspect(value, label: "first after rejection")

  :ok = ElixirLab.SequentialCounter.stop(first)
  :ok = ElixirLab.SequentialCounter.stop(second)
  IO.puts("Both stop clauses acknowledged (not a termination observation)")
after
  # Narrow best-effort cleanup if a match/operation raises: request stop only
  # from these two owned PIDs, without masking the original error by waiting
  # for another reply. Normal execution already received both stop replies.
  # A send to an already exited PID is harmless. Idle expiry is the fallback.
  send(first, {:stop, self()})
  send(second, {:stop, self()})
end
