defmodule ElixirLab.OneShotCalculationTest do
  use ExUnit.Case

  test "an ordinary call executes self in the caller" do
    assert ElixirLab.OneShotCalculation.identity() == self()
  end

  test "spawn returns a distinct PID; messages deliver sums without rebinding the parent" do
    parent = self()

    Enum.each([{2, 5}, {10, 13}], fn {number, expected} ->
      child = ElixirLab.OneShotCalculation.spawn_add(number)
      # Address the owned child before assertions, so even a failed assertion
      # does not leave it waiting for our handshake. Its own wait is bounded.
      send(child, {:calculate, parent})

      # is_pid/1 checks the value's type. A PID return contrasts with the
      # child's final :discarded_return atom; != compares for inequality.
      assert is_pid(child)
      assert child != parent

      # An explicit, child-pinned receive is the evidence, not print order or
      # a literal PID string. It cannot mistake another child's reply for this.
      result =
        receive do
          {:calculated, ^child, value} -> value
        after
          # flunk/1 fails this test explicitly if its safety deadline expires.
          1000 -> flunk("child result did not arrive within the safety deadline")
        end

      assert result == expected
      assert number == expected - 3
      assert self() == parent
    end)
  end

  # Result delivery alone does not assert termination. Children return
  # normally after sending; no sleeps, mailbox flushing or forced cleanup.
end
