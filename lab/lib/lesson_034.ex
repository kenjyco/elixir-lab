defmodule Lesson034 do
  # Ordinary messages only: no OTP 28 priority reception is enabled here.
  # Signals from one sender to one recipient preserve send order. Ordinary
  # messages enter the mailbox in arrival order; independent senders have no
  # guaranteed total interleaving. Priority reception can change placement,
  # so this is not a claim about every possible OTP 28 mailbox configuration.
  # https://www.erlang.org/doc/system/ref_man_processes.html
  # https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#receive/1
  #
  # Input: none. Output: a fresh sender PID. As in Goal 033, the caller captures
  # self() before spawn. Send {:go, caller_pid} to release this one-shot sender.
  # {sender_pid, payload} is our envelope: the unique PID distinguishes this
  # sender's messages from other runs without introducing request references.
  def spawn_sender do
    parent = self()

    spawn(fn ->
      receive do
        {:go, ^parent} ->
          send(parent, {self(), {:first, 1}})
          send(parent, {self(), {:second, 2}})
          send(parent, {:sent, self()})
          :finished
      after
        1000 -> :unused
      end
    end)
  end

  # Input: sender PID. Output: :ok, or a raised error at the safety deadline.
  # The acknowledgement is explicitly sent AFTER both data sends, to the same
  # recipient. Receiving it establishes that those sends completed and their
  # ordinary messages arrived, even though this selective receive skips them.
  # send/2 itself returns its message, NOT a processing acknowledgement.
  # Nor does :sent prove termination: the sender still has its final return.
  # Both sender paths return normally; there is no server or receive loop.
  def await_sent(sender) do
    receive do
      {:sent, ^sender} -> :ok
    after
      1000 -> raise "sender acknowledgement did not arrive"
    end
  end

  # Inputs: sender PID and :first or :second. Output: the matching payload.
  # ^ pins both existing values. receive scans from the mailbox start for the
  # FIRST matching message, not necessarily the first message overall. Skipped
  # messages stay queued; selecting :second cannot discard :first.
  # The guard's `in` requires kind to be a member of this literal list.
  def take(sender, kind) when kind in [:first, :second] do
    receive do
      {^sender, {^kind, value}} -> {kind, value}
    after
      1000 -> raise "selected message did not arrive"
    end
  end

  # Inputs: two sender PIDs (pass the same PID twice for a single sender).
  # Output: the complete envelope of the earliest matching ordinary message.
  # The guard's `or` accepts either PID; `in` accepts either listed kind. This
  # is broad over the two DATA shapes, not a catch-all that consumes unrelated
  # messages. `pattern = envelope` also binds the whole matched tuple; _value
  # accepts a field without using it. Clause order does not prefer :first over
  # an earlier :second.
  def take_either(left, right) do
    receive do
      {sender, {kind, _value}} = envelope
      when (sender == left or sender == right) and kind in [:first, :second] ->
        envelope
    after
      1000 -> raise "data message did not arrive"
    end
  end

  # Selective receive is useful for choosing a relevant message while keeping
  # other work queued. Arrival order and selection order differ. Repeated scans
  # past a large unmatched prefix can be expensive; if that pressure appears,
  # reconsider the message protocol rather than treating this as a custom queue.
  # after bounds missing-evidence waits in milliseconds, not scheduler timing.
end
