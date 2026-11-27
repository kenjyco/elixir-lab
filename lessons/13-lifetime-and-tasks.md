# 13 · Lifetime, linked failure, and Tasks

A reply is **application evidence**; a `:DOWN` notification is **lifecycle evidence**. That is the unanswered distinction from [Replies, identity, and timeout ambiguity](12-requests-and-timeouts.md). Receiving a result tells us what the application's protocol reported. It does not independently establish that its worker has terminated. Conversely, learning that a worker terminated does not tell us that its intended business operation succeeded.

How do we observe a worker, share its fate, or own a result using standard tools? We will separate those three relationships before combining them in Task. A **monitor** observes another process's lifetime without adopting its failure. A **link** connects two lifetimes so that failure can propagate. A **Task** packages result-producing work with ownership, correlation, monitoring, and linked lifetime.

**Start in the `elixir-lab` repository root.** The commands below enter `lab/` in a subshell and put Mix build output outside the checkout.

## Observe death without joining the failure

[The monitor example’s worker module](../lab/lib/lesson_038.ex) starts a controlled worker with this function:

```elixir
  def start(action) do
    owner = self()
    spawn_monitor(fn -> worker(owner, action) end)
  end
```

As in Chapter 11, `owner = self()` captures the caller's PID before the zero-argument closure begins executing in the child. `spawn_monitor(fn -> worker(owner, action) end)` atomically starts **and monitors** the child and returns `{pid, ref}`: its PID and this monitor's reference. Atomic here means there is no separate spawn-then-install gap in which the child can die before monitoring begins.

A monitor is **one-way**. The caller observes the child; the child's abnormal termination does not, through this relationship, terminate the caller. `Process.monitor(pid)` installs a monitor on an existing process and returns a reference. Monitoring an already-dead PID still delivers a notification, with reason `:noproc`; it cannot recover that process's original exit reason. Thus separate spawn and monitor calls do not necessarily lose all notification, but can lose the reason we meant to observe.

> See official docs on: [Atomic spawn and monitor](https://hexdocs.pm/elixir/1.19.5/Kernel.html#spawn_monitor/1), [Monitoring an existing process](https://hexdocs.pm/elixir/1.19.5/Process.html#monitor/1).

In the result arm of the same worker, `send/2` delivers the tuple to the owner; the last expression is the worker function's return value, not another message:

```elixir
          {:result, value} ->
            send(owner, {self(), {:result, value}})
            :returned
```

In a receive pattern, `^` pins a name to its existing value. Here `^ref` and `^pid` select this particular monitor and worker, while `reason` is bound by the match. The selection helper is:

```elixir
  def down(pid, ref) do
    receive do
      {:DOWN, ^ref, :process, ^pid, reason} -> reason
    after
      1000 -> raise "worker DOWN did not arrive"
    end
  end
```

Read every field of the five-element tuple:

| Field | Meaning in this PID-monitoring fixture |
| --- | --- |
| `:DOWN` | Lifecycle notification tag |
| `ref` | Identity of this particular monitor |
| `:process` | Type of entity being monitored |
| `pid` | Monitored process |
| `reason` | Why that process exited |

Two monitors of one PID have different references and independent notifications. Matching only the PID would not distinguish them. Unrelated messages remain queued, just as in Chapter 12. For a local PID, `Process.alive?(pid)` is only a snapshot: `true` cannot promise that the process will survive a later operation.

## Stop observing without stopping the worker

The runner's third case starts a separate worker and gives it two monitors: the original `ref` and an independent `witness`. The worker announces readiness, then waits for release. `[:flush]` is a list containing one atom option. Before releasing the worker, the caller makes these two calls:

```elixir
  true = Process.demonitor(ref, [:flush])
  true = Process.demonitor(ref, [:flush])
```

Demonitoring turns off observation; it does not cancel the worker. Without the `:info` option, the return is `true` even if the monitor was already removed. The second call therefore demonstrates why `true` is **not a liveness test**, nor evidence that a monitor was newly removed.

Once demonitoring returns, this monitor will not cause a future `:DOWN` to be placed in the caller's mailbox. A notification might already be queued. `:flush` removes one matching five-field message with this reference in its second position, if present. This is targeted monitor cleanup, not “empty the mailbox.” Use only references owned by this caller, not arbitrary tokens found in other traffic.

> See official docs on: [Independent process monitors](https://hexdocs.pm/elixir/1.19.5/Process.html#monitor/1), [Demonitoring and mailbox flush](https://www.erlang.org/docs/28/apps/erts/erlang.html#demonitor/2).

**Think it through.** The first worker takes `{:result, 42}`. Which value reaches the caller as an application result, and which goes in `:DOWN`? In the second case, the worker calls `exit(:chosen_failure)` instead of returning. Can the observer keep printing? In the third case, after the two demonitor calls and release, which reference can still report death? If you removed the witness too, would a zero-wait receive tell you whether the worker had died?

Run the [monitor example](../lab/examples/038-monitors.exs) from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/038-monitors.exs)
```

**Answer.** The observer selects application result `42`, then separately selects reason `:normal`. The spawning primitive discards `:returned`. Selection order does not mean the worker waits for the result to be consumed before exiting. In the changed case, the monitor reports `:chosen_failure` and the unlinked observer continues. Neither reason certifies business success: a worker can return normally after reporting an application error.

In the third case, the released worker still sends its result; only the **witness** reports `:normal`. The check for the removed reference runs after that independent proof of death. Without the witness, a zero-wait receive would only show what is in the mailbox now, not whether the worker has stopped.

The [monitor tests](../lab/test/038-monitors_test.exs) add a deterministic queued-notification case: receive the exact owned `:DOWN`, send that term back into the mailbox, then demonitor with `:flush`. A separate unrelated `:DOWN` remains recoverable. This deliberately controlled input checks flush behavior without guessing whether a runtime notification is still in transit. Read the ready/go barriers and scoped `stop(pid, ref)` helper in the source after following the model: acknowledgements establish release processing; fresh witness monitors establish termination; neither is replaced by a sleep.

## Share fate through a link

A link is **bidirectional**, regardless of which process established it. `spawn_link(work)` starts a child and links it to the caller atomically, returning the child PID. `Process.link(pid)` links an existing process to the caller and returns `true`. By default, a linked peer's exit with a reason other than `:normal` terminates an ordinary, nontrapping process with the same reason. That process can propagate the failure through its other links. In contrast, an ordinary linked peer ignores a `:normal` exit signal.

The [linked-pair module](../lab/lib/lesson_039.ex) uses the same zero-argument `work` closure with either `spawn_link/1` or `spawn/1`. This inline `if` chooses the primitive by mode:

```elixir
    child = if mode == :spawn_link, do: spawn_link(work), else: spawn(work)
```

The parent monitors the child in every mode. The trapping case starts with plain `spawn/1` and adds `Process.link(child)` while the child waits at its barrier. The outer observer monitors both processes but is **not linked** to either. In the trapping case, the parent first executes this source line:

```elixir
      previous = Process.flag(:trap_exit, true)
```

`Process.flag(:trap_exit, true)` changes the **calling process only** and returns its previous flag value. Trapping turns catchable linked exit signals into mailbox messages of shape `{:EXIT, sender_pid, reason}`. Notice three fields and **no monitor reference**, unlike `:DOWN`. The runner's flag is never changed.

> See official docs on: [Bidirectional links](https://hexdocs.pm/elixir/1.19.5/Process.html#link/1), [Exit signals and trapping](https://hexdocs.pm/elixir/1.19.5/Process.html#exit/2).

**Think it through.** Compare an ordinary linked parent and a monitor-only parent when the child exits with `:child_failed`. Which parent could answer a ping sent after the observer sees the child's death? Now change the linked child's reason to `:normal`. Finally, give the parent both a link and `trap_exit`, and let the child exit with `:chosen_failure`: what linked message can the parent select, and what distinguishes it from its monitor message?

Run the [link example](../lab/examples/039-links.exs) from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/039-links.exs)
```

If your shell is already in `lab/`, use `MIX_BUILD_PATH=../../runs/mix-build mix run examples/039-links.exs`.

**Answer.** Only the first case kills the isolated parent. In the other three cases, the outer observer gets `:alive` in reply to a ping sent **after observed child death**. A reply proves the parent handled a later request, unlike an earlier `alive?` snapshot.

| Parent/child relationship | Child exit | Parent observation or outcome |
| --- | --- | --- |
| Linked, ordinary parent | `:child_failed` | Parent also dies with `:child_failed` |
| Monitor only | `:child_failed` | Parent receives five-field `:DOWN`, survives |
| Linked, ordinary parent | `:normal` | Parent survives; its additional monitor reports death |
| Linked, trapping parent | `:chosen_failure` | Parent receives three-field `:EXIT`, survives |

The markers are `:same_abnormal_reason`, `:parent_survived`, `:normal_did_not_propagate`, and `:exit_handled_flag_restored`. The trapping parent selects `:EXIT` despite also having a monitor. Its `after` restores the previous flag, and it reads back `false` before it finishes. The observer's receive order is not evidence of a fixed arrival order: signal ordering applies to successive signals from the same sender to the same destination, not to notifications from independent processes. “Parent” names an experimental process, not the shell runner; `:child_failed` is an internal exit reason, not the command's exit status.

Trapping is notification handling, not recovery. The child remains dead, no work is restarted, and no result is repaired. Nor are all exit signals trappable: `Process.exit(pid, :kill)` directly sends an untrappable kill signal and the target exits with `:killed`. Distinguish this from `exit(:chosen_failure)` in the worker, which stops the current process, and from sending another process a catchable exit signal. The link fixture does not use forced kills, even for cleanup. Hand-written links and trapping are useful for understanding lifetime contracts, not a recommended replacement for standard application lifecycle tools.

## Own an ordinary result with Task

We can now recognize the obligations hidden by a convenient library. Raw workers needed an explicit result envelope, a reference to select the right traffic, death observation, a failure relationship, and cleanup. [The task ownership example](../lab/lib/lesson_040.ex) uses Task to supply those mechanics for independent calculations.

`Task.async(fn -> square(2) end)` starts a process linked to and monitored by the caller. It takes a zero-argument function and returns a `%Task{}` struct, recalling [named records](07-collection-choices.md). Its `owner` field is the calling PID, `pid` is the worker, and `ref` is its monitor/result-correlation reference. Dot access such as `first.owner` reads a field; none of these fields is the calculated answer.

The first launch in `async_squares()` is:

```elixir
    first = Task.async(fn -> square(2) end)
```

The caller launches a second task for `3` before awaiting either. This later contiguous excerpt performs metadata checks and collects results:

```elixir
        metadata = {first.owner == self(), first.pid != self(), is_reference(first.ref)}
        {metadata, [Task.await(first, 1000), Task.await(second, 1000)]}
```

`Task.await(first, 1000)` gives the owner up to 1000 ms to receive the first task’s result. The owner can collect that result once. A successful await establishes result delivery. To establish that the worker has terminated, use a separate lifetime observation. Passing a Task struct to some other process does not transfer that ownership: awaiting from a nonowner raises `ArgumentError`. Successful result handling includes monitor bookkeeping; do not manually consume Task protocol messages and then expect an ordinary await to work unchanged.

Crucially, exceeding await's timeout **exits the caller**; it does not return `:timeout` as in Chapter 12 or `nil` like yield below. A task failure can also terminate the owner through their link. An async task is an extension of the caller's computation, not an automatic failure-isolation boundary.

> See official docs on: [Task ownership and lifecycle](https://hexdocs.pm/elixir/1.19.5/Task.html), [Starting linked work](https://hexdocs.pm/elixir/1.19.5/Task.html#async/1), [Joining an owned result](https://hexdocs.pm/elixir/1.19.5/Task.html#await/2).

**Think it through.** The direct calls square `2` and `3`. In the async version, what does each metadata check compare, and would the result list change if the task for `3` finished before the task for `2`? Save your prediction for the Task runner below.

## Bound concurrent work, not every kind of storage

Passing the three inputs and their callback to `Task.async_stream` combines Chapter 10's lazy consumption with independent tasks. Read the trailing name/value pairs as keyword options. Elixir permits the brackets around that final list to be omitted. Here is the shared stream constructor:

```elixir
  defp stream(work) do
    Task.async_stream([1, 2, 3], work, max_concurrency: 2, ordered: true, timeout: 5000)
  end
```

Here `work` is a **one-argument** function, invoked with an input element, unlike async's zero-argument closure. `max_concurrency: 2` limits running tasks; `ordered: true` emits results in input order; `timeout: 5000` bounds each task's permitted execution time. With the default stream timeout policy, exceeding that timeout exits the caller. This is not yield's contract.

Construction is lazy: `square_stream()` returns a stream without invoking square callbacks. `Enum.to_list(stream)` drives execution; each success is wrapped as `{:ok, value}`, unlike the bare value returned by await. Enumerating again repeats the work; laziness is not caching.

> See official docs on: [Lazy concurrent mapping and stream options](https://hexdocs.pm/elixir/1.19.5/Task.html#async_stream/3).

In `observed_stream()`, the observer acknowledges both first jobs' starts before releasing either. It releases job `2` first and uses an independent monitor to establish that job's actual normal termination before releasing job `1`. The measured interval runs from the observer's start acknowledgement to its finish acknowledgement. It includes waiting at the release barrier and the calculation, but not process startup or teardown. The observer handles unexpected extra starts too, so its own receive pattern is not what imposes the limit.

**Think it through.** With those releases and `ordered: true`, which input finishes first and in what order should the successes be collected? What peak do you predict for the acknowledged intervals? Would that peak also bound the memory used to collect every result?

Ordered output may buffer completed later results. The concurrency option does not bound arbitrary upstream queues, all retained input, result sizes, or total collected output. This fixture separately bounds input to three elements and collects three answers. With other inputs, those storage questions need separate decisions. Even taking only a prefix downstream can start extra concurrent work; if the requirement is to admit only a fixed input prefix, limit the input before async streaming. No universal memory bound follows from the number `2`.

## A wait ending is not the task ending

The changed Task probe holds a worker behind a barrier. After receiving readiness, its owner executes these lines. The `%{key: value}` map collects the two API returns and the exit reason from a separate monitor:

```elixir
      yielded = Task.yield(task, 0)
      shutdown = Task.shutdown(task, 1000)
      %{yielded: yielded, shutdown: shutdown, death: down(task.pid, witness)}
```

`Task.yield(task, 0)` checks immediately for a result. Yielding can return `{:ok, value}`, an applicable `{:exit, reason}`, or `nil` when there is no reply. `nil` leaves the monitor active; it does not cancel the task. The owner still needs to collect the result or shut down the unfinished task.

`Task.shutdown(task, 1000)` unlinks, sends shutdown, waits, and checks for a reply. It can return `{:ok, reply}`, `{:exit, reason}`, or `nil` depending on what happened; abnormal termination can also exit the caller. The library can kill a task that fails to stop within the shutdown timeout. Once shut down, the Task cannot be awaited or yielded again.

> See official docs on: [Waiting without cancelling](https://hexdocs.pm/elixir/1.19.5/Task.html#yield/2), [Shutting down owned work](https://hexdocs.pm/elixir/1.19.5/Task.html#shutdown/2).

**Think it through.** The held worker never receives its ordinary release. Which field of the map can prove it died, and what reason would distinguish ordinary shutdown from a fallback kill? If the owner stopped after the immediate yield instead, what obligation would remain?

In the final probe, an outer observer monitors both the async worker and its isolated owner before releasing the worker. In the async function, `wait(token, :crash)` waits for the release carrying that token; `exit/1` then stops the current process:

```elixir
            wait(token, :crash)
            exit(:goal040_crash)
```

**Think it through.** Trace the link from the worker to its owner, then the monitors from the outer observer. Which processes should die with `:goal040_crash`? Does an error log from one of those processes mean the shell command failed?

Run the [Task example](../lab/examples/040-tasks.exs) from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/040-tasks.exs)
```

If your shell is already in `lab/`, use `MIX_BUILD_PATH=../../runs/mix-build mix run examples/040-tasks.exs`.

**Answer.** Direct calls and async both give `[4, 9]`. The three `true` values check that the owner is the caller, the worker PID differs from the caller's, and the ref is a reference. The caller launches both tasks before either await, but the owner collects the first task's value first regardless of which task finishes first. This is not a speed comparison; direct calls are simpler for these tiny calculations.

**Answer.** Input `2` finishes first, but `ordered: true` makes its result wait for input `1`. The collected list is `[{:ok, 1}, {:ok, 4}, {:ok, 9}]`, printed as `[ok: 1, ok: 4, ok: 9]`. The trace peaks at two acknowledged active intervals and all three intervals settle. That measures overlap without clocks; it is not a count of every live runtime process or a bound on collected storage.

**Answer.** Both `yielded` and `shutdown` are `nil`; the two calls have different contracts. Yield found no result and left the task outstanding. Shutdown settled the task without collecting a result reply. The independent monitor reports its exact exit reason, `:shutdown`. The nontrapping worker stops on shutdown without relying on a fallback kill, which would produce `:killed`. After yield alone, the worker would still be held and the owner would still need to collect it or shut it down.

**Answer.** Both the worker and its isolated owner die with exactly `:goal040_crash`. The outer observer is unlinked, survives, and reports both monitor reasons. The expected error log stays visible, but the shell command succeeds. PIDs, references, timestamps, rendered functions, stack details, and log/message interleavings are not fixed. Failure isolation calls for a different lifecycle design, such as appropriately supervised unlinked tasks, not manually unlinking ordinary async tasks.

## Verify the lifetime obligations

The examples use finite barriers and scoped cleanup so that evidence is reproducible and fixture-owned processes settle. `try ... after` runs cleanup on ordinary completion or exceptions, including failed assertions. It **cannot** recover an owner terminated directly by an untrapped linked exit: that process does not get to execute its `after` block. The outer crash observer therefore separately witnesses and settles its owned fixture processes. Keep ordinary exception cleanup distinct from abrupt process termination.

The link cleanup test uses `for mode <- [:spawn_link, :monitor, :trap_link] do` to run the same check once for each listed mode. On each pass the name on the left of `<-` holds the next value from the list on its right.

**Think it through.** In the monitor flush test, why put an owned `:DOWN` back into the mailbox before calling demonitor? In the link cleanup test, if the callback raises before release, should either process die with the child's planned failure reason? In the Task stream test, why check each finished PID after awaiting the consumer instead of checking only the peak?

Run the three focused tests from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/038-monitors_test.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/039-links_test.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/040-tasks_test.exs)
```

**Answer.** Requeuing the owned `:DOWN` makes the flush test start with the message already present; it need not guess when the signal arrives. The assertion-failure cleanup stops both unreleased link processes normally, as independent witnesses confirm. A balanced interval count alone does not prove that each job exited, so the Task test also checks the finished PIDs.

Expect **5**, **5**, and **6 tests**, respectively, all with **0 failures**. Seeds and timings vary. The three example commands and three test commands are expected to exit with status `0`, including the runners with contained failures. The [link tests](../lab/test/039-links_test.exs) check actual bidirectional links, exact reasons, later pings, restored flags, and cleanup after callback assertion failure. The [Task tests](../lab/test/040-tasks_test.exs) check metadata, results, each PID's matched start/finish events, peak intervals, job settlement, yield/shutdown death evidence, and crash propagation. They locally capture the intentional crash log to assert its reason; they do not globally silence logging. Monitor and Task cleanup tests also verify that unrelated caller traffic remains available. An empty scoped snapshot after these completed fixtures is not a license for broad mailbox flushing.

## Choose the relationship, then the tool

| Tool | What it supplies | What it does not establish |
| --- | --- | --- |
| Application reply | Protocol-defined result or acknowledgement | Independent death observation |
| Monitor | One-way death notification correlated by reference | Business success, restart, shared failure |
| Link | Bidirectional exit-signal relationship | A result, recovery, isolation |
| Async Task | Owned result, correlation, monitor, linked work | Immunity to task failure or timeout |
| Async stream | Lazy concurrent mapping with a running-task limit | Execution order or a bound on all storage |

A direct function call suffices for the tiny squares. Use a task when independent work needs its own process and an owner to collect the result. Use a monitor when the observation you need is that a particular process has finished.

Carry forward separate questions: **What result was reported? Has the worker died? Should its failure terminate this computation? Who must settle the work?** The next chapter turns to Agent and GenServer: standard tools for serialized state ownership and explicit protocols, rather than a collection of independent result tasks.

---

[Previous: 12](12-requests-and-timeouts.md) · [Course](README.md) · [Next: 14](14-agents-and-genservers.md)
