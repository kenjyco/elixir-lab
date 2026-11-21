defmodule Lesson044.Admission do
  # Each call below waits for a reply from the admission process.
  # use GenServer declares the behaviour and @impl marks its callbacks.
  use GenServer

  def start_link, do: GenServer.start_link(__MODULE__, :ok)
  def admit(pid, n), do: GenServer.call(pid, {:admit, n}, 1000)
  def complete(pid, ref), do: GenServer.call(pid, {:complete, ref}, 1000)
  def status(pid), do: GenServer.call(pid, :status, 1000)

  @impl true
  def init(:ok) do
    {:ok, %{active: %{}, admitted: 0, completed: 0, peak: 0, results: [], raw: 0, trace: []}}
  end

  # No application waiting queue: reject at two instead of retaining input.
  # A fresh reference identifies each accepted job, even for duplicate values.
  @impl true
  def handle_call({:admit, n}, _from, state) when is_integer(n) do
    if map_size(state.active) == 2 do
      {:reply, :busy, state}
    else
      ref = make_ref()
      active = Map.put(state.active, ref, n)
      count = map_size(active)

      # max(state.peak, count) keeps the larger integer; this records actual peak occupancy.
      next = %{
        state
        | active: active,
          admitted: state.admitted + 1,
          peak: max(state.peak, count),
          trace: state.trace ++ [{:admit, n, count}]
      }

      {:reply, {:ok, ref}, next}
    end
  end

  def handle_call({:complete, ref}, _from, state) do
    # Map.pop(state.active, ref) returns {value, map_without_key}, or {nil, unchanged_map}.
    # Only integers are admitted, so nil unambiguously means a missing job.
    case Map.pop(state.active, ref) do
      {nil, _} ->
        {:reply, {:error, :unknown_job}, state}

      {n, active} ->
        # This explicit completion barrier holds tiny pure arithmetic, not a
        # blocked callback or a simulated worker pool. The call returns credit.
        result = {n, n * n}

        next = %{
          state
          | active: active,
            completed: state.completed + 1,
            results: state.results ++ [result],
            trace: state.trace ++ [{:complete, n, map_size(active)}]
        }

        {:reply, {:ok, result}, next}
    end
  end

  def handle_call(:status, _from, state) do
    # Map.delete removes a key from the returned map, leaving state intact.
    status = state |> Map.delete(:active) |> Map.put(:in_flight, map_size(state.active))
    {:reply, status, state}
  end

  # Raw traffic bypasses admit altogether. Counting discarded messages lets a
  # subsequent same-sender status call acknowledge their complete drainage.
  @impl true
  def handle_info({:raw, _token, _n}, state), do: {:noreply, %{state | raw: state.raw + 1}}
end

defmodule Lesson044 do
  alias Lesson044.Admission

  # Prefer this for ordinary independent jobs. Task.async_stream is lazy;
  # Enum.to_list drives it and collects {:ok, value} results in input order.
  # max_concurrency bounds Task execution, NOT input memory or all mailboxes.
  # Ordered output may buffer results; timeout is per task and exits on expiry.
  # https://hexdocs.pm/elixir/1.19.5/Task.html#async_stream/3
  def baseline do
    [1, 2, 3, 4, 5]
    |> Task.async_stream(fn n -> n * n end, max_concurrency: 2, timeout: 1000)
    |> Enum.to_list()
  end

  # A scoped fixture, not a service API. The producer owns an ordinary finite
  # remaining-input list and at most two active references (credits spent).
  # The producer takes the next input from the head of its list. If inputs
  # also had to join at the rear, :queue could supply that FIFO order.
  # This finite source list is NOT a bound on total external input memory.
  def with_cooperative(check) do
    {:ok, boundary} = Admission.start_link()

    try do
      {producer, ref} = spawn_monitor(fn -> produce(boundary, [1, 2, 3, 4, 5], []) end)
      fixture = %{producer: producer, boundary: boundary}

      try do
        check.(fixture)
      after
        # Cooperative settlement even when check raises: finish the tiny finite
        # workload, then observe producer death before stopping its boundary.
        send(producer, :settle)
        :normal = down(producer, ref)
      end
    after
      ref = Process.monitor(boundary)
      GenServer.stop(boundary, :normal, 1000)
      :normal = down(boundary, ref)
    end
  end

  # Correlated requests acknowledge producer protocol state. There is no
  # admission path in its receive loop except after an explicit completion.
  # With zero credits and [3,4,5] remaining, a status reply proves pause by
  # protocol state, not by waiting briefly for an absent third message.
  def status(fixture), do: request(fixture.producer, :status)
  def complete_one(fixture), do: request(fixture.producer, :complete_one)

  defp request(pid, operation) do
    ref = make_ref()
    send(pid, {operation, self(), ref})

    receive do
      {^ref, reply} -> reply
    after
      1000 -> raise "producer acknowledgement missing"
    end
  end

  defp produce(boundary, [n | rest], active) when length(active) < 2 do
    {:ok, ref} = Admission.admit(boundary, n)
    produce(boundary, rest, active ++ [{ref, n}])
  end

  defp produce(boundary, remaining, active) do
    receive do
      {:status, caller, ref} ->
        send(caller, {ref, snapshot(boundary, remaining, active)})
        produce(boundary, remaining, active)

      {:complete_one, caller, ref} ->
        {remaining, active} = advance(boundary, remaining, active)
        # Refill BEFORE acknowledging: this reply establishes the next state.
        send(caller, {ref, snapshot(boundary, remaining, active)})
        produce(boundary, remaining, active)

      :settle ->
        settle(boundary, remaining, active)
    after
      # A missing controller is a failed fixture, never permission to admit
      # more input. Ordinary assertion cleanup sends :settle explicitly.
      5000 -> exit(:goal044_barrier_expired)
    end
  end

  defp snapshot(boundary, remaining, active) do
    %{
      remaining: remaining,
      active: Enum.map(active, fn {_ref, n} -> n end),
      credits: 2 - length(active),
      counts: Admission.status(boundary)
    }
  end

  defp advance(_boundary, [], []), do: {[], []}

  defp advance(boundary, remaining, [{ref, _n} | active]) do
    {:ok, _result} = Admission.complete(boundary, ref)
    refill(boundary, remaining, active)
  end

  defp refill(boundary, [n | rest], active) do
    {:ok, ref} = Admission.admit(boundary, n)
    {rest, active ++ [{ref, n}]}
  end

  defp refill(_boundary, [], active), do: {[], active}

  defp settle(_boundary, [], []), do: :ok

  defp settle(boundary, remaining, active) do
    {remaining, active} = advance(boundary, remaining, active)
    settle(boundary, remaining, active)
  end

  # A bounded counterexample, NOT a mailbox capacity test or hostile load test.
  # :sys.suspend acknowledges suspension; only system messages run until resume.
  # OTP 28 process_info follows signal ordering: this sender's inspection
  # follows its six sends. No other sender is active at this diagnostic point.
  # Call status first to acknowledge that the producer reached its barrier;
  # keep completions withheld during this scoped inspection.
  # https://www.erlang.org/doc/apps/erts/erlang.html#process_info/2
  def raw_probe(fixture, inspect_queue \\ fn count -> count end) do
    pid = fixture.boundary
    before_count = Admission.status(pid).raw
    token = make_ref()
    :ok = :sys.suspend(pid, 1000)

    measured =
      try do
        Enum.each(1..6, fn n -> send(pid, {:raw, token, n}) end)
        {:message_queue_len, count} = Process.info(pid, :message_queue_len)
        inspect_queue.(count)
      after
        :ok = :sys.resume(pid, 1000)
        # Same-sender call follows all six ordinary messages after resume.
        %{raw: drained} = Admission.status(pid)
        true = drained == before_count + 6
      end

    %{queued: measured, drained: Admission.status(pid).raw - before_count}
  end

  defp down(pid, ref) do
    receive do
      {:DOWN, ^ref, :process, ^pid, reason} -> reason
    after
      2000 -> raise "owned process did not settle"
    end
  end

  # Logical in-flight = accepted minus completed; peak comes from actual
  # admission transitions. In the manual case there are NO worker Tasks;
  # producer and boundary coordinate logical work with a completion barrier.
  # This deliberately separates admission from Task process concurrency.
  # Callbacks remain short. Standard Task stream is simpler for real independent
  # calculations; the manual protocol only exposes cooperative upstream credits.
  # Neither :busy nor a queue snapshot bounds arbitrary future senders. Messages
  # have already reached the mailbox before a callback can reject admission.
end
