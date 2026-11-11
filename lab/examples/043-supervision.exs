alias Lesson043.Counter

# Each intentional failure can emit several OTP crash/supervisor reports;
# :lesson043_crash and reached_max_restart_intensity are expected, not cleanup.
IO.puts("Baseline: restart loses volatile state (one intentional child failure)")

Lesson043.with_tree(3, fn tree ->
  old = Lesson043.ready(tree)
  0 = Counter.get(old)
  :ok = Counter.set(old, 5)
  IO.inspect(Counter.get(old), label: "before crash")
  :lesson043_crash = Lesson043.crash(old)
  replacement = Lesson043.ready(tree)
  true = replacement != old
  0 = Counter.get(replacement)
  IO.inspect({old, replacement}, label: "same :counter ID, different PIDs")
  IO.inspect(Counter.get(replacement), label: "replacement state from init")
  # Inspection is also a live reply from the surviving supervisor.
  [{:counter, ^replacement, :worker, [Counter]}] = Supervisor.which_children(tree.supervisor)
  IO.puts("supervisor survived; surviving tree will be stopped normally")
end)

IO.puts("Changed restart limit: max_restarts=1 in 10 seconds (two intentional child failures)")

Lesson043.with_tree(1, fn tree ->
  first = Lesson043.ready(tree)
  :lesson043_crash = Lesson043.crash(first)
  second = Lesson043.ready(tree)
  true = first != second
  0 = Counter.get(second)
  :lesson043_crash = Lesson043.crash(second)
  :shutdown = Lesson043.down(tree.supervisor, tree.supervisor_ref)
  false = Process.alive?(first)
  false = Process.alive?(second)
  IO.puts("second failure exceeded intensity; supervisor DOWN :shutdown; both children dead")
end)

IO.puts("All owned trees/starters settled. Restart is not state recovery or safe retry.")
