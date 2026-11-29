defmodule ElixirLab.OneShotCalculation do
  def identity do
    self()
  end

  # Input: an integer. Output: a new child PID, NOT the calculated integer.
  # spawn takes a zero-argument function and returns its PID without waiting
  # for the function's result. The function's eventual return is discarded.
  # Capture self() BEFORE spawning: self() inside the closure is the child.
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
end
