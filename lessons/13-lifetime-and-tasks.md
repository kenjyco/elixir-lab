# 13 · Lifetime, linked failure, and Tasks

A reply is **application evidence**; a `:DOWN` notification is **lifecycle evidence**. That is the unanswered distinction from [Replies, identity, and timeout ambiguity](12-requests-and-timeouts.md). Receiving a result tells us what the application's protocol reported. It does not independently establish that its worker has terminated. Conversely, learning that a worker terminated does not tell us that its intended business operation succeeded.

How do we observe a worker, share its fate, or own a result using standard tools? We will separate those three relationships before combining them in Task. A **monitor** observes another process's lifetime without adopting its failure. A **link** connects two lifetimes so that failure can propagate. A **Task** packages result-producing work with ownership, correlation, monitoring, and linked lifetime.

The original specifications are [038: monitors](../goals/038-monitors.md), [039: links](../goals/039-links.md), and [040: tasks](../goals/040-tasks.md). **Every shell command below is invoked from the `elixir-lab` repository root.** Mix enters `lab/` in a subshell and places build output outside the checkout. All three examples and three focused test commands should exit with status `0`, including the contained intentional crashes. The Task example deliberately leaves its expected error log visible.

## Observe death without joining the failure

[Lesson038](../lab/lib/lesson_038.ex) starts a controlled worker with this function:

```elixir
  def start(action) do
    owner = self()
    spawn_monitor(fn -> worker(owner, action) end)
  end
```

As in Chapter 11, `owner = self()` captures the caller's PID before the zero-argument closure begins executing in the child. `spawn_monitor/1` atomically starts **and monitors** the child and returns `{pid, ref}`: its PID and this monitor's reference. Atomic here means there is no separate spawn-then-install gap in which the child can die before monitoring begins.

A monitor is **one-way**. The caller observes the child; the child's abnormal termination does not, through this relationship, terminate the caller. `Process.monitor(pid)` installs a monitor on an existing process and returns a reference. Monitoring an already-dead PID still delivers a notification, with reason `:noproc`; it cannot recover that process's original exit reason. Thus separate spawn and monitor calls do not necessarily lose all notification, but can lose the reason we meant to observe.

The worker explicitly sends `{worker_pid, {:result, value}}` for a result action, then returns `:returned`. That return is discarded by the spawning primitive. The baseline sends application value `42` and then terminates normally. The monitor reports neither `42` nor `:returned`: ordinary function completion has exit reason `:normal`.

The exact selection helper is:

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

The pins require the existing reference and PID, rather than rebinding them. Two monitors of one PID have different references and independent notifications. Matching only the PID would not distinguish those observations. Unrelated messages remain queued, just as in Chapter 12.

Run the [monitor example](../lab/examples/038-monitors.exs) from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/038-monitors.exs)
```

Its first section selects application result `42`, then separately selects reason `:normal`. This is the observer's selection order, not a claim that the worker waits for result consumption before exiting. The changed action calls `exit(:chosen_failure)` in the worker: the observer receives `:chosen_failure` and continues printing. `exit/1` stops the **executing process** with the supplied reason; it does not return an error value to its caller.

Neither reason is a business-success certificate. A worker can return normally after reporting an application error, or after doing the wrong work. A monitor knows process termination, not the meaning of an application's result. Likewise, `Process.alive?/1` takes a local PID and returns a momentary snapshot. A `true` result cannot promise that the process will survive a later operation.

## Stop observing without stopping the worker

The example's third section starts a separate worker and gives it two monitors: the original `ref` and an independent `witness`. The worker announces readiness, then waits for release. Before releasing it, the caller performs these exact consecutive calls:

```elixir
  true = Process.demonitor(ref, [:flush])
  true = Process.demonitor(ref, [:flush])
```

`[:flush]` is a list containing one atom option. Demonitoring turns off observation; it does not cancel the worker. Without the `:info` option, the return is `true` even if the monitor was already removed. The second call therefore demonstrates why `true` is **not a liveness test**, nor evidence that a monitor was newly removed.

Once demonitoring returns, this monitor will not cause a future `:DOWN` to be placed in the caller's mailbox. A notification might already be queued. `:flush` removes one matching five-field message with this reference in its second position, if present. This is targeted monitor cleanup, not “empty the mailbox.” Use only references owned by this caller, not arbitrary tokens found in other traffic.

The example releases the worker, receives its result, and obtains `:normal` from the **witness** monitor. Only after independently proving death does it check that no notification remains for the removed reference. A zero-wait receive is a mailbox snapshot, not a short silence from which death is inferred.

The [monitor tests](../lab/test/038-monitors_test.exs) add a deterministic queued-notification case: receive the exact owned `:DOWN`, send that term back into the mailbox, then demonitor with `:flush`. A separate unrelated `:DOWN` remains recoverable. This deliberately controlled input checks flush behavior without guessing whether a runtime notification is still in transit. Read the ready/go barriers and scoped `stop/2` helper in the source after following the model: acknowledgements establish release processing; fresh witness monitors establish termination; neither is replaced by a sleep.

## Share fate through a link

A link is **bidirectional**, regardless of which process installed it. `spawn_link/1` starts a child and links it to the caller atomically, returning the child PID. `Process.link(pid)` links an existing process to the caller and returns `true`. By default, a linked peer's exit with a reason other than `:normal` terminates an ordinary, nontrapping process with the same reason. That process can propagate the failure through its other links. In contrast, an ordinary linked peer ignores a `:normal` exit signal.

Before reading the test scaffolding, follow the four scenarios in [Lesson039](../lab/lib/lesson_039.ex):

| Parent/child relationship | Child exit | Parent observation or outcome |
| --- | --- | --- |
| Linked, ordinary parent | `:child_failed` | Parent also dies with `:child_failed` |
| Monitor only | `:child_failed` | Parent receives five-field `:DOWN`, survives |
| Linked, ordinary parent | `:normal` | Parent survives; its additional monitor reports death |
| Linked, trapping parent | `:chosen_failure` | Parent receives three-field `:EXIT`, survives |

An outer observer is **not linked** to either fixture process. It monitors both, so it can establish their outcomes without being pulled into their failure. In surviving cases it also sends a ping **after observed child death** and receives `:alive`. This is stronger evidence of continued handling than merely taking an earlier `alive?` snapshot.

Run the [link example](../lab/examples/039-links.exs) from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/039-links.exs)
```

The stable outcome markers are `:same_abnormal_reason`, `:parent_survived`, `:normal_did_not_propagate`, and `:exit_handled_flag_restored`. “Parent” here names an isolated experimental process, not the shell runner. Do not infer a fixed arrival order for notifications from independent processes.

In the trapping case, the parent executes this source line:

```elixir
      previous = Process.flag(:trap_exit, true)
```

`Process.flag/2` changes the **calling process only** and returns its previous flag value. Trapping converts catchable incoming exit signals into mailbox notifications of shape `{:EXIT, sender_pid, reason}`. Notice three fields and **no monitor reference**, unlike `:DOWN`. The fixture still has monitors too, but it deliberately selects and reports the linked `:EXIT` in this mode. Its `after` restores the parent's previous flag; a readback reports `false` before that isolated parent finishes. The runner's flag is never changed.

Trapping is notification handling, not recovery. The child remains dead, no work is restarted, and no result is repaired. Nor are all exit signals trappable: `Process.exit(pid, :kill)` directly sends an untrappable kill signal and the target exits with `:killed`. Distinguish this from `exit/1`, which stops the current process, and from ordinary catchable exit signals sent using `Process.exit/2`. The link fixture does not use forced kills, even for cleanup. Hand-written links and trapping are useful for understanding lifetime contracts, not a recommended replacement for standard application lifecycle tools.

## Own an ordinary result with Task

We can now recognize the obligations hidden by a convenient library. Raw workers needed an explicit result envelope, a reference to select the right traffic, death observation, a failure relationship, and cleanup. [Lesson040](../lab/lib/lesson_040.ex) uses Task to supply those mechanics for independent calculations.

`Task.async/1` starts a process linked to and monitored by the caller. It takes a zero-argument function and returns a `%Task{}` struct, recalling [named records](07-collection-choices.md). Its `owner` field is the calling PID, `pid` is the worker, and `ref` is its monitor/result-correlation reference. Dot access such as `first.owner` reads a field; none of these fields is the calculated answer.

The first launch in `async_squares/0` is:

```elixir
    first = Task.async(fn -> square(2) end)
```

The function also starts a second task for `3` before awaiting either. This later contiguous excerpt performs metadata checks and collects results:

```elixir
        metadata = {first.owner == self(), first.pid != self(), is_reference(first.ref)}
        {metadata, [Task.await(first, 1000), Task.await(second, 1000)]}
```

`Task.await/2` returns the task's ordinary result, once, to its owner. Passing a Task struct to some other process does not transfer that ownership: awaiting from a nonowner raises `ArgumentError`. Successful result handling includes monitor bookkeeping; do not manually consume Task protocol messages and then expect an ordinary await to work unchanged.

Crucially, exceeding await's timeout **exits the caller**; it does not return `:timeout` like Lesson037 or `nil` like yield below. A task failure can also terminate the owner through their link. An async task is an extension of the caller's computation, not an automatic failure-isolation boundary.

Run the [Task example](../lab/examples/040-tasks.exs) from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/040-tasks.exs)
```

Direct squares are `[4, 9]`; async squares return `{{true, true, true}, [4, 9]}`. These verify values and metadata relationships, not a speed improvement. For arithmetic this small, direct calls are simpler. Task becomes useful when genuinely independent work warrants a separate execution context.

## Bound concurrent work, not every kind of storage

`Task.async_stream/3` combines Chapter 10's lazy consumption with independent tasks. The shared stream constructor is:

```elixir
  defp stream(work) do
    Task.async_stream([1, 2, 3], work, max_concurrency: 2, ordered: true, timeout: 5000)
  end
```

Here `work` is a **one-argument** function, invoked with an input element, unlike async's zero-argument closure. The final arguments are keyword options with the surrounding list brackets omitted. `max_concurrency: 2` limits running tasks; `ordered: true` emits results in input order; `timeout: 5000` bounds each task's permitted execution time. With the default stream timeout policy, exceeding that timeout exits the caller. This is not yield's contract.

Construction is lazy: `square_stream/0` returns a stream without invoking square callbacks. `Enum.to_list(stream)` drives execution and returns `[{:ok, 1}, {:ok, 4}, {:ok, 9}]`. Inspection may print the equivalent keyword notation `[ok: 1, ok: 4, ok: 9]`. Each success is wrapped as `{:ok, value}`, unlike the bare value returned by await. Enumerating again repeats the work; laziness is not caching.

Ordered results do **not** mean ordered execution. The controlled `observed_stream/0` proves the difference: jobs for `1` and `2` both acknowledge starting before either is released. Job `2` is released first, acknowledges finishing, and an independent monitor proves its actual normal termination **before job `1` is released**. Nevertheless the collected results remain `1`, `4`, `9`. The later input's result waits for input order.

The observer records start/finish events and acknowledges each. An active measured interval runs from the observer acknowledging start through its acknowledging finish; it includes waiting at the release barrier and arithmetic, not process startup or teardown. Recounting the trace gives peak `2`, with all three intervals settled at the end. The observer handles unexpected extra starts too, rather than hiding them while awaiting a particular finish. Thus this trace demonstrates overlap and the bound for the stated measurement without clock-based guesses. It is not a timing benchmark or a measurement of every live runtime process.

Ordered output may buffer completed later results. The concurrency option does not bound arbitrary upstream queues, all retained input, result sizes, or total collected output. This fixture separately bounds input to three elements and collects three answers. With other inputs, those storage questions need separate decisions. Even taking only a prefix downstream can start extra concurrent work; if the requirement is to admit only a fixed input prefix, limit the input before async streaming. No universal memory bound follows from the number `2`.

## A wait ending is not the task ending

The changed Task probe holds a worker behind a barrier. After readiness is acknowledged, it executes these consecutive lines:

```elixir
      yielded = Task.yield(task, 0)
      shutdown = Task.shutdown(task, 1000)
      %{yielded: yielded, shutdown: shutdown, death: down(task.pid, witness)}
```

`Task.yield/2` waits temporarily: it can return `{:ok, value}`, an applicable `{:exit, reason}`, or `nil` when no reply arrives. Here zero-wait yield returns `nil` while leaving the monitor active and the held task running. It has not cancelled anything. Starting async creates an obligation to settle the result: await it, or use yield and explicitly shut down unfinished work.

`Task.shutdown/2` unlinks, sends shutdown, waits, and checks for a reply. It can return `{:ok, reply}`, `{:exit, reason}`, or `nil` depending on what happened; abnormal termination can also exit the caller. Here it returns `nil`; the independent witness reports `:shutdown`, yielding `%{yielded: nil, shutdown: nil, death: :shutdown}`. **The death evidence is the witness, not either nil.** The library can kill a task that fails to stop within the shutdown timeout, but this nontrapping fixture must stop with exactly `:shutdown`; it does not rely on fallback killing. Once shut down, the Task cannot be awaited or yielded again.

The final probe deliberately crashes an async task with `:goal040_crash`. An unlinked outer observer monitors both the Task and its isolated owner before releasing the crash. Both death reasons are exactly `:goal040_crash`. The example emits an expected Task error log containing that reason. PIDs, references, function rendering, timestamps, stack details, and log/message interleavings are not fixed output. The observer survives, so the command still succeeds. Failure isolation would require a different lifecycle design, such as appropriately supervised unlinked tasks; this chapter does not implement that design or recommend unlinking ordinary async tasks by hand.

## Verify the lifetime obligations

The examples use finite barriers and scoped cleanup so that evidence is reproducible and fixture-owned processes settle. `try ... after` runs cleanup on ordinary completion or exceptions, including failed assertions. It **cannot** recover an owner terminated directly by an untrapped linked exit: that process does not get to execute its `after` block. The outer crash observer therefore separately witnesses and settles its owned fixture processes. Keep ordinary exception cleanup distinct from abrupt process termination.

Run the three focused tests from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/038-monitors_test.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/039-links_test.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/040-tasks_test.exs)
```

Expect **5**, **5**, and **6 tests**, respectively, all with **0 failures**. Seeds and timings vary. The [link tests](../lab/test/039-links_test.exs) check actual bidirectional links, exact reasons, later pings, restored flags, and cleanup after callback assertion failure. The [Task tests](../lab/test/040-tasks_test.exs) check metadata, results, each PID's matched start/finish events, peak intervals, job settlement, yield/shutdown death evidence, and crash propagation. They locally capture the intentional crash log to assert its reason; they do not globally silence logging. Monitor and Task cleanup tests also verify that unrelated caller traffic remains available. An empty scoped snapshot after these completed fixtures is not a license for broad mailbox flushing.

## Choose the relationship, then the tool

| Tool | What it supplies | What it does not establish |
| --- | --- | --- |
| Application reply | Protocol-defined result or acknowledgement | Independent death observation |
| Monitor | One-way death notification correlated by reference | Business success, restart, shared failure |
| Link | Bidirectional exit-signal relationship | A result, recovery, isolation |
| Async Task | Owned result, correlation, monitor, linked work | Immunity to task failure or timeout |
| Async stream | Lazy concurrent mapping with a running-task limit | Execution order or a bound on all storage |

The installed contracts for [monitor](https://hexdocs.pm/elixir/1.19.5/Process.html#monitor/1), [demonitor](https://www.erlang.org/docs/28/apps/erts/erlang.html#demonitor/2), [link](https://hexdocs.pm/elixir/1.19.5/Process.html#link/1), [exit signals](https://hexdocs.pm/elixir/1.19.5/Process.html#exit/2), and [Task](https://hexdocs.pm/elixir/1.19.5/Task.html) support these distinctions beyond the fixtures. Prefer direct functions for tiny calculations, Task for independent result work, and standard lifecycle abstractions rather than growing these observation fixtures into a framework.

Carry forward separate questions: **What result was reported? Has the worker died? Should its failure terminate this computation? Who must settle the work?** The next chapter turns to Agent and GenServer: standard tools for serialized state ownership and explicit protocols, rather than a collection of independent result tasks.

---

[Previous: 12](12-requests-and-timeouts.md) · [Course](README.md) · [Next: 14](14-agents-and-genservers.md)
