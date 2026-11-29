# 14 · Standard state holders and protocols

When is a small state callback enough, and when should operations form a named protocol? In [Independent processes and owned state](11-processes-and-state.md), the counter's recursive loop owned a sequence of immutable integers. We supplied its message shapes, replies, and next-state calls ourselves. In [Lifetime, linked failure, and Tasks](13-lifetime-and-tasks.md), Task supplied standard mechanics for owned results. Agent and GenServer now supply standard mechanics for **long-lived, serialized state ownership**.

Serialized means that a particular server executes one callback at a time. A **callback** is a function invoked by a library at a defined point, under a defined argument and return-value contract. Here the library supplies the receive loop, and our callbacks supply the application decisions. Neither tool makes immutable values mutable, makes several requests a transaction, or makes slow work parallel.

**Every shell command below is invoked from the `elixir-lab` repository root.** Each enters `lab/` in a subshell and writes build output outside the checkout. All four commands should exit successfully; rejected requests are ordinary results, not intentional failing commands.

## Agent: send a transformation to the state owner

An Agent holds a value and runs supplied functions against it. The important execution boundary is easy to miss: the public `Agent` function is called by the client, but the supplied callback executes **inside the Agent process**, not inside that client.

[The Agent state-holder example](../lab/lib/lesson_041.ex) starts its baseline with these consecutive lines:

```elixir
    initial = 0
    {:ok, agent} = Agent.start_link(fn -> initial end)
    witness = Process.monitor(agent)
```

The zero-argument function `fn -> initial end` captures the caller's `initial`. After the new process starts, that function runs there and returns the initial state directly. Unlike a GenServer initializer below, an Agent initializer does not wrap its state in `{:ok, state}`. `Agent.start_link` waits for initialization and returns `{:ok, pid}` on success. The match extracts that PID as `agent`. The monitor independently observes termination, using Chapter 13's lifecycle model.

The baseline performs additions with `Agent.update`. Its callback receives current state and returns replacement state. **The callback's return is not the public call's return**: a successful synchronous update returns `:ok` to its caller. The `:ok =` matches that acknowledgement, not the new counter value:

```elixir
      :ok = Agent.update(agent, fn state -> state + 2 end)
      :ok = Agent.update(agent, fn state -> state + 3 end)
```

The operations have these contracts:

| Agent operation | Callback receives | Callback returns | Client receives |
| --- | --- | --- | --- |
| `get` | Current state | A projected value | That value; state is retained |
| `update` | Current state | New state | `:ok` after the update |
| `get_and_update` | Current state | `{reply, new_state}` | Only `reply` |

A projection is a value computed from the state, not necessarily the whole state. The fixture uses `fn state -> state end`, the identity function, to read the whole integer. It could read a selected part of a larger value without replacing that value.

The reset in the source is:

```elixir
      reply = Agent.get_and_update(agent, fn state -> {state, 0} end)
      reset = Agent.get(agent, fn state -> state end)
```

The two-element callback result has deliberately different roles. Its first element is the reply; its second becomes the next state.

> See official docs on: [Agent state ownership](https://hexdocs.pm/elixir/1.19.5/Agent.html), [starting an Agent](https://hexdocs.pm/elixir/1.19.5/Agent.html#start_link/2), [reading state](https://hexdocs.pm/elixir/1.19.5/Agent.html#get/3), [updating state](https://hexdocs.pm/elixir/1.19.5/Agent.html#update/3), [replying and updating together](https://hexdocs.pm/elixir/1.19.5/Agent.html#get_and_update/3).

**Think it through.** After the two additions, what will the read before the reset, the reset reply, and the read after the reset each return? What value does the caller's original `initial` still hold? Hold that prediction while you read the second part of the same example.

## Individual atomic operations do not compose into a transaction

An **atomic state transformation** here means that no other Agent operation can intervene between this callback receiving current state and its returning the replacement. That guarantee does not stretch across separate client calls.

Calling `two_clients(:stale)` or `two_clients(:atomic)` starts two Tasks. Each reads `0`, acknowledges the read, and waits outside the Agent until the owner releases both clients. The actual update choice is this contiguous excerpt:

```elixir
      case mode do
        :stale -> Agent.update(agent, fn _state -> old + 1 end)
        :atomic -> Agent.update(agent, fn state -> state + 1 end)
      end
```

The `case` chooses a branch by matching `mode` against an atom. In the stale branch, `_state` names an intentionally unused parameter, and `old` is captured from the client's earlier read. In the atomic branch, `state` is the argument supplied when the Agent runs the callback. The preliminary reads remain in that branch only to keep the comparison's barrier identical.

**Think it through.** With both clients released only after their reads, predict their old values, their update acknowledgements, and the final count in each mode. Would reversing which client's callback runs first change either final count?

Run the [Agent example](../lab/examples/041-agents.exs) from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/041-agents.exs)
```

**Answer.** The baseline trace is `0 → 2 → 5 → 0`: the read before reset returns `5`, and the reset reply and subsequent read give `{5, 0}`. The original binding still holds `0`, and the monitor witnesses shutdown `:normal`. As in the raw loop, each operation establishes the value supplied to the next; Agent handles the loop and reply bookkeeping.

**Answer.** Each stale callback ignores current state and computes `0 + 1` from its captured read. Serializing those writes just writes `1` twice. Each atomic callback instead adds one to the state the Agent gives it on that turn. The first leaves `1`, so the second receives `1` and leaves `2`, regardless of which client runs first.

| Controlled sequence | Stale callbacks | Atomic callbacks |
| --- | --- | --- |
| Both reads finish before either release | `[0, 0]` | `[0, 0]` |
| First callback transforms current state | `0 → 1` | `0 → 1` |
| Second callback transforms current state | `1 → 1` | `1 → 2` |
| Final read after awaiting both clients | `1` | `2` |

Which client executes first is immaterial and unspecified. Both Task results are `{0, :ok}`: old read plus update acknowledgement, **not** old read plus new state. The fixture awaits both clients before reading final state, so neither outcome can be explained by inspecting too early.

This is a deterministic lost-update demonstration, not a statistical race test. The fresh reference and pinned client PIDs scope the ready/release messages. All barriers are outside Agent callbacks. Putting a blocking barrier inside a serialized state callback would stall the very process needed for further operations.

Agent therefore solves the small shared transformation well. It does not make `get` followed by `update` transactional. Keep the entire decision that needs current state inside one short callback, using `get_and_update` when both a reply and replacement are needed.

## GenServer: name the operations and keep policy in the server

Agent clients supply functions. A reservation service instead benefits from a vocabulary: reserve one slot, release one slot, report status. Callers should request those operations, rather than supply arbitrary replacement-state functions.

[The module implementing the callback protocol](../lab/lib/lesson_042.ex) begins with `use GenServer`. A **behaviour** specifies which callbacks a module implements, how many arguments each takes, and what it should return. Here `use GenServer` connects ElixirLab.ReservationServer’s callbacks to GenServer and supplies the child specification used in the tests. Starting a server takes a separate call.

The client-side startup function uses a `when` guard: this clause matches only when `capacity` is an integer greater than zero. `__MODULE__` means the current module, `ElixirLab.ReservationServer`:

```elixir
  def start_link(capacity) when is_integer(capacity) and capacity > 0 do
    GenServer.start_link(__MODULE__, capacity, [])
  end
```

In `GenServer.start_link(__MODULE__, capacity, [])`, the **caller** asks for a linked server and waits for it to start. The **server** runs `ElixirLab.ReservationServer.init(capacity)` to build its initial state. The empty list supplies no startup options or registered name. Invalid capacities take the next public clause and return `{:error, :invalid_capacity}` without spawning.

Before reading the initializer, distinguish two returns. `{:ok, state}` tells the standard server loop to accept initial state. Only then does startup return `{:ok, pid}` to the client. `@impl true` marks the following function as an implementation of a behaviour callback and enables compiler checks; it is not a runtime message or state assignment.

```elixir
  @impl true
  def init(capacity) when is_integer(capacity) and capacity > 0 do
    {:ok, %{occupied: 0, capacity: capacity}}
  end
```

The state is a map with a positive integer capacity and initially zero occupied slots. The separate invalid `init` clause returns `{:stop, :invalid_capacity}`: initialization is refused, and startup returns `{:error, :invalid_capacity}`. This defends the callback boundary as well as the public wrapper's boundary.

> See official docs on: [GenServer behaviours and state ownership](https://hexdocs.pm/elixir/1.19.5/GenServer.html), [linked startup](https://hexdocs.pm/elixir/1.19.5/GenServer.html#start_link/3), [initialization](https://hexdocs.pm/elixir/1.19.5/GenServer.html#c:init/1).

In the client API, the double backslash `\\` declares a default argument. Calling `reserve(server)` supplies quantity `1`; `reserve(server, quantity)` supplies it explicitly. This omits an entire argument, unlike Chapter 07's omission of keyword-list brackets. `call` submits a request and waits for the server's reply; `1000` is the reply wait in milliseconds. These wrapper bodies execute in the **caller**:

```elixir
  def reserve(server, quantity \\ 1), do: GenServer.call(server, {:reserve, quantity}, 1000)
  def status(server), do: GenServer.call(server, :status, 1000)
```

## Callback tuples are instructions to the standard loop

The server dispatches a call to `handle_call(request, from, state)`. `from` contains the caller PID and a call-identity term. This fixture names it `_from` because the standard reply mechanism suffices; the callback need not construct a raw reply envelope.

A return of `{:reply, reply, new_state}` instructs GenServer to send `reply` to the waiting caller and continue with `new_state`. In the successful reservation clause, the map pattern extracts occupancy and capacity while `= state` also binds the whole map. Chapter 07's existing-key update syntax `%{state | occupied: ...}` constructs a new map, preserving capacity. The literal pattern `1` accepts integer one, not float `1.0`; the guard requires space before incrementing:

```elixir
  @impl true
  def handle_call({:reserve, 1}, _from, %{occupied: n, capacity: c} = state) when n < c do
    {:reply, :ok, %{state | occupied: n + 1}}
  end
```

The following clauses distinguish full from malformed reservations. Integer `1` at capacity replies `{:error, :full}` with the same state. Other quantities reply `{:error, :invalid_reservation}`, again retaining state. Unknown call shapes return `{:error, :invalid_request}`. Status replies with the current map while also retaining it as state; receiving a map does not let the client mutate the server's private binding.

Release uses `GenServer.cast(server, :release)`. A cast dispatches to `handle_cast(request, state)` without a waiting reply recipient. `{:noreply, new_state}` instructs the loop to continue without a client reply:

```elixir
  @impl true
  def handle_cast(:release, %{occupied: n} = state) when n > 0 do
    {:noreply, %{state | occupied: n - 1}}
  end
```

The fallback cast clause preserves state on a release at zero or a malformed release. An ordinary message sent with `send`, such as the test's `:unknown`, is neither a call nor a cast: GenServer dispatches it to `handle_info`. ElixirLab.ReservationServer’s clause ignores the message and returns the current state.

> See official docs on: [synchronous calls](https://hexdocs.pm/elixir/1.19.5/GenServer.html#call/3), [call callbacks](https://hexdocs.pm/elixir/1.19.5/GenServer.html#c:handle_call/3), [asynchronous casts](https://hexdocs.pm/elixir/1.19.5/GenServer.html#cast/2), [cast callbacks](https://hexdocs.pm/elixir/1.19.5/GenServer.html#c:handle_cast/2), [ordinary messages](https://hexdocs.pm/elixir/1.19.5/GenServer.html#c:handle_info/2).

Every supplied transition preserves the **invariant**, a property required across states: `0 <= occupied <= capacity`. Reserve increments only below capacity; release decrements only above zero; rejections preserve state. The bound concerns occupied slots. It is not a bound on mailbox length, concurrent clients, or all memory. Nor does this toy counter track reservation owners or identities.

## Submission is not handling: observe the cast boundary

In the baseline, one caller fills the server, tries a third reservation, then sends a release cast followed by another reservation call. The cast and the following call are signals from the same sender to the same server. Here the later call cannot overtake the cast; its reply is a **barrier** that lets the sender observe that the earlier cast has been handled. This does not impose a total ordering across independent clients.

For the diagnostic, `:sys` is an Erlang module named by an atom. `:sys.suspend(server, 1000)` waits for acknowledgement that the server is suspended: it can handle system messages but not ordinary requests. The [GenServer example](../lab/examples/042-genserver.exs) then executes these consecutive lines inside a `try` block, whose `after` resumes the server:

```elixir
    :ok = :sys.suspend(server, 1000)
    IO.inspect(ElixirLab.ReservationServer.release(server), label: "cast returned while suspended")
```

**Think it through.** At capacity `2`, predict the three reservation replies and the reply to the reservation after release. Then predict what the second release returns during suspension and what the same sender's status call will report after resume. Will `start_link(0)` or `reserve(server, "one")` change that occupancy? What will two further releases do? If another client sends the status call instead, can its reply alone establish that your cast ran?

Run the GenServer example from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/042-genserver.exs)
```

**Answer.** Follow the state through the operations below, reading stable field values rather than map print order. A different client's status reply would not establish the same barrier: its call may reach the server before your cast.

| Operation at capacity `2` | Reply / observation | Occupied after the listed operations are handled |
| --- | --- | --- |
| Start, then status | Map with capacity `2` | `0` |
| Reserve twice | `:ok`, `:ok` | `2` |
| Reserve again | `{:error, :full}` | `2` |
| Release, then reserve | Cast `:ok`, reservation `:ok` | `2` |
| Suspended release, resume, status | Cast `:ok`, then status | `1` |
| Invalid startup `0` | `{:error, :invalid_capacity}` | Existing server unaffected |
| Reserve `"one"` | `{:error, :invalid_reservation}` | `1` |
| Release twice, then status | Zero-floor policy | `0` |

The cast returns `:ok` after suspension is acknowledged but before the server can handle the release, so the distinction does not depend on sleeps or elapsed time. The nested `try ... after` resumes the server before outer cleanup attempts to stop it. After resume, the same-sender status call witnesses the decrement. Suspension is a diagnostic, **not production throttling or backpressure**. Cast `:ok` means submission, not validation, successful handling, or completion. It even returns `:ok` for a dead destination.

## Verify behaviour, then understand fixture ownership

The source awaits or shuts down each owned Task before stopping the Agent, observes `:normal` with a monitor, and cleans up only messages belonging to its run. The [Agent tests](../lab/test/041-agents_test.exs) check the baseline, both controlled client runs, termination, and what remains in the caller's mailbox.

In the [GenServer tests](../lab/test/042-genserver_test.exs), ExUnit's `setup` runs before each test and returns a context map. Here `start_supervised!({ElixirLab.ReservationServer, 2})` starts a child with capacity `2` and returns its PID; it raises if startup fails. The setup returns `%{server: server}`, and a test argument such as `%{server: s}` matches that context and binds the PID as `s`. The tests' `for value <- list do ... end` runs the assertions for each listed input, not in parallel.

ExUnit's fixture supervisor owns this child, rather than linking it to the test process. `use GenServer` supplies `ElixirLab.ReservationServer.child_spec(2)` with the startup instructions, and the supervisor cleans up even after failed assertions. `stop_supervised!(ElixirLab.ReservationServer)` removes the child by **child ID**, here the module name, not its PID. Directly stopping a permanent supervised child could cause a restart instead. The standalone example directly owns its linked server and synchronously stops it in `after`, ending with `owned server still alive: false`.

> See official docs on: [ExUnit fixture callbacks](https://hexdocs.pm/ex_unit/1.19.5/ExUnit.Callbacks.html), [setup context](https://hexdocs.pm/ex_unit/1.19.5/ExUnit.Callbacks.html#setup/1), [starting supervised test children](https://hexdocs.pm/ex_unit/1.19.5/ExUnit.Callbacks.html#start_supervised!/2), [removing supervised test children](https://hexdocs.pm/ex_unit/1.19.5/ExUnit.Callbacks.html#stop_supervised!/1).

**Think it through.** In the Agent mailbox test, should the caller's `{:unrelated, marker}` still be present after running all three probes? What mistake in cleanup could pass the counter-value tests but fail this assertion?

**Think it through.** In the GenServer validation test, one slot is occupied when the client tries to reserve `1.0`. Predict the reply and the next status. In the teardown test, what would establish that the process is gone: the monitor notification, a later cast's return, or both?

Run both focused tests from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/041-agents_test.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/042-genserver_test.exs)
```

Each reports **4 tests, 0 failures**, exit status `0`; seeds and timings vary. The individual outcomes below come from the assertions, not separate lines in the test output.

**Answer.** The Agent test still receives `{:unrelated, marker}` and finds no leftover monitor or coordination messages of the checked shapes. An indiscriminate mailbox drain could leave all counter results correct but discard the marker. The other assertions check exact baseline and client results and that the client and Agent PIDs are dead when the comparison returns.

**Answer.** The float `1.0` does not match the integer-one reservation clause. The caller gets `{:error, :invalid_reservation}` and status still reports one occupied slot out of two. The tests also reject invalid capacities (including `2.0` and `"2"`) and unknown calls, and cover ignored casts/messages, the zero floor, and the suspended-cast barrier. In teardown, the matching `:DOWN` with reason `:shutdown` witnesses termination, and the liveness check confirms the process is gone. The later cast still returns `:ok`; it is not evidence of handling.

## Choose the boundary without inventing guarantees

Agent and GenServer callbacks must remain short and local. One long callback stalls other requests to that state owner; GenServer does not automatically parallelize operations. Synchronous Agent reads/updates default to a `5000` ms timeout, while this GenServer API explicitly uses `1000`. Exceeding these reply waits **exits the caller**; it does not return ElixirLab.DelayedReplyCounter's `:timeout` atom, cancel accepted work, or roll state back.

Keep Chapter 12's effect-versus-observation distinction, but do not transfer its raw late-reply mailbox mechanics to `GenServer.call`. Standard call machinery manages its own reply correlation. The application still cannot conclude from timeout alone that a reservation did not happen, so blindly retrying may repeat an effect. Linked startup is likewise not failure isolation, and neither state holder makes in-memory state durable.

An ordinary value and a direct call suffice when the caller owns the state. An Agent can serialize small transformations of shared state. A GenServer lets the server define which operations callers may request and how to handle each one.

Carry forward three distinctions: **callback return versus caller reply; one serialized operation versus a multi-call transaction; submission versus observed handling**. The next chapter asks who restarts a failed state owner—and what restarting cannot recover automatically.

---

[Previous: 13](13-lifetime-and-tasks.md) · [Course](README.md) · [Next: 15](15-supervision-and-backpressure.md)
