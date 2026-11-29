defmodule ElixirLab.AgentCounterExperimentTest do
  use ExUnit.Case, async: true

  test "0 + 2 + 3, retained caller value, get_and_update reply/reset and normal stop" do
    assert ElixirLab.AgentCounterExperiment.baseline() == %{
             initial: 0,
             total: 5,
             reply: 5,
             reset: 0,
             death: :normal
           }
  end

  test "both clients read zero before either stale write, losing exactly one increment" do
    probe = ElixirLab.AgentCounterExperiment.two_clients(:stale)
    # The fixture owns and settles every task before these assertions, so an
    # assertion failure cannot strand a client. Its internal after blocks also
    # shut tasks down if a barrier/check fails before await completes.
    assert probe.reads == [0, 0]
    assert probe.results == [{0, :ok}, {0, :ok}]
    assert probe.final == 1
    assert_stopped(probe)
  end

  test "same starting reads with atomic transformations retain both increments" do
    probe = ElixirLab.AgentCounterExperiment.two_clients(:atomic)
    assert probe.reads == [0, 0]
    assert probe.results == [{0, :ok}, {0, :ok}]
    assert probe.final == 2
    assert_stopped(probe)
  end

  test "scoped coordination leaves unrelated caller traffic intact and no monitor messages" do
    marker = make_ref()
    send(self(), {:unrelated, marker})
    ElixirLab.AgentCounterExperiment.baseline()
    ElixirLab.AgentCounterExperiment.two_clients(:stale)
    ElixirLab.AgentCounterExperiment.two_clients(:atomic)
    assert_receive {:unrelated, ^marker}
    refute_receive {:DOWN, _, :process, _, _}, 0
    refute_receive {_, :ready, _, _}, 0
    refute_receive {_, :released, _}, 0
  end

  defp assert_stopped(probe) do
    assert probe.death == :normal
    assert [first, second] = probe.clients
    assert first != second
    assert first != self()
    assert second != self()
    Enum.each(probe.clients, fn pid -> refute Process.alive?(pid) end)
    refute Process.alive?(probe.agent)
  end
end
