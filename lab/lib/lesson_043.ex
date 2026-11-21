defmodule Lesson043.Counter do
  # This volatile teaching counter is not a recommendation to put arithmetic
  # in a process. use GenServer supplies the behaviour and a child specification.
  use GenServer

  def start_link(observer), do: GenServer.start_link(__MODULE__, observer, [])
  def get(pid), do: GenServer.call(pid, :get, 1000)
  def set(pid, n), do: GenServer.call(pid, {:set, n}, 1000)

  @impl true
  def init({owner, token}) do
    send(owner, {token, :initialized, self()})
    {:ok, 0}
  end

  @impl true
  def handle_call(:get, _from, state), do: {:reply, state, state}
  def handle_call({:set, n}, _from, _state) when is_integer(n), do: {:reply, :ok, n}

  @impl true
  def handle_cast(:crash, _state) do
    # Receiving the :crash cast makes the counter exit with :lesson043_crash.
    # Its supervisor observes the exit and applies the child's restart policy.
    exit(:lesson043_crash)
  end
end

defmodule Lesson043 do
  # alias gives the module a local shorthand; Counter means Lesson043.Counter.
  alias Lesson043.Counter

  # The supervisor uses this specification each time it starts the counter. https://hexdocs.pm/elixir/1.19.5/Supervisor.html
  # The explicit child specification exposes its stable ID and start MFA:
  # {module, function atom, argument list} invokes Counter.start_link(observer).
  # :counter identifies a specification, NOT a PID or registered process name.
  # :permanent restarts on every exit; :transient only on abnormal exits;
  # :temporary never restarts. No global names are used here.
  def child_spec(observer) do
    %{
      id: :counter,
      start: {Counter, :start_link, [observer]},
      restart: :permanent,
      shutdown: 1000,
      type: :worker
    }
  end

  # The caller is an unlinked outer observer. Only this narrowly owned starter
  # is linked to the supervisor. Intensity failure may kill both, never caller.
  # try/after settles the tree even if startup or the supplied check fails.
  def with_tree(max_restarts, check) do
    owner = self()
    token = make_ref()

    {starter, starter_ref} =
      spawn_monitor(fn ->
        # start_link(children, options) returns {:ok, pid} after child startup,
        # or {:error, reason} if startup fails. It links to this starter only.
        {:ok, supervisor} =
          Supervisor.start_link([child_spec({owner, token})],
            strategy: :one_for_one,
            max_restarts: max_restarts,
            max_seconds: 10
          )

        send(owner, {token, :tree, self(), supervisor})

        receive do
          {^token, :stop} -> :ok
        after
          5000 -> :idle_expired
        end

        # stop(supervisor, reason, timeout_ms) synchronously returns :ok after
        # the tree shuts down. This starter cannot reach here after intensity
        # failure: its link terminates it.
        Supervisor.stop(supervisor, :normal, 1000)
      end)

    try do
      supervisor =
        receive do
          {^token, :tree, ^starter, pid} -> pid
        after
          1000 -> raise "supervisor startup did not finish"
        end

      ref = Process.monitor(supervisor)

      try do
        check.(%{supervisor: supervisor, supervisor_ref: ref, token: token, starter: starter})
      after
        settle(starter, token)
        # A fresh witness also works if check consumed the original DOWN.
        witness = Process.monitor(supervisor)
        down(supervisor, witness)
        Process.demonitor(ref, [:flush])
      end
    after
      settle(starter, token)
      Process.demonitor(starter_ref, [:flush])
      drain(token)
    end
  end

  # :one_for_one restarts only the failed child. max_restarts limits restarts
  # within max_seconds (seconds, not milliseconds); exceeding it shuts the
  # supervisor down with :shutdown. These are local failure guards, not uptime
  # promises. All callbacks above are short and local; no external blocking work.

  # An init acknowledgement names the new PID. Inspection is a synchronous
  # supervisor call: after receiving init, it waits for startup to finish, so
  # there is no polling-count race against :restarting. which_children returns
  # [{stable_id, pid_or_status, type, modules}]. Nothing crashes before release.
  def ready(tree) do
    pid =
      receive do
        {token, :initialized, pid} when token == tree.token -> pid
      after
        1000 -> raise "child initialization did not arrive"
      end

    [{:counter, ^pid, :worker, [Counter]}] = Supervisor.which_children(tree.supervisor)
    pid
  end

  # Monitor BEFORE releasing failure; exact ref/PID matching preserves unrelated
  # mailbox traffic. cast submission is not acknowledgement; DOWN witnesses death.
  def crash(pid) do
    ref = Process.monitor(pid)

    try do
      :ok = GenServer.cast(pid, :crash)
      down(pid, ref)
    after
      Process.demonitor(ref, [:flush])
    end
  end

  def down(pid, ref) do
    receive do
      {:DOWN, ^ref, :process, ^pid, reason} -> reason
    after
      2000 -> raise "owned process did not terminate"
    end
  end

  defp settle(starter, token) do
    ref = Process.monitor(starter)
    send(starter, {token, :stop})
    down(starter, ref)
    :ok
  end

  # Only this invocation's finite startup protocol is drained after settlement.
  defp drain(token) do
    receive do
      {^token, :initialized, _pid} -> drain(token)
      {^token, :tree, _starter, _supervisor} -> drain(token)
    after
      0 -> :ok
    end
  end

  # Supervision re-establishes processes according to policy, not their volatile
  # state. Restart is NOT recovery, safe operation retry or guaranteed availability.
  # Recovery would need a separate state source; this counter intentionally has
  # none. Repeated breakage needs correction, not an unlimited restart loop.
end
