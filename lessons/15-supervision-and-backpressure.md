# 15 · Restart policies and cooperative limits

What can supervision restore, and where must a producer respect a work limit? These are two versions of one question: **where does a guarantee begin and end?** A supervisor can restore a process according to lifecycle policy without restoring its previous state. A server can limit accepted work without limiting messages waiting to reach its callbacks. Both tools are useful precisely when we name their boundaries rather than ask them to guarantee everything.

[Chapter 14](14-agents-and-genservers.md) established serialized state ownership and the difference between submission and handling. [Chapter 13](13-lifetime-and-tasks.md) supplied links, monitors, and Task concurrency; [Chapter 10](10-streams-and-files.md) separated demand from retained input. We will combine those ideas, not build a new process framework.

The original specifications are [043: supervision](../goals/043-supervision.md) and [044: backpressure](../goals/044-backpressure.md). **Every shell command below is invoked from the `elixir-lab` repository root.** Each enters `lab/` in a subshell and puts build output outside the checkout. All four commands should exit successfully, including the contained intentional crashes.

## A supervisor owns lifecycle policy, not the child's value

A **supervisor** is a process linked to its children that enforces policies for starting, restarting, and shutting them down. Unlike an ordinary linked process, it is designed to handle child exit signals and act on them. A **supervision tree** is the hierarchy formed by supervisors and their children. Restarting means starting a new process from a description; it does not resume the dead process's instruction or retain its private state.

[Lesson043](../lab/lib/lesson_043.ex) uses a deliberately small GenServer counter. As before, ordinary arithmetic does not need a process; the counter makes state loss visible. `alias Lesson043.Counter` lets the enclosing module refer to that module as `Counter`. Its explicit **child specification** is:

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

The `id: :counter` field is the supervisor's internal, stable specification key. It is neither a PID nor an automatically registered process name. This example registers no names. A replacement keeps the specification ID but has a different PID, and a client holding the old PID must not mistake it for the new process.

`type: :worker` distinguishes the child from a supervisor. `shutdown: 1000` gives a shutdown allowance in **milliseconds**: the supervisor sends a shutdown exit signal and waits up to that interval before forcibly killing a child that has not terminated. This ordinary nontrapping counter terminates on the initial shutdown signal; the fixture does not rely on forced killing.

Restart policy answers *which exits call for replacement*:

| Policy | Replacement policy while supervised |
| --- | --- |
| `:permanent` | Restart after any child exit, subject to the supervisor's limits |
| `:transient` | Restart only for abnormal exits: reasons other than `:normal`, `:shutdown`, or `{:shutdown, term}` |
| `:temporary` | Never restart the child, even after an abnormal exit |

The chosen policy is `:permanent`. It does not mean a child survives forever, nor that shutting down the supervisor restarts its children. It means that an exiting child is normally replaced while the supervisor continues operating.

## Same specification, new PID, initial state

The counter's initializer is an exact, separate excerpt:

```elixir
  @impl true
  def init({owner, token}) do
    send(owner, {token, :initialized, self()})
    {:ok, 0}
  end
```

The acknowledgement identifies the process running initialization. `{:ok, 0}` supplies state to the standard GenServer loop. Every invocation initializes to zero; there is no file, other process, or retained checkpoint supplying the old counter value.

The [supervision example](../lab/examples/043-supervision.exs) obtains the initial child, reads `0`, sets it to `5` synchronously, and reads `5`. It then deliberately crashes that child. The crash handler calls `exit(:lesson043_crash)` **inside the child**. This is failed work, not normal cleanup. Submitting its cast does not prove death: `Lesson043.crash/1` installs a monitor first and waits for the exact PID/reference `:DOWN`, obtaining reason `:lesson043_crash`.

The supervisor uses strategy `:one_for_one`: when a child requires restart, only that failed child is restarted, not its siblings. There is only one child here. The replacement executes the same start tuple and initializer, so its state is `0`, not `5`.

Run from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/043-supervision.exs)
```

Read the stable observations rather than copying a particular log:

- `before crash` is `5`.
- The old and replacement PIDs differ, but supervisor inspection still identifies `:counter`.
- `replacement state from init` is `0`.
- The surviving supervisor answers inspection, then the owned tree is stopped normally.

`Supervisor.which_children/1` returns tuples of `{id, pid_or_status, type, modules}`. Here readiness is followed by a synchronous inspection matching `{:counter, replacement, :worker, [Counter]}`. In general a child entry can instead contain `:restarting` or `:undefined`; an arbitrary snapshot is not a readiness protocol. The fixture's initialization acknowledgement plus inspection establishes startup before the next controlled action.

The tempting story is “the supervisor recovered the counter.” More precisely, it restored **a running counter process with configured initial state**. It did not recover volatile `5`, replay a lost operation, undo external effects, or guarantee safe retries. Chapter 12's uncertainty remains: an operation might have produced an effect before its process died. Repeating it could duplicate that effect. No uninterrupted-availability guarantee follows either; there is a replacement interval, and the replacement might fail too.

## A restart budget is a failure boundary

The startup portion of `with_tree/2` contains this exact call:

```elixir
        {:ok, supervisor} =
          Supervisor.start_link([child_spec({owner, token})],
            strategy: :one_for_one,
            max_restarts: max_restarts,
            max_seconds: 10
          )
```

`Supervisor.start_link/2` takes child specifications and options, waits for successful child startup, and returns `{:ok, supervisor_pid}` on success. Startup can instead return an error; the match here requires success. `max_seconds` is in **seconds**, unlike the shutdown and call timeouts in milliseconds.

The second section of the same example changes the restart budget to `max_restarts: 1` within ten seconds. The first intentional failure gets a replacement. The second failure occurs in that window and exceeds the allowed restart intensity, so the supervisor shuts down with reason `:shutdown`. There is no third healthy child promised by this policy. Both observed child PIDs are dead.

This guard stops a local restart loop that exceeds the configured rate; it does not diagnose the defect or make an unhealthy dependency healthy. Expect error reports containing `lesson043_crash` and potentially `reached_max_restart_intensity`. These are intentional and remain visible. Report formatting, PIDs, references, timestamps, stack details, and interleaving with printed observations vary; they are not expected-output constants.

Only after understanding the policies should we inspect the fixture ownership. An **unlinked outer observer** monitors a narrowly owned starter process. That starter calls `Supervisor.start_link`, so the starter—not the observer—is linked to the supervisor. The supervisor is linked to the counter. On intensity failure the linked starter can die too, while the observer survives to report the result. A monitor observes failure without joining it.

`with_tree/2` uses scoped `try ... after` cleanup, synchronous `Supervisor.stop/3` for surviving trees, and matched death notifications. It also settles the starter and drains only this invocation's startup protocol. This is observation scaffolding, not a custom supervisor. The observer's cleanup remains available because it is outside the linked failure; an abruptly killed starter cannot be expected to run an `after` block.

## Load needs its own boundary

Replacing a process does not explain how much work to offer it. **Backpressure** is feedback that causes a producer to stop or slow offering work until capacity becomes available. A limit inside a consumer matters only if the producer respects it, or another upstream boundary enforces it.

For ordinary finite independent work, prefer the simpler standard solution. [Lesson044](../lab/lib/lesson_044.ex) defines:

```elixir
  def baseline do
    [1, 2, 3, 4, 5]
    |> Task.async_stream(fn n -> n * n end, max_concurrency: 2, timeout: 1000)
    |> Enum.to_list()
  end
```

The one-argument callback squares each input. The stream is lazy; `Enum.to_list/1` drives it. `max_concurrency: 2` bounds running Tasks. Default ordered output collects successful results in input order, even though execution need not finish in that order. The result is `[ok: 1, ok: 4, ok: 9, ok: 16, ok: 25]`, keyword notation for five `{:ok, value}` tuples. The timeout applies per task and, with the default timeout policy, expiry exits the caller.

As in Chapters 10 and 13, this execution limit does not bound arbitrary upstream queues, mailboxes, the already-held input list, or collected output. Ordered output may retain later results while awaiting an earlier one. No physical-memory or speed measurement is established by squaring five integers.

## Two credits make admission explicit

The manual case teaches a different boundary: **admission**, the application's decision to accept a job into its active workload. It intentionally has **no worker Tasks and no custom pending FIFO**. One producer holds the finite remaining-input list. An admission GenServer holds a map of active logical jobs. Squaring happens only when the controller permits completion, within a short callback—not in a blocked callback or a hidden worker pool.

A **credit** is permission to admit one more job. The producer begins with room for two active references. Each accepted job receives a fresh reference, so even duplicate integer values would have distinct identities. At capacity the admission callback returns `{:reply, :busy, state}`: reply `:busy`, preserve state. Otherwise `Map.put/3` inserts the reference and input, and the callback replies `{:ok, ref}` while increasing admitted count and measured peak occupancy.

Completing a reference uses `Map.pop/2`, which returns `{value, remaining_map}`. For a missing reference the pair is `{nil, unchanged_map}`; because only integers are admitted, this unambiguously means an unknown job and produces `{:error, :unknown_job}` without changing counts. For a known input `n`, completion records `{n, n * n}`, removes its reference, and increments completed count. The producer can then spend the returned capacity on its next input.

The producer's initial filling clause is:

```elixir
  defp produce(boundary, [n | rest], active) when length(active) < 2 do
    {:ok, ref} = Admission.admit(boundary, n)
    produce(boundary, rest, active ++ [{ref, n}])
  end
```

The list pattern takes the next input; the guard permits filling only below two active jobs. At capacity, another clause waits for protocol messages. A status request reports state but returns no credit. A completion request completes the oldest active reference, refills at most one input, and only then acknowledges the resulting state.

Run the [backpressure example](../lab/examples/044-backpressure.exs) from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/044-backpressure.exs)
```

After the Task baseline, follow these controlled producer states:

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

The bounded counterexample, `raw_probe/2`, makes this distinction visible. As in Chapter 14, `:sys.suspend(pid, 1000)` acknowledges suspension of ordinary message handling while system messages remain serviceable. From one sender the probe sends six raw messages, bypassing `Admission.admit/2`, then inspects `Process.info(pid, :message_queue_len)`. With ordinary handling suspended and no other sender active at that diagnostic point, the measured queue length is `6`.

Its `after` resumes the server even if the inspection assertion fails. The same sender then issues a status call. Ordering places that call behind the six ordinary messages; its reply acknowledges that `handle_info/2` counted all six. The stable result is `%{queued: 6, drained: 6}`. The example runs this after completing the workload; the tests additionally run it while both credits are occupied. Active-work admission stays at two while the mailbox still exceeds two.

Raw-message bypass is a **counterexample**, not a safe producer API, and suspension is diagnostic machinery, not production throttling. Six messages disprove a capacity-two mailbox claim; they do not establish a maximum mailbox capacity or performance under hostile load. Callbacks must remain short so that the server can continue making admission and completion decisions.

Nor does the credit invariant bound all retained data. The five inputs were already held as a finite list; results and trace history are retained separately. A real pending FIFO would be another separately bounded resource. This fixture needs none: its existing lists and map suffice. If FIFO enqueue/dequeue were required, standard Erlang `:queue.in/2` and `:queue.out/1` supply those operations without inventing a queue structure. They would not automatically impose mailbox capacity either.

## Verify the boundaries and stop at the demonstrated need

Run the focused tests from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/043-supervision_test.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/044-backpressure_test.exs)
```

Each reports **5 tests, 0 failures**; seeds and timings vary. The [supervision tests](../lab/test/043-supervision_test.exs) verify specification fields, new PID and reset state, intensity shutdown, and cleanup even when a check fails before readiness is consumed. They capture intentional crash logs locally to assert the reason, rather than silence logging globally.

The [backpressure tests](../lab/test/044-backpressure_test.exs) recount every trace transition to check `admitted - completed` and peak occupancy independently. They prove pause, busy rejection, returned credit, all five results, and the raw mailbox excess at full active capacity. They also force assertion failures during ordinary checking and suspended inspection. Cleanup resumes and drains the diagnostic, finishes the finite producer workload, observes producer death, then stops and observes the admission server. Every owned tree, starter, producer, and server settles; a reply alone is not substituted for death evidence.

The installed contracts for [Supervisor](https://hexdocs.pm/elixir/1.19.5/Supervisor.html), [Task.async_stream/3](https://hexdocs.pm/elixir/1.19.5/Task.html#async_stream/3), [GenServer](https://hexdocs.pm/elixir/1.19.5/GenServer.html), and [`:queue`](https://www.erlang.org/docs/28/apps/stdlib/queue.html) support the distinctions beyond these fixtures. Prefer standard supervision for lifecycle policy and Task streams for ordinary finite bounded parallel work. The manual protocol earns its place here only by exposing how a producer learns to stop offering work.

Two conditional specifications remain deferred, not implemented follow-up exercises. [045: ETS ownership](../goals/045-ets-ownership.md) requires a concrete shared-read need and a GenServer baseline that fails it; neither is demonstrated here. [046: recovery snapshots](../goals/046-recovery-snapshot.md) requires a concrete persistence requirement and an approved durability scope. Losing this deliberately volatile counter's state alone does not pass that gate. Neither ETS nor persistence is needed to explain these results, and no runnable artifacts for those branches are implied.

Keep the boundaries separate: **restart restores a configured process, not its lost state; execution concurrency is not admission; admission is not mailbox capacity; bounded active work is not bounded total retention**. The next chapter, Chapter 16, takes the pure binary branch. It does not require BEAM process machinery: it carries forward explicit state invariants and Chapter 09's byte/text distinction into framing, where the boundary is how bytes form a complete message.

---

[Previous: 14](14-agents-and-genservers.md) · [Course](README.md) · [Next: 16](16-frames-and-remainders.md)
