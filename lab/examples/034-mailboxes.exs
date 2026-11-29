# From the repository root:
# (cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/034-mailboxes.exs)
# Read ElixirLab.MailboxExperiment for the ordinary-message guarantee and envelope contracts.
parent = self()

IO.puts("Baseline: select second, retain first")
sender = ElixirLab.MailboxExperiment.spawn_sender()
send(sender, {:go, parent})
:ok = ElixirLab.MailboxExperiment.await_sent(sender)
# Both sends precede the barrier. This is selection order, not arrival order.
IO.inspect(ElixirLab.MailboxExperiment.take(sender, :second), label: "selected later shape")
IO.inspect(ElixirLab.MailboxExperiment.take(sender, :first), label: "retained earlier shape")

IO.puts("Baseline contrast: match either shape")
sender = ElixirLab.MailboxExperiment.spawn_sender()
send(sender, {:go, parent})
:ok = ElixirLab.MailboxExperiment.await_sent(sender)
IO.inspect(ElixirLab.MailboxExperiment.take_either(sender, sender), label: "first arrival")
IO.inspect(ElixirLab.MailboxExperiment.take_either(sender, sender), label: "second arrival")

IO.puts("Changed: two independent senders and an unrelated message")
# self() tags this unrelated envelope for this receiver. Send it BEFORE the
# data, so every barrier and data receive must skip it rather than consume it.
send(parent, {:unrelated, parent, "keep exactly this"})
left = ElixirLab.MailboxExperiment.spawn_sender()
right = ElixirLab.MailboxExperiment.spawn_sender()
send(left, {:go, parent})
send(right, {:go, parent})
:ok = ElixirLab.MailboxExperiment.await_sent(left)
:ok = ElixirLab.MailboxExperiment.await_sent(right)

# Four is the entire fixed data count, not an open-ended mailbox drain.
arrivals = Enum.map(1..4, fn _ -> ElixirLab.MailboxExperiment.take_either(left, right) end)
IO.inspect(arrivals, label: "one observed interleaving (PIDs/order may vary)")
Enum.each([left, right], fn sender ->
  # Filter keeps relative order. Assert only EACH sender's internal sequence,
  # never a combined order across independent senders.
  sequence =
    arrivals
    |> Enum.filter(fn {pid, _payload} -> pid == sender end)
    |> Enum.map(fn {_pid, payload} -> payload end)
  [first, second] = sequence
  {:first, 1} = first
  {:second, 2} = second
  IO.inspect(sequence, label: "per-sender sequence")
end)

unrelated =
  receive do
    {:unrelated, ^parent, value} -> value
  after
    1000 -> raise "unrelated message was lost"
  end

IO.inspect(unrelated, label: "unmatched message recovered unchanged")
# All children are finite and return normally. No sleeps or assumptions about
# when they terminate are needed to demonstrate message ordering/retention.
