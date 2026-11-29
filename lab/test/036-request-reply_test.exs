defmodule ElixirLab.CorrelatedEchoTest do
  use ExUnit.Case

  test "two outstanding requests retain distinct references and original payloads" do
    server = ElixirLab.CorrelatedEcho.start()

    try do
      first_ref = ElixirLab.CorrelatedEcho.request(server, {:first, [1, 2]})
      second_ref = ElixirLab.CorrelatedEcho.request(server, {:second, nil})
      # is_reference/1 checks that each value has the reference type.
      assert is_reference(first_ref)
      assert is_reference(second_ref)
      assert first_ref != second_ref

      # No await happened until BOTH requests were sent. Selecting second skips
      # the first reply; selecting first afterward must still return its payload.
      assert ElixirLab.CorrelatedEcho.await(server, second_ref) == {:second, nil}
      assert ElixirLab.CorrelatedEcho.await(server, first_ref) == {:first, [1, 2]}
      assert ElixirLab.CorrelatedEcho.stop(server) == :ok
    after
      send(server, {self(), make_ref(), :stop})
    end
  end

  test "wrong reference and wrong server replies are retained unchanged" do
    server = ElixirLab.CorrelatedEcho.start()

    try do
      unrelated_ref = make_ref()
      unrelated = {server, unrelated_ref, {:echo, {:unrelated, "keep"}}}
      # Enqueue before requesting: this tagged reply is present before the real
      # reply can arrive, so a tag/PID-only receive would select the wrong one.
      send(self(), unrelated)
      real_ref = make_ref()
      assert real_ref != unrelated_ref

      # The correct reference alone is also insufficient. Queue this wrong-PID
      # tuple before sending the real envelope so it precedes the real reply.
      wrong_server = {self(), real_ref, {:echo, :wrong_server}}
      send(self(), wrong_server)
      send(server, {self(), real_ref, {:echo, {:real, 17}}})
      assert ElixirLab.CorrelatedEcho.await(server, real_ref) == {:real, 17}
      # assert_receive pattern, milliseconds requires and consumes a matching
      # mailbox message within that bound, failing this test if none arrives.
      assert_receive ^unrelated, 1000
      assert_receive ^wrong_server, 1000
      assert ElixirLab.CorrelatedEcho.stop(server) == :ok
    after
      send(server, {self(), make_ref(), :stop})
    end
  end

  test "cleanup still requests stop when the owner body raises" do
    server = ElixirLab.CorrelatedEcho.start()
    cleanup_ref = make_ref()

    assert_raise RuntimeError, "body failed", fn ->
      try do
        raise "body failed"
      after
        # Same owner process, unlike an ExUnit on_exit callback. A nonblocking
        # cleanup send cannot hide the original error by awaiting another reply.
        send(server, {self(), cleanup_ref, :stop})
      end
    end

    # The acknowledgement shows that failure-path cleanup reached the stop clause.
    assert_receive {^server, ^cleanup_ref, :stopped}, 1000
  end
end
