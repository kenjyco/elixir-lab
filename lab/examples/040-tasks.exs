# Run from lab: MIX_BUILD_PATH=../../runs/mix-build mix run examples/040-tasks.exs
IO.puts("baseline: direct squares versus owned async/await")
IO.inspect([ElixirLab.TaskExperiments.square(2), ElixirLab.TaskExperiments.square(3)], label: "direct")
IO.inspect(ElixirLab.TaskExperiments.async_squares(), label: "{owner/pid/ref checks, results}")

IO.puts("baseline: lazy bounded stream, ordered results")
stream = ElixirLab.TaskExperiments.square_stream()
IO.puts("stream constructed; callbacks run only when enumerated")
IO.inspect(Enum.to_list(stream), label: "collected")
probe = ElixirLab.TaskExperiments.observed_stream()
IO.inspect(probe.results, label: "barrier-controlled results")
IO.inspect(probe.first_completed, label: "input completing first (buffered)")
# Enum.reduce threads {active count, peak} through acknowledged transitions.
# The test additionally checks each PID's matching start and finish.
{0, peak} =
  Enum.reduce(probe.trace, {0, 0}, fn
    {:start, _pid}, {active, peak} -> {active + 1, max(peak, active + 1)}
    {:finish, _pid}, {active, peak} -> {active - 1, peak}
  end)

IO.inspect(peak, label: "maximum acknowledged active work intervals")

IO.puts("changed: held task yields nil, then explicit shutdown")
IO.inspect(ElixirLab.TaskExperiments.timeout_probe(), label: "independently monitored outcome")

IO.puts("changed: intentional async crash kills isolated linked caller")
IO.puts("Expected Task error log contains :goal040_crash; observer survives.")
IO.inspect(ElixirLab.TaskExperiments.crash_probe(), label: "exact monitor reasons")
