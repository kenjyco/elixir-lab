defmodule Lesson042 do
  # Elixir 1.19.5 reference: https://hexdocs.pm/elixir/1.19.5/GenServer.html
  # A behaviour is a callback contract. use GenServer declares that contract
  # and supplies standard support, including a child specification for test fixtures.
  # GenServer owns startup, request/reply and the loop; our callbacks own policy.
  use GenServer

  # Client API: these functions execute in the CALLER, not in the server.
  # __MODULE__ means this module, Lesson042. [] means no startup options/names.
  # GenServer.start_link links the server to the caller and waits for init to finish.
  # Reject bad capacities before spawning; init also defends its own boundary.
  def start_link(capacity) when is_integer(capacity) and capacity > 0 do
    GenServer.start_link(__MODULE__, capacity, [])
  end

  def start_link(_capacity), do: {:error, :invalid_capacity}

  # Each reservation is exactly one slot; quantities other than integer 1 are
  # malformed. No identifiers, ownership tracking, waiting queue or bulk API.
  # quantity \\ 1 declares the default, giving reserve/1 as well as reserve/2.
  # GenServer.call returns the callback's reply. 1000 is a finite wait in milliseconds.
  # A timeout EXITS the caller: it does not prove cancellation or rollback.
  def reserve(server, quantity \\ 1), do: GenServer.call(server, {:reserve, quantity}, 1000)
  def status(server), do: GenServer.call(server, :status, 1000)

  # GenServer.cast returns :ok without waiting, even for a dead destination. It is NOT
  # processing acknowledgement. Release at zero is deliberately a no-op.
  def release(server), do: GenServer.cast(server, :release)

  # Server callbacks execute in the SERVER. @impl true marks implementations
  # of the behaviour, enabling compiler checks. {:ok, state} initializes it.
  @impl true
  def init(capacity) when is_integer(capacity) and capacity > 0 do
    {:ok, %{occupied: 0, capacity: capacity}}
  end

  # {:stop, reason} refuses initialization; start_link returns {:error, reason}.
  def init(_capacity), do: {:stop, :invalid_capacity}

  # _from ignores GenServer's caller/reply identity; GenServer sends our reply.
  # {:reply, reply, new_state} replies AND retains the next state for the loop.
  @impl true
  def handle_call({:reserve, 1}, _from, %{occupied: n, capacity: c} = state) when n < c do
    {:reply, :ok, %{state | occupied: n + 1}}
  end

  def handle_call({:reserve, 1}, _from, state), do: {:reply, {:error, :full}, state}

  def handle_call({:reserve, _bad}, _from, state),
    do: {:reply, {:error, :invalid_reservation}, state}

  def handle_call(:status, _from, state), do: {:reply, state, state}
  def handle_call(_unknown, _from, state), do: {:reply, {:error, :invalid_request}, state}

  # {:noreply, new_state} continues without sending a client reply.
  @impl true
  def handle_cast(:release, %{occupied: n} = state) when n > 0 do
    {:noreply, %{state | occupied: n - 1}}
  end

  # Ignore unknown casts (including malformed releases), preserving state.
  def handle_cast(_message, state), do: {:noreply, state}

  # GenServer passes ordinary messages from send to handle_info. This callback
  # ignores them. A caller that needs a rejection reply must use a call.
  @impl true
  def handle_info(_message, state), do: {:noreply, state}

  # All transitions preserve 0 <= occupied <= capacity; callbacks stay local
  # and short, with no receive or external blocking work inside them.
  # Agent is enough for simple state transformations. GenServer earns its place
  # here with a named, validated multi-operation protocol and callback policy,
  # rather than client-supplied transformation functions. Neither makes a
  # sequence of separate operations transactional, nor bounds mailbox growth.
end
