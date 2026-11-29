# 15 · Restart policies and cooperative limits

What can supervision restore, and where must a producer respect a work limit? These are two versions of one question: **where does a guarantee begin and end?** A supervisor can restore a process according to lifecycle policy without restoring its previous state. A server can limit accepted work without limiting messages waiting to reach its callbacks. Both tools are useful precisely when we name their boundaries rather than ask them to guarantee everything.

[Chapter 14](14-agents-and-genservers.md) established serialized state ownership and the difference between submission and handling. [Chapter 13](13-lifetime-and-tasks.md) supplied links, monitors, and Task concurrency; [Chapter 10](10-streams-and-files.md) separated demand from retained input. We will combine those ideas, not build a new process framework.

**Every shell command below is invoked from the `elixir-lab` repository root.** Each enters `lab/` in a subshell and puts build output outside the checkout. All four commands should exit successfully, including the contained intentional crashes.

## A supervisor owns lifecycle policy, not the child's value

A **supervisor** is a process linked to its children that enforces policies for starting, restarting, and shutting them down. Unlike an ordinary linked process, it is designed to handle child exit signals and act on them. A **supervision tree** is the hierarchy formed by supervisors and their children. Restarting means starting a new process from a description; it does not resume the dead process's instruction or retain its private state.

[ElixirLab.RestartExperiment](../lab/lib/lesson_043.ex) uses a deliberately small GenServer counter. As before, ordinary arithmetic does not need a process; the counter makes state loss visible. `alias ElixirLab.RestartExperiment.Counter` lets the enclosing module refer to that module as `Counter`. Its explicit **child specification** is:

```elixir
  def child_spec(observer) do
    %{
      id: :counter,
      start: {Counter, :start_link, [observer]},
      restart: :permanent,
      shutdown: 1000,
      type: :worker
    }
  end
```

This map describes a child rather than containing one. The `start` value is a **module/function/argument-list tuple**, often called an MFA. `{Counter, :start_link, [observer]}` instructs the supervisor to invoke `Counter.start_link(observer)`. The outer list supplies one argument, even though that argument itself contains the observer PID and a correlation token.

The `id: :counter` field is the supervisor's internal, stable specification key. It is neither a PID nor an automatically registered process name. This example registers no names.

`type: :worker` distinguishes the child from a supervisor. `shutdown: 1000` gives a shutdown allowance in **milliseconds**: the supervisor sends a shutdown exit signal and waits up to that interval before forcibly killing a child that has not terminated. This ordinary nontrapping counter terminates on the initial shutdown signal; the fixture does not rely on forced killing.

Restart policy answers *which exits call for replacement*:

| Policy | Replacement policy while supervised |
| --- | --- |
| `:permanent` | Restart after any child exit, subject to the supervisor's limits |
| `:transient` | Restart only for abnormal exits: reasons other than `:normal`, `:shutdown`, or `{:shutdown, term}` |
| `:temporary` | Never restart the child, even after an abnormal exit |

The chosen policy is `:permanent`. It does not mean a child survives forever, nor that shutting down the supervisor restarts its children. It means that an exiting child is normally replaced while the supervisor continues operating.

> See official docs on: [Supervisor child specifications and restart policies](https://hexdocs.pm/elixir/1.19.5/Supervisor.html).

## Read the counter initializer

The counter's initializer is an exact, separate excerpt:

```elixir
  @impl true
  def init({owner, token}) do
    send(owner, {token, :initialized, self()})
    {:ok, 0}
  end
```

The acknowledgement identifies the process running initialization. `{:ok, 0}` supplies state to the standard GenServer loop.

The [supervision example](../lab/examples/043-supervision.exs) reads the initial counter, sets it to `5` synchronously, and reads it again. It then deliberately crashes that child. The crash handler calls `exit(:lesson043_crash)` **inside the child**. This is failed work, not normal cleanup. To observe the exit, `ElixirLab.RestartExperiment.crash(old)` installs a monitor first and waits for a `:DOWN` matching both the child PID and the monitor reference.

The supervisor uses strategy `:one_for_one`: when a child requires restart, only that failed child is restarted, not its siblings. There is only one child here.

`Supervisor.which_children(tree.supervisor)` returns tuples of `{id, pid_or_status, type, modules}`. Here readiness is followed by a synchronous inspection matching `{:counter, replacement, :worker, [Counter]}`. In general a child entry can instead contain `:restarting` or `:undefined`; an arbitrary snapshot is not a readiness protocol. The fixture's initialization acknowledgement plus inspection establishes startup before the next controlled action.

## A restart budget is a failure boundary

The tree helper starts its supervisor with the counter specification and a restart budget:

```elixir
        {:ok, supervisor} =
          Supervisor.start_link([child_spec({owner, token})],
            strategy: :one_for_one,
            max_restarts: max_restarts,
            max_seconds: 10
          )
```

The first argument is a list with one child specification. The remaining options give the restart strategy and budget. The call waits for startup, and the match binds `supervisor` only on success, when the result is `{:ok, supervisor_pid}`. Startup can also return an error. `max_seconds: 10` sets a window of ten **seconds**. The shutdown allowance and call timeouts use milliseconds.

The example first gives the supervisor a budget of three restarts and crashes one child. It then starts a separate tree with `max_restarts: 1` and requests another crash as soon as the replacement is ready. The limit counts restarts within the window, not printed reports.

> See official docs on: [Supervisor strategies, restart intensity, and shutdown](https://hexdocs.pm/elixir/1.19.5/Supervisor.html).

**Think it through.** After setting the counter to `5` and crashing it, what will stay the same: the specification ID, the PID, or the counter value? Which callback explains the value you predict? In the second tree, which failure should still allow a replacement, and what should the observer's supervisor monitor report after the next failure?

Run from the repository root. Expect intentional `lesson043_crash` reports and an intensity-limit report. A GenServer termination report, a crash report, and a supervisor child report can all describe **one** child failure. They are not separate failed commands. PIDs, references, timestamps, stack details, and log interleaving vary.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/043-supervision.exs)
```

**Answer.** The first run section prints `before crash: 5`. The old process exits with `:lesson043_crash`. The supervisor still answers inspection for `:counter`, but the replacement PID differs, and `replacement state from init` is `0`: the same start tuple calls the same initializer in a fresh process. The surviving tree is then stopped normally.

The monitor and initialization acknowledgements establish which child exited and when the replacement became available. They do not stop the restart clock. In this run the second failure fell within the ten-second window. A long pause between failures could put the earlier restart outside that window.

In the second tree the first failure gets a replacement. The next failure exceeds the allowed restart intensity: the supervisor reports `reached_max_restart_intensity`, the monitor reports supervisor `:shutdown`, and both observed child PIDs are dead. This guard stops a local restart loop; it does not diagnose the defect or make an unhealthy dependency healthy.

The tempting story is “the supervisor recovered the counter.” More precisely, it restored **a running counter process with configured initial state**. It did not recover volatile `5`, replay a lost operation, undo external effects, or guarantee safe retries. Chapter 12's uncertainty remains: an operation might have produced an effect before its process died. Repeating it could duplicate that effect. No uninterrupted-availability guarantee follows either; there is a replacement interval, and the replacement might fail too.

Why can the observer report shutdown without dying too? It monitors an isolated starter process instead of linking to it. The starter calls `Supervisor.start_link`, so it is linked to the supervisor, which is linked to the counter. If the restart limit brings down the supervisor and its starter, the observer stays outside that chain.

The observer's `try ... after` cleanup asks a surviving starter to stop the tree with `Supervisor.stop(supervisor, :normal, 1000)`. It checks termination with monitors and removes only this invocation's startup messages. It does not depend on a starter killed by the link running cleanup.

## Load needs its own boundary

Replacing a process does not explain how much work to offer it. **Backpressure** is feedback that causes a producer to stop or slow offering work until capacity becomes available. A limit inside a consumer matters only if the producer respects it, or another upstream boundary enforces it.

For ordinary finite independent work, prefer the simpler standard solution. [ElixirLab.CreditExperiment](../lab/lib/lesson_044.ex) defines:

```elixir
  def baseline do
    [1, 2, 3, 4, 5]
    |> Task.async_stream(fn n -> n * n end, max_concurrency: 2, timeout: 1000)
    |> Enum.to_list()
  end
```

The one-argument callback squares each input. The final pipe into `Enum.to_list()` drives the lazy stream. `max_concurrency: 2` bounds concurrently active tasks. By default the stream yields results in input order, even though tasks need not finish in that order. Successful results are `{:ok, value}` tuples; a list of them can print in keyword notation as `[ok: value, ...]`. The timeout applies per task and, with the default timeout policy, expiry exits the caller.

> See official docs on: [Task.async_stream/3 concurrency, ordering, and timeouts](https://hexdocs.pm/elixir/1.19.5/Task.html#async_stream/3).

As in Chapters 10 and 13, this execution limit does not bound arbitrary upstream queues, mailboxes, the already-held input list, or collected output. Ordered output may retain later results while awaiting an earlier one. No physical-memory or speed measurement is established by squaring five integers.

## Two credits make admission explicit

The manual case teaches a different boundary: **admission**, the application's decision to accept a job into its active workload. It intentionally has **no worker Tasks and no custom pending FIFO**. One producer holds the finite remaining-input list. An admission GenServer holds a map of active logical jobs. Squaring happens only when the controller permits completion, within a short callback—not in a blocked callback or a hidden worker pool.

> See official docs on: [GenServer calls, replies, and message callbacks](https://hexdocs.pm/elixir/1.19.5/GenServer.html).

A **credit** is permission to admit one more job. The producer begins with room for two active references. Each accepted job receives a fresh reference, so even duplicate integer values would have distinct identities. At capacity the admission callback returns `{:reply, :busy, state}`: reply `:busy`, preserve state. Otherwise `Map.put(state.active, ref, n)` records the input under its fresh reference, and the callback replies `{:ok, ref}` while increasing admitted count and measured peak occupancy.

Completing a reference uses `Map.pop(state.active, ref)`, which returns `{value, remaining_map}`. For a missing reference the pair is `{nil, unchanged_map}`; because only integers are admitted, this unambiguously means an unknown job and produces `{:error, :unknown_job}` without changing counts. For a known input `n`, completion records `{n, n * n}`, removes its reference, and increments completed count. The producer can then spend the returned capacity on its next input.

The producer's initial filling clause is:

```elixir
  defp produce(boundary, [n | rest], active) when length(active) < 2 do
    {:ok, ref} = Admission.admit(boundary, n)
    produce(boundary, rest, active ++ [{ref, n}])
  end
```

The pattern `[n | rest]` splits a nonempty list into its first input and the remaining list. The `when` guard permits filling only below two active jobs. `++` appends the newly admitted reference and input to the active list. At capacity, another clause waits for protocol messages. A status request reports state but returns no credit. A completion request completes the oldest active reference, refills at most one input, and only then acknowledges the resulting state.

The runner also checks the mailbox after the workload. In `ElixirLab.CreditExperiment.raw_probe/1`, `:sys.suspend(pid, 1000)` acknowledges suspension of ordinary handling while leaving system messages serviceable. While handling is suspended, the probe sends directly to the server and matches the queue-length tuple to bind `count`:

```elixir
        Enum.each(1..6, fn n -> send(pid, {:raw, token, n}) end)
        {:message_queue_len, count} = Process.info(pid, :message_queue_len)
```

**Think it through.** How many results should the Task stream collect, and in what order? For the same five inputs in the credit protocol, which inputs are active and which remain when completions are withheld? What should an extra admission of `99` do? Predict the active inputs just after one completion and the peak by the time all five finish. In the raw probe, how many messages should be queued before resume, matching neither an admission call nor a credit? Would occupying both credits prevent those sends from reaching the mailbox?

Run the [backpressure example](../lab/examples/044-backpressure.exs) from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/044-backpressure.exs)
```

**Answer.** The Task baseline collects `[ok: 1, ok: 4, ok: 9, ok: 16, ok: 25]` in input order. The two-task limit is on execution, not the number of results collected. For admission, follow these controlled producer states; the final print reports counts, while the tests also check the final lists and credits:

| Acknowledged point | Active inputs | Remaining inputs | Credits | Admitted / completed / in flight |
| --- | --- | --- | --- | --- |
| Completions withheld | `1, 2` | `3, 4, 5` | `0` | `2 / 0 / 2` |
| Complete `1`, refill `3` | `2, 3` | `4, 5` | `0` | `3 / 1 / 2` |
| All five complete | None | None | `2` | `5 / 5 / 0` |

The first status reply proves a pause through protocol state, not through waiting briefly for an absent third message. With completions withheld, the producer has zero credits and no admission path until completion is requested. An explicit extra admission of `99` returns `:busy` and adds nothing to active work; a repeated producer status remains equal to the paused snapshot.

The core invariants are:

- `in_flight = admitted - completed`, and `0 <= in_flight <= 2`.
- In controlled producer states, `credits + active_count = 2`.

Completion temporarily reduces active occupancy before refill raises it again. The trace records those actual transitions, not merely a final declared limit. All five jobs complete with measured peak `2`. That is a logical work bound, distinct from the Task baseline's running-process bound.

## A rejected call has already entered the mailbox

A server cannot inspect a request in a callback before that request reaches its mailbox. Therefore even the call that receives `:busy` first had to be queued. Rejecting application admission does **not** create a capacity-two mailbox.

For the raw-message prediction, the measured queue length is `6`. The controller sends six ordinary messages and then issues `Process.info(pid, :message_queue_len)` to the same local process. The inspection request is a signal from that same sender to that same recipient. Signal ordering puts the six messages ahead of the request. Ordinary handling is still suspended, so the server cannot drain them before the snapshot. None of the raw sends checks the credit count.

> See official docs on: [Process inspection](https://www.erlang.org/docs/28/apps/erts/erlang.html#process_info/2), [OTP signal ordering](https://www.erlang.org/docs/28/system/ref_man_processes.html).

Its `after` resumes the server even if the inspection assertion fails. The same sender then issues a status call. Ordering places that call behind the six ordinary messages; its reply acknowledges that the ordinary-message handler counted all six. The stable result is `%{queued: 6, drained: 6}`. The example runs this after completing the workload; the tests additionally run it while both credits are occupied. Active-work admission stays at two while the mailbox still exceeds two.

Raw-message bypass is a **counterexample**, not a safe producer API, and suspension is diagnostic machinery, not production throttling. Six messages disprove a capacity-two mailbox claim; they do not establish a maximum mailbox capacity or performance under hostile load. Callbacks must remain short so that the server can continue making admission and completion decisions.

Nor does the credit invariant bound all retained data. The five inputs were already held as a finite list; results and trace history are retained separately. A real pending FIFO would be another separately bounded resource. This fixture needs none: its existing lists and map suffice. If FIFO enqueue/dequeue were required, `:queue.in(item, queue)` would enqueue at the rear and `:queue.out(queue)` would remove from the front of a nonempty queue. They would not automatically impose mailbox capacity either.

> See official docs on: [Erlang queue insertion and removal](https://www.erlang.org/docs/28/apps/stdlib/queue.html).

## Verify the boundaries and stop at the demonstrated need

**Think it through.** If a supervision check fails before it consumes the child's initialization message, should the tree survive? Which evidence would distinguish cleanup from merely receiving a reply?

**Think it through.** If the queue inspection raises while ordinary handling is suspended, what needs to happen before the next completion call can succeed? Which processes must eventually stop?

Run the focused tests from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/043-supervision_test.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/044-backpressure_test.exs)
```

Each reports **5 tests, 0 failures**; seeds and timings vary.

**Answer.** The tree should stop even if the check never consumes readiness. The [supervision tests](../lab/test/043-supervision_test.exs) check that the supervisor, starter, and child are dead and that no initialization message for that invocation is left. A separate failed-check test confirms unrelated messages remain. The suite also verifies specification fields, new PID and reset state, and intensity shutdown. It captures intentional crash logs locally to assert the reason, rather than silence logging globally.

**Answer.** The server must resume ordinary handling and drain the raw messages. The [backpressure tests](../lab/test/044-backpressure_test.exs) force a diagnostic assertion failure, then check that all six raw messages were counted and that the next completion succeeds. Cleanup finishes the finite workload, observes producer death, then stops the admission server; independent monitors check that both processes die normally, including when an ordinary check fails. The suite also recounts each trace transition to check `admitted - completed` and peak occupancy, and verifies pause, busy rejection, returned credit, all five results, and mailbox excess at full active capacity.

The supervisor handles child restarts. For finite parallel work, a Task stream can limit how many jobs run at once. The manual credit protocol also tells this producer when it must stop submitting work.

The producer runs out of credits when two jobs are active. That observation concerns admission. It gives no evidence that shared reads overwhelm the GenServer or that an ETS table would help. The replacement counter starts at `0` because its `init({owner, token})` callback returns `{:ok, 0}`. A durable snapshot would need a requirement to recover a particular value after a crash. This counter has no such requirement.

Keep the boundaries separate: **restart restores a configured process, not its lost state; execution concurrency is not admission; admission is not mailbox capacity; bounded active work is not bounded total retention**. This completes the process path. The separate, optional [binary data path](16-frames-and-remainders.md) starts from Chapter 09’s byte and text distinction and asks how bytes form a complete message.

---

[Previous: 14](14-agents-and-genservers.md) · [Course](README.md) · [Optional binary path: 16](16-frames-and-remainders.md)
