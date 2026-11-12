# 14 · Standard state holders and protocols

When is a small state callback enough, and when should operations form a named protocol? In [Independent processes and owned state](11-processes-and-state.md), the counter's recursive loop owned a sequence of immutable integers. We supplied its message shapes, replies, and next-state calls ourselves. In [Lifetime, linked failure, and Tasks](13-lifetime-and-tasks.md), Task supplied standard mechanics for owned results. Agent and GenServer now supply standard mechanics for **long-lived, serialized state ownership**.

Serialized means that a particular server executes one callback at a time. A **callback** is a function invoked by a library at a defined point, under a defined argument and return-value contract. Here the library supplies the receive loop, and our callbacks supply the application decisions. Neither tool makes immutable values mutable, makes several requests a transaction, or makes slow work parallel.

The original specifications are [041: Agents](../goals/041-agents.md) and [042: GenServer](../goals/042-genserver.md). **Every shell command below is invoked from the `elixir-lab` repository root.** Each enters `lab/` in a subshell and writes build output outside the checkout. All four commands should exit successfully; rejected requests are ordinary results, not intentional failing commands.

## Agent: send a transformation to the state owner

An Agent holds a value and runs supplied functions against it. The important execution boundary is easy to miss: the public `Agent` function is called by the client, but the supplied callback executes **inside the Agent process**, not inside that client.

[Lesson041](../lab/lib/lesson_041.ex) starts its baseline with these consecutive lines:

```elixir
    initial = 0
    {:ok, agent} = Agent.start_link(fn -> initial end)
    witness = Process.monitor(agent)
```

The zero-argument function `fn -> initial end` captures the caller's `initial`. After the new process starts, that function runs there and returns the initial state directly. Unlike a GenServer initializer below, an Agent initializer does not wrap its state in `{:ok, state}`. `Agent.start_link` waits for initialization and returns `{:ok, pid}` on success. The match extracts that PID as `agent`. The monitor independently observes termination, using Chapter 13's lifecycle model.

The baseline performs additions with `Agent.update`. Its callback receives current state and returns replacement state. **The callback's return is not the public call's return**: a successful synchronous update returns `:ok` to its caller. The operations have these contracts:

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

The two-element callback result has deliberately different roles. Its first element returns the old state to the caller; its second becomes the next state. After adding `2` and then `3`, `reply` is `5` and `reset` is `0`. The caller's original binding is still `0`: no callback can retroactively rewrite that captured binding.

Run the [Agent example](../lab/examples/041-agents.exs) from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/041-agents.exs)
```

The baseline trace is `0 → 2 → 5 → 0`, with total `5`, reset reply/state pair `{5, 0}`, and witnessed shutdown `:normal`. This is the same immutable-state model as the raw loop: each operation establishes the value supplied to the next operation. Agent saves us from implementing the loop and reply bookkeeping.

## Individual atomic operations do not compose into a transaction

An **atomic state transformation** here means that no other Agent operation can intervene between this callback receiving current state and its returning the replacement. That guarantee does not stretch across separate client calls.

The changed fixture, `two_clients/1`, starts two Tasks. Each reads `0`, acknowledges the read, and waits outside the Agent until the owner releases both clients. The actual update choice is this contiguous excerpt:

```elixir
      case mode do
        :stale -> Agent.update(agent, fn _state -> old + 1 end)
        :atomic -> Agent.update(agent, fn state -> state + 1 end)
      end
```

In the stale case, `_state` names an intentionally unused parameter. The callback is given the Agent's current state but ignores it. It instead uses the client's captured `old`. Both clients captured `0`; both callbacks therefore return `1`. Serializing those writes merely makes them write `1` one after the other.

In the atomic case, each callback uses its **current argument**, not the captured earlier read. Whichever client goes first transforms `0` into `1`; the other transforms `1` into `2`. The preliminary reads remain in this version only to keep the comparison's barrier identical.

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

[Lesson042](../lab/lib/lesson_042.ex) begins with `use GenServer`. A **behaviour** specifies callback names, arities, and contracts. `use GenServer` declares that behaviour and supplies standard setup/support, including the child specification later used by the tests. It does not start a server by itself. No macro internals are needed to use this contract.

The client-side startup function is:

```elixir
  def start_link(capacity) when is_integer(capacity) and capacity > 0 do
    GenServer.start_link(__MODULE__, capacity, [])
  end
```

`__MODULE__` means the current module, `Lesson042`. `GenServer.start_link/3` takes the callback module, its initialization argument, and options; `[]` supplies no startup options or registered name. The public function runs in its caller, starts a linked process, and waits for that process's `init/1` callback to finish. Invalid capacities take the next public clause and return `{:error, :invalid_capacity}` without spawning.

Before reading the initializer, distinguish two returns. `{:ok, state}` tells the standard server loop to accept initial state. Only then does startup return `{:ok, pid}` to the client. `@impl true` marks the following function as an implementation of a behaviour callback and enables compiler checks; it is not a runtime message or state assignment.

```elixir
  @impl true
  def init(capacity) when is_integer(capacity) and capacity > 0 do
    {:ok, %{occupied: 0, capacity: capacity}}
  end
```

The state is a map with a positive integer capacity and initially zero occupied slots. The separate invalid `init` clause returns `{:stop, :invalid_capacity}`: initialization is refused, and startup returns `{:error, :invalid_capacity}`. This defends the callback boundary as well as the public wrapper's boundary.

The client API includes:

```elixir
  def reserve(server, quantity \\ 1), do: GenServer.call(server, {:reserve, quantity}, 1000)
  def status(server), do: GenServer.call(server, :status, 1000)
```

The double backslash `\\` declares a default argument. Calling `reserve(server)` supplies quantity `1`; `reserve(server, quantity)` supplies it explicitly. These are `reserve/1` and `reserve/2`, unlike Chapter 07's omitted brackets around a keyword-list argument. The `1000` is a finite reply wait in milliseconds. `call` submits a request and waits for the server's reply; these wrapper bodies still execute in the **caller**.

## Callback tuples are instructions to the standard loop

The server dispatches a call to `handle_call(request, from, state)`. `from` contains the caller PID and a call-identity term. This fixture names it `_from` because the standard reply mechanism suffices; the callback need not construct a raw reply envelope.

A return of `{:reply, reply, new_state}` instructs GenServer to send `reply` to the waiting caller and continue with `new_state`. With that contract in mind, the successful reservation clause is:

```elixir
  @impl true
  def handle_call({:reserve, 1}, _from, %{occupied: n, capacity: c} = state) when n < c do
    {:reply, :ok, %{state | occupied: n + 1}}
  end
```

The map pattern extracts occupancy and capacity while `= state` retains the whole map. Chapter 07's existing-key update syntax `%{state | occupied: ...}` constructs a new map, preserving capacity. The literal pattern `1` accepts integer one, not float `1.0`. The guard requires space before incrementing.

The following clauses distinguish full from malformed reservations. Integer `1` at capacity replies `{:error, :full}` with the same state. Other quantities reply `{:error, :invalid_reservation}`, again retaining state. Unknown call shapes return `{:error, :invalid_request}`. Status replies with the current map while also retaining it as state; receiving a map does not let the client mutate the server's private binding.

Release uses `GenServer.cast(server, :release)`. A cast dispatches to `handle_cast(request, state)` without a waiting reply recipient. `{:noreply, new_state}` instructs the loop to continue without a client reply:

```elixir
  @impl true
  def handle_cast(:release, %{occupied: n} = state) when n > 0 do
    {:noreply, %{state | occupied: n - 1}}
  end
```

The fallback cast clause preserves state, including release at zero and malformed releases. Ordinary `send/2` messages go to `handle_info/2`, not `handle_cast/2`; this module ignores those too. These are explicit fixture policies, not automatic validation performed by GenServer.

Every supplied transition preserves the **invariant**, a property required across states: `0 <= occupied <= capacity`. Reserve increments only below capacity; release decrements only above zero; rejections preserve state. The bound concerns occupied slots. It is not a bound on mailbox length, concurrent clients, or all memory. Nor does this toy counter track reservation owners or identities.

## Submission is not handling: observe the cast boundary

Run the [GenServer example](../lab/examples/042-genserver.exs) from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/042-genserver.exs)
```

Read stable field values rather than map print order:

| Operation at capacity `2` | Reply / observation | Occupied afterward |
| --- | --- | --- |
| Start, then status | Map with capacity `2` | `0` |
| Reserve twice | `:ok`, `:ok` | `2` |
| Reserve again | `{:error, :full}` | `2` |
| Release, then reserve | Cast `:ok`, reservation `:ok` | `2` |
| Suspended release, resume, status | Cast `:ok`, then status | `1` |
| Invalid startup `0` | `{:error, :invalid_capacity}` | Existing server unaffected |
| Reserve `"one"` | `{:error, :invalid_reservation}` | `1` |
| Release twice, then status | Zero-floor policy | `0` |

The baseline release and subsequent reserve come from the **same sender** to one server. Under the ordinary ordering used here, the later call cannot overtake that cast. The reply to that call is a **barrier** establishing that the preceding release was handled. A status call provides the same kind of observation. This does not impose a total ordering across independent clients.

The changed case proves the weaker meaning of cast's immediate return. `:sys` is an Erlang module named by an atom, rather than an Elixir module alias. `:sys.suspend(server, 1000)` acknowledges that the server is suspended: it handles system messages, not ordinary casts. Only after that acknowledgement does the example call release, which still returns `:ok`. Thus the return precedes handling without any inference from sleeps or elapsed time.

The nested `try ... after` always resumes the server before outer cleanup attempts to stop it. After resume, the same-sender status call witnesses occupancy `1`. Suspension is controlled diagnostic teaching machinery, **not production throttling or backpressure**. Cast `:ok` means submission, not validation, successful handling, or completion. It even returns `:ok` for a dead destination.

## Verify behaviour, then understand fixture ownership

Run both focused tests from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/041-agents_test.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/042-genserver_test.exs)
```

Each reports **4 tests, 0 failures**, exit status `0`; seeds and timings vary. [The Agent tests](../lab/test/041-agents_test.exs) check exact baseline values, both controlled interleavings, dead client/Agent PIDs, and preservation of unrelated caller traffic. The source awaits or shuts down each owned Task before stopping the Agent, observes `:normal` with a monitor, and uses scoped cleanup rather than flushing arbitrary messages.

[The GenServer tests](../lab/test/042-genserver_test.exs) establish state after each transition, reject capacities including `2.0` and `"2"`, and reject quantities including `1.0`. Their `for value <- list do ... end` syntax runs the assertions for each listed input; it does not create parallel work. They also cover unknown calls, ignored casts/messages, the zero floor, and the suspended-cast barrier.

Only now consider their startup machinery. ExUnit's `setup` runs before each test and returns a context map. Here it starts a server with `start_supervised!({Lesson042, 2})`, then returns `%{server: server}`. A test argument such as `%{server: s}` pattern-matches that context and binds the PID as `s`.

`start_supervised!` uses ExUnit's owned fixture supervisor, not a link from the server to the test process. It returns the child PID on success and raises if startup fails. `use GenServer` supplied `child_spec/1`, the description telling this supervisor how to start the child. Automatic cleanup settles the child even after failed assertions; full supervision design belongs to the next chapter.

The deliberate teardown test uses `stop_supervised!(Lesson042)`. That argument is the **child ID**, here the default module name, not the PID. Directly calling `GenServer.stop` on a permanent supervised child could cause a restart, defeating the intended removal. Stopping through the fixture supervisor removes the owned child correctly. A monitor witnesses reason `:shutdown`; a later cast to that dead PID still returns `:ok`, confirming submission is not success. The standalone example instead directly owns its linked server and synchronously stops it in `after`, ending with `owned server still alive: false`.

## Choose the boundary without inventing guarantees

Agent and GenServer callbacks must remain short and local. One long callback stalls other requests to that state owner; GenServer does not automatically parallelize operations. Synchronous Agent reads/updates default to a `5000` ms timeout, while this GenServer API explicitly uses `1000`. Exceeding these reply waits **exits the caller**; it does not return Lesson037's `:timeout` atom, cancel accepted work, or roll state back.

Keep Chapter 12's effect-versus-observation distinction, but do not transfer its raw late-reply mailbox mechanics to `GenServer.call`. Standard call machinery manages its own reply correlation. The application still cannot conclude from timeout alone that a reservation did not happen, so blindly retrying may repeat an effect. Linked startup is likewise not failure isolation, and neither state holder makes in-memory state durable.

The installed contracts for [Agent](https://hexdocs.pm/elixir/1.19.5/Agent.html), [GenServer](https://hexdocs.pm/elixir/1.19.5/GenServer.html), and [ExUnit callbacks](https://hexdocs.pm/ex_unit/1.19.5/ExUnit.Callbacks.html) support these boundaries. Choose ordinary values and direct calls when no shared process state is needed; choose Agent for small state transformations; choose GenServer when named, controlled operations and server-side policy earn their extra structure.

Carry forward three distinctions: **callback return versus caller reply; one serialized operation versus a multi-call transaction; submission versus observed handling**. The next chapter asks who restarts a failed state owner—and what restarting cannot recover automatically.

---

[Previous: 13](13-lifetime-and-tasks.md) · [Course](README.md) · [Next: 15](15-supervision-and-backpressure.md)
