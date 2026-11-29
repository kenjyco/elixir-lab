IO.puts("Baseline — finite Task.async_stream, max_concurrency: 2")
results = ElixirLab.CreditExperiment.baseline()
IO.inspect(results, label: "five collected results")
[ok: 1, ok: 4, ok: 9, ok: 16, ok: 25] = results

IO.puts("Changed — one cooperative producer, two admission credits")

ElixirLab.CreditExperiment.with_cooperative(fn fixture ->
  paused = ElixirLab.CreditExperiment.status(fixture)
  IO.inspect(paused, label: "completions withheld; acknowledged pause")
  %{credits: 0, remaining: [3, 4, 5], counts: %{admitted: 2, completed: 0}} = paused
  :busy = ElixirLab.CreditExperiment.Admission.admit(fixture.boundary, 99)
  IO.puts("one explicit extra admission probe: :busy")

  # Status cannot return credit. Only completing a barrier-held job does so.
  ^paused = ElixirLab.CreditExperiment.status(fixture)
  first = ElixirLab.CreditExperiment.complete_one(fixture)
  IO.inspect(first, label: "one completion returns credit; input 3 admitted")
  %{counts: %{admitted: 3, completed: 1, in_flight: 2}} = first
  final = Enum.reduce(1..4, first, fn _, _ -> ElixirLab.CreditExperiment.complete_one(fixture) end)
  IO.inspect(final.counts, label: "all five completed; measured peak")
  %{completed: 5, admitted: 5, peak: 2, in_flight: 0} = final.counts

  IO.puts("Counterexample — six raw sends bypass application admission")
  %{queued: 6, drained: 6} = raw = ElixirLab.CreditExperiment.raw_probe(fixture)
  IO.inspect(raw, label: "suspended mailbox then acknowledged drain")
end)

IO.puts("Owned producer and admission GenServer settled (monitored death).")
