defmodule Lesson041 do
  # Elixir 1.19.5 contracts: https://hexdocs.pm/elixir/1.19.5/Agent.html
  # Unlike Lesson035's handwritten receive loop, Agent supplies state ownership,
  # request/reply and serialized callbacks. We do not implement another loop.
  # start_link(fn -> initial end) returns {:ok, pid}; the zero-arity initializer
  # executes INSIDE the linked Agent, as do all the callbacks below.
  def baseline do
    initial = 0
    {:ok, agent} = Agent.start_link(fn -> initial end)
    witness = Process.monitor(agent)

    try do
      # update returns :ok, NOT the new state. Its callback returns new state.
      :ok = Agent.update(agent, fn state -> state + 2 end)
      :ok = Agent.update(agent, fn state -> state + 3 end)
      # get returns the callback's result without replacing the state.
      total = Agent.get(agent, fn state -> state end)

      # get_and_update's callback MUST return {reply, new_state}. The caller
      # receives only reply; here we return the old value and reset to zero.
      reply = Agent.get_and_update(agent, fn state -> {state, 0} end)
      reset = Agent.get(agent, fn state -> state end)
      :ok = Agent.stop(agent)
      death = down(agent, witness)
      %{initial: initial, total: total, reply: reply, reset: reset, death: death}
    after
      if Process.alive?(agent), do: Agent.stop(agent)
      Process.demonitor(witness, [:flush])
    end
  end

  # Two finite local clients, each adding 1 from an observed starting value 0.
  # :stale deliberately splits a read/modify/write into separate operations.
  # :atomic transforms the CURRENT state within a single Agent.update call.
  # Individual operations serialize; separate get/update calls are NOT a
  # transaction. Even the atomic clients read first, solely to share a barrier.
  def two_clients(mode) when mode in [:stale, :atomic] do
    {:ok, agent} = Agent.start_link(fn -> 0 end)
    witness = Process.monitor(agent)
    owner = self()
    token = make_ref()

    try do
      first = Task.async(fn -> client(agent, owner, token, mode) end)

      try do
        second = Task.async(fn -> client(agent, owner, token, mode) end)

        try do
          # Both get calls have returned BEFORE either client may write.
          reads = [ready(token, first.pid), ready(token, second.pid)]
          [0, 0] = reads
          send(first.pid, {token, :release})
          send(second.pid, {token, :release})
          released(token, first.pid)
          released(token, second.pid)
          results = [Task.await(first, 1000), Task.await(second, 1000)]
          # Await every client BEFORE inspecting state or stopping the Agent.
          final = Agent.get(agent, fn state -> state end)
          :ok = Agent.stop(agent)
          death = down(agent, witness)

          %{
            reads: reads,
            results: results,
            final: final,
            death: death,
            clients: [first.pid, second.pid],
            agent: agent
          }
        after
          Task.shutdown(second, 1000)
        end
      after
        # Nested after blocks cover failures during checks/receives/awaits,
        # not just success. Only this Task owner awaits or shuts down tasks.
        Task.shutdown(first, 1000)
      end
    after
      # The owner stops its linked Agent only after its clients are settled.
      if Process.alive?(agent), do: Agent.stop(agent)
      Process.demonitor(witness, [:flush])
      drain(token, 4)
    end
  end

  defp client(agent, owner, token, mode) do
    old = Agent.get(agent, fn state -> state end)
    send(owner, {token, :ready, self(), old})

    receive do
      {^token, :release} -> :ok
    after
      5000 -> exit(:goal041_release_missing)
    end

    send(owner, {token, :released, self()})

    result =
      case mode do
        :stale -> Agent.update(agent, fn _state -> old + 1 end)
        :atomic -> Agent.update(agent, fn state -> state + 1 end)
      end

    {old, result}
  end

  # Pins match this run's fresh reference and the particular client PID.
  # All barriers and acknowledgements are OUTSIDE Agent callbacks.
  defp ready(token, pid) do
    receive do
      {^token, :ready, ^pid, old} -> old
    after
      1000 -> raise "missing client read acknowledgement"
    end
  end

  defp released(token, pid) do
    receive do
      {^token, :released, ^pid} -> :ok
    after
      1000 -> raise "missing client release acknowledgement"
    end
  end

  defp down(agent, witness) do
    receive do
      {:DOWN, ^witness, :process, ^agent, reason} -> reason
    after
      1000 -> raise "missing Agent termination"
    end
  end

  defp drain(_token, 0), do: :ok

  defp drain(token, left) do
    receive do
      {^token, :ready, _pid, _old} -> drain(token, left - 1)
      {^token, :released, _pid} -> drain(token, left - 1)
    after
      0 -> :ok
    end
  end

  # Choose Agent for a small shared state transformation. Callbacks must stay
  # short/local: slow work blocks ALL other requests. Reads/updates default
  # to a 5000 ms timeout; timeout exits the caller, not rollback. start_link
  # also links lifetime/failure, not failure isolation. stop/1 synchronously
  # returns :ok on normal termination, independently witnessed here by :DOWN.
  # Richer message protocols may warrant GenServer; neither fixture measures
  # throughput nor promises a transaction across multiple Agent API calls.
end
