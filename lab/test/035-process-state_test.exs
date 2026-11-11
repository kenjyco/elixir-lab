defmodule Lesson035Test do
  use ExUnit.Case

  test "acknowledged updates own independent immutable states and reject nonintegers" do
    original = 0
    first = Lesson035.start(original)
    second = Lesson035.start(10)

    # try/after runs cleanup even if an assertion raises, in the SAME owner
    # process. An ExUnit on_exit callback would run in a different process and
    # could not send the owner-bound stop request used by this tiny protocol.
    try do
      assert first != second
      assert Lesson035.read(first) == 0
      assert Lesson035.add(first, 2) == {:ok, 2}
      assert Lesson035.add(first, 3) == {:ok, 5}
      assert Lesson035.read(first) == 5
      assert original == 0

      assert Lesson035.read(second) == 10
      assert Lesson035.add(second, -1) == {:ok, 9}
      assert Lesson035.read(second) == 9
      assert Lesson035.read(first) == 5

      assert Lesson035.add(first, "2") == {:error, :not_integer}
      assert Lesson035.read(first) == 5
      assert Lesson035.read(second) == 9

      # Stop acknowledgements prove the stop clauses ran, not that exit has
      # already completed. A parent-side monitor can verify actual termination.
      assert Lesson035.stop(first) == :ok
      assert Lesson035.stop(second) == :ok
    after
      # Best-effort failure cleanup, scoped to these PIDs. No waiting that could
      # hide an assertion failure; the loop also has a finite idle fallback.
      send(first, {:stop, self()})
      send(second, {:stop, self()})
    end
  end
end
