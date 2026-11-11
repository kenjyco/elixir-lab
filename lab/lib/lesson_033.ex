defmodule Lesson033 do
  # BEAM processes are isolated execution contexts with their own bindings and
  # mailboxes, not OS processes or ordinary function calls. self/0 returns the
  # PID (process identifier) of the process executing it. A direct call does
  # not create a process, so this returns the caller's PID.
  def identity do
    self()
  end

  # Input: an integer. Output: a new child PID, NOT the calculated integer.
  # spawn/1 takes a zero-argument function and returns its PID without waiting
  # for the function's result. The function's eventual return is discarded.
  # Capture self() BEFORE spawning: self() inside the closure is the child.
  # https://hexdocs.pm/elixir/1.19.5/Kernel.html#spawn/1
  #
  # send(destination_pid, message) puts a value in that process's mailbox and
  # returns the message, not a reply. receive matches a mailbox message and
  # evaluates the selected branch; unmatched messages remain in the mailbox.
  # ^parent pins the captured PID instead of binding a new one. after 1000 is
  # a finite safety deadline in milliseconds, not a scheduling guarantee.
  # https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#receive/1
  #
  # The caller sends {:calculate, caller_pid} to THIS child, then receives
  # {:calculated, child_pid, result}. This one-shot handshake lets the caller
  # obtain the child PID before allowing calculation; there is no receive loop.
  def spawn_add(number) when is_integer(number) do
    parent = self()

    spawn(fn ->
      receive do
        {:calculate, ^parent} ->
          # Rebinding the captured integer changes only the child's binding.
          number = number + 3
          send(parent, {:calculated, self(), number})
          :discarded_return
      after
        1000 -> :handshake_expired
      end
    end)
  end

  # Both branches let the child return normally, including an unused child
  # whose handshake never arrives. A delivered result is NOT an observation
  # that the child has terminated: send precedes its final expression.
  #
  # Values can cross process boundaries without granting permission to mutate
  # the sender's bindings. Prefer a direct call when only its return is needed;
  # a separate execution context needs explicit communication like this.
  # This is a bounded identity/isolation exercise, not a reusable job service
  # or a performance comparison. Higher-level process tools come later.
end
