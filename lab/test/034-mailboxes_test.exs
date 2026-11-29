defmodule ElixirLab.MailboxExperimentTest do
  use ExUnit.Case

  test "selecting second leaves exactly the first message and unrelated message" do
    parent = self()
    send(parent, {:unrelated, parent, {:keep, 99}})
    sender = start_sender()
    assert ElixirLab.MailboxExperiment.await_sent(sender) == :ok

    assert ElixirLab.MailboxExperiment.take(sender, :second) == {:second, 2}
    assert ElixirLab.MailboxExperiment.take(sender, :first) == {:first, 1}
    assert_unrelated(parent)
    assert_no_data(sender)
  end

  test "a receive matching either shape preserves same-sender arrival order" do
    sender = start_sender()
    assert ElixirLab.MailboxExperiment.await_sent(sender) == :ok

    assert ElixirLab.MailboxExperiment.take_either(sender, sender) == {sender, {:first, 1}}
    assert ElixirLab.MailboxExperiment.take_either(sender, sender) == {sender, {:second, 2}}
    assert_no_data(sender)
  end

  test "two independent senders retain their own order and skip unrelated data" do
    parent = self()
    send(parent, {:unrelated, parent, {:keep, 99}})
    left = start_sender()
    right = start_sender()
    assert left != right
    # Both barriers precede data selection, without imposing an order on the
    # independent senders. These receives skip all their data messages.
    assert ElixirLab.MailboxExperiment.await_sent(left) == :ok
    assert ElixirLab.MailboxExperiment.await_sent(right) == :ok

    arrivals = Enum.map(1..4, fn _ -> ElixirLab.MailboxExperiment.take_either(left, right) end)

    Enum.each([left, right], fn sender ->
      sequence =
        arrivals
        |> Enum.filter(fn {pid, _payload} -> pid == sender end)
        |> Enum.map(fn {_pid, payload} -> payload end)

      assert sequence == [{:first, 1}, {:second, 2}]
      assert_no_data(sender)
    end)

    # Exact payload and one occurrence: not merely "some message survived".
    assert_unrelated(parent)
  end

  defp start_sender do
    sender = ElixirLab.MailboxExperiment.spawn_sender()
    send(sender, {:go, self()})
    sender
  end

  defp assert_unrelated(parent) do
    receive do
      {:unrelated, ^parent, payload} -> assert payload == {:keep, 99}
    after
      1000 -> flunk("unrelated message was not retained")
    end

    # after 0 checks the current mailbox immediately, without sleeping. The
    # unrelated send came from this process; there is no later producer.
    receive do
      {:unrelated, ^parent, _} -> flunk("unexpected duplicate unrelated message")
    after
      0 -> :ok
    end
  end

  defp assert_no_data(sender) do
    # The sender's final acknowledgement was already received. Same-sender
    # ordering makes this exact, scoped absence check meaningful: no more data
    # sends follow that barrier. This is NOT a broad mailbox flush.
    receive do
      {^sender, payload} -> flunk("unexpected extra data: #{inspect(payload)}")
    after
      0 -> :ok
    end
  end
end
