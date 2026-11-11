# Run from lab: MIX_BUILD_PATH=../../runs/mix-build mix run examples/041-agents.exs
IO.puts("baseline: Agent starts at 0, adds 2 and 3, then stops normally")
baseline = Lesson041.baseline()
IO.inspect(baseline.initial, label: "caller's original value (unchanged)")
IO.inspect(baseline.total, label: "Agent value after additions")
IO.inspect({baseline.reply, baseline.reset}, label: "get_and_update {reply, state after reset}")
IO.inspect(baseline.death, label: "witnessed Agent shutdown")

IO.puts("changed: separate get and stale-value update lose exactly one increment")
stale = Lesson041.two_clients(:stale)
IO.inspect(stale.reads, label: "both reads acknowledged before either release")
# Each Task returns {old_read, update_return}; :ok acknowledges completion,
# not the counter's new value. The clients have both been awaited already.
IO.inspect(stale.results, label: "client results {old, :ok}")
IO.inspect(stale.final, label: "two +1 attempts from 0, final")
IO.inspect(stale.death, label: "witnessed Agent shutdown")

IO.puts("changed: atomic Agent.update increments retain both additions")
atomic = Lesson041.two_clients(:atomic)
IO.inspect(atomic.reads, label: "both reads acknowledged before either release")
IO.inspect(atomic.results, label: "client results {old, :ok}")
IO.inspect(atomic.final, label: "two +1 updates from 0, final")
IO.inspect(atomic.death, label: "witnessed Agent shutdown")
# Serialization applies to each callback, not a separate get/update sequence.
# fn state -> state + 1 end uses the Agent's current state; fn _state -> old + 1
# ignores it and captures an earlier caller value. Both callbacks run INSIDE
# the Agent. Only the latter overwrites an intervening increment.
