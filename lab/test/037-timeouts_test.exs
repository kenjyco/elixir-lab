defmodule ElixirLab.DelayedReplyCounterTest do
  use ExUnit.Case

  test "application precedes timeout, reads stay responsive, original reference selects late reply" do
    server = ElixirLab.DelayedReplyCounter.start(0)
    unrelated = {:unrelated, make_ref(), :keep}
    send(self(), unrelated)

    try do
      # add returns only after APPLICATION acknowledgement, not client reply.
      ref = ElixirLab.DelayedReplyCounter.add(server, 5)
      assert is_reference(ref)
      assert ElixirLab.DelayedReplyCounter.read(server) == 5
      assert ElixirLab.DelayedReplyCounter.await(server, ref, 10) == :timeout
      assert ElixirLab.DelayedReplyCounter.read(server) == 5

      # Nothing has released the reply until now. The state query did not need
      # the held reply to be delivered, and timeout did not reverse the addition.
      assert ElixirLab.DelayedReplyCounter.release(server, ref) == :ok
      assert ElixirLab.DelayedReplyCounter.await(server, ref, 1000) == {:ok, 5}

      # This is one explicit unsafe retry, not a general retry implementation.
      retry_ref = ElixirLab.DelayedReplyCounter.add(server, 5)
      assert retry_ref != ref
      assert ElixirLab.DelayedReplyCounter.read(server) == 10
      assert ElixirLab.DelayedReplyCounter.release(server, retry_ref) == :ok
      assert ElixirLab.DelayedReplyCounter.await(server, retry_ref, 1000) == {:ok, 10}
    after
      assert ElixirLab.DelayedReplyCounter.stop(server) == :ok
    end

    assert_receive ^unrelated, 1000
    # Process.info(pid, :messages) snapshots the mailbox as {:messages, list}.
    # The stop marker was its last protocol send; no leftovers remain.
    assert Process.info(self(), :messages) == {:messages, []}
  end

  test "fresh run has a queued reply before starting its bounded wait" do
    server = ElixirLab.DelayedReplyCounter.start(20)

    try do
      ref = ElixirLab.DelayedReplyCounter.add(server, 3)
      # The queued acknowledgement follows the reply from the SAME sender.
      # Selecting that acknowledgement is a barrier, not a relative-speed bet.
      assert ElixirLab.DelayedReplyCounter.release(server, ref) == :ok
      assert ElixirLab.DelayedReplyCounter.await(server, ref, 10) == {:ok, 23}
      assert ElixirLab.DelayedReplyCounter.read(server) == 23
    after
      assert ElixirLab.DelayedReplyCounter.stop(server) == :ok
    end

    assert Process.info(self(), :messages) == {:messages, []}
  end

  test "failed assertion cleanup releases held reply, stops and preserves unrelated traffic" do
    server = ElixirLab.DelayedReplyCounter.start(0)
    unrelated = {:unrelated, make_ref(), :keep}
    send(self(), unrelated)

    # assert_raise checks the intentional failure without ending this test.
    assert_raise ExUnit.AssertionError, fn ->
      try do
        ref = ElixirLab.DelayedReplyCounter.add(server, 2)
        assert ElixirLab.DelayedReplyCounter.await(server, ref, 10) == :timeout
        assert ElixirLab.DelayedReplyCounter.read(server) == 999
      after
        assert ElixirLab.DelayedReplyCounter.stop(server) == :ok
      end
    end

    assert_receive ^unrelated, 1000
    assert Process.info(self(), :messages) == {:messages, []}
  end

  test "failed body after queued barrier also drains the unconsumed reply" do
    server = ElixirLab.DelayedReplyCounter.start(0)

    assert_raise RuntimeError, "body failed", fn ->
      try do
        ref = ElixirLab.DelayedReplyCounter.add(server, 2)
        :ok = ElixirLab.DelayedReplyCounter.release(server, ref)
        raise "body failed"
      after
        assert ElixirLab.DelayedReplyCounter.stop(server) == :ok
      end
    end

    assert Process.info(self(), :messages) == {:messages, []}
  end
end
