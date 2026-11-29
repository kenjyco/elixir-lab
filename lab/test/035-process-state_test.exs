defmodule ElixirLab.SequentialCounterTest do
  use ExUnit.Case

  test "acknowledged updates own independent immutable states and reject nonintegers" do
    original = 0
    first = ElixirLab.SequentialCounter.start(original)
    second = ElixirLab.SequentialCounter.start(10)

    # try/after runs cleanup even if an assertion raises, in the SAME owner
    # process. An ExUnit on_exit callback would run in a different process and
    # could not send the owner-bound stop request used by this tiny protocol.
    try do
      assert first != second
      assert ElixirLab.SequentialCounter.read(first) == 0
      assert ElixirLab.SequentialCounter.add(first, 2) == {:ok, 2}
      assert ElixirLab.SequentialCounter.add(first, 3) == {:ok, 5}
      assert ElixirLab.SequentialCounter.read(first) == 5
      assert original == 0

      assert ElixirLab.SequentialCounter.read(second) == 10
      assert ElixirLab.SequentialCounter.add(second, -1) == {:ok, 9}
      assert ElixirLab.SequentialCounter.read(second) == 9
      assert ElixirLab.SequentialCounter.read(first) == 5

      assert ElixirLab.SequentialCounter.add(first, "2") == {:error, :not_integer}
      assert ElixirLab.SequentialCounter.read(first) == 5
      assert ElixirLab.SequentialCounter.read(second) == 9

      # Stop acknowledgements prove the stop clauses ran, not that exit has
      # already completed. A parent-side monitor can verify actual termination.
      assert ElixirLab.SequentialCounter.stop(first) == :ok
      assert ElixirLab.SequentialCounter.stop(second) == :ok
    after
      # Best-effort failure cleanup, scoped to these PIDs. No waiting that could
      # hide an assertion failure; the loop also has a finite idle fallback.
      send(first, {:stop, self()})
      send(second, {:stop, self()})
    end
  end
end
