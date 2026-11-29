defmodule ElixirLab.ReservationServerTest do
  use ExUnit.Case, async: true

  # start_supervised!({module, argument}) uses module.child_spec/1 and starts
  # the server under ExUnit's test supervisor, not linked to the test itself.
  # That supervisor owns automatic cleanup, even when assertions fail, and
  # ensures children terminate before the next test. No supervision design yet.
  # For explicit removal use stop_supervised!(child_id), NOT GenServer.stop:
  # the default child ID is ElixirLab.ReservationServer, and direct stopping could restart it.
  # setup runs before each test; its map becomes the test's pattern-matched context.
  setup do
    server = start_supervised!({ElixirLab.ReservationServer, 2})
    %{server: server}
  end

  test "bounded reservations acknowledge changes and full rejection preserves state", %{server: s} do
    assert_status(s, 0, 2)
    assert ElixirLab.ReservationServer.reserve(s) == :ok
    assert_status(s, 1, 2)
    assert ElixirLab.ReservationServer.reserve(s) == :ok
    assert_status(s, 2, 2)
    assert ElixirLab.ReservationServer.reserve(s) == {:error, :full}
    assert_status(s, 2, 2)
    assert ElixirLab.ReservationServer.release(s) == :ok
    # Same sender: the call cannot overtake its preceding cast.
    assert ElixirLab.ReservationServer.reserve(s) == :ok
    assert_status(s, 2, 2)
  end

  test "invalid inputs preserve state; invalid capacity starts no process", %{server: s} do
    for capacity <- [0, -1, 2.0, "2", nil] do
      assert ElixirLab.ReservationServer.start_link(capacity) == {:error, :invalid_capacity}
    end

    assert ElixirLab.ReservationServer.reserve(s) == :ok

    for bad <- [0, -1, 2, 1.0, "one", nil, {:slot, 1}] do
      assert ElixirLab.ReservationServer.reserve(s, bad) == {:error, :invalid_reservation}
      assert_status(s, 1, 2)
    end

    for request <- [:unknown, {:reserve}, {:reserve, 1, 2}] do
      assert GenServer.call(s, request, 1000) == {:error, :invalid_request}
      assert_status(s, 1, 2)
    end

    assert GenServer.cast(s, {:release, :bad}) == :ok
    send(s, :unknown)
    assert_status(s, 1, 2)
    assert ElixirLab.ReservationServer.release(s) == :ok
    assert_status(s, 0, 2)
    assert ElixirLab.ReservationServer.release(s) == :ok
    assert_status(s, 0, 2)
  end

  test "cast returns before processing; same-sender status call witnesses processing", %{
    server: s
  } do
    assert ElixirLab.ReservationServer.reserve(s) == :ok
    assert_status(s, 1, 2)

    # :sys is the Erlang atom-named debugging module. suspend acknowledges that
    # only system messages can run; no ordinary cast can execute while paused.
    # This is a local diagnostic fixture, not a backpressure mechanism.
    try do
      assert :sys.suspend(s, 1000) == :ok
      assert ElixirLab.ReservationServer.release(s) == :ok
    after
      # Resume even on assertion failure, BEFORE supervisor cleanup can stop it.
      :ok = :sys.resume(s, 1000)
    end

    assert_status(s, 0, 2)
  end

  test "explicit fixture removal terminates the owned process", %{server: s} do
    ref = Process.monitor(s)
    stop_supervised!(ElixirLab.ReservationServer)
    assert_receive {:DOWN, ^ref, :process, ^s, :shutdown}, 1000
    refute Process.alive?(s)
    # Even a dead destination accepts cast submission; :ok cannot mean success.
    assert ElixirLab.ReservationServer.release(s) == :ok
  end

  defp assert_status(server, occupied, capacity) do
    state = ElixirLab.ReservationServer.status(server)
    assert state == %{occupied: occupied, capacity: capacity}
    assert state.occupied >= 0
    assert state.occupied <= state.capacity
  end
end
