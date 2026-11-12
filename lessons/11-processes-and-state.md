# 11 · Independent processes and owned state

How can independent execution and evolving state coexist with immutable values? In [Functions carry contracts and behavior](04-functions-and-closures.md), invoking a closure was still an ordinary call: the caller ran the body and obtained its return value. In [Laziness, files, and bounded consumption](10-streams-and-files.md), constructing a stream did not start background work. We now introduce something genuinely different: another execution context that can proceed independently and communicate through messages.

A **BEAM process** is an independently scheduled execution managed by the Erlang runtime, with its own mailbox and local state. It is not an operating-system process, and it is not a function's returned answer. A **mailbox** holds messages awaiting selection by that process. We will first separate identity from results, then separate message arrival from message selection, and finally keep state alive across successive requests.

The original specifications are [033: first process](../goals/033-first-process.md), [034: mailboxes](../goals/034-mailboxes.md), and [035: process state](../goals/035-process-state.md). **Every shell command below is invoked from the `elixir-lab` repository root.** Mix enters `lab/` in a subshell and writes build output outside the checkout. These are three successful examples and three focused test runs; there are no intentional crashing commands.

## An ordinary call stays in its caller

A **PID**, or process identifier, is a runtime value identifying a process. `self()` returns the PID of the process executing that expression. [Lesson033](../lab/lib/lesson_033.ex) begins with this ordinary function:

```elixir
  def identity do
    self()
  end
```

Calling `Lesson033.identity()` does not create an execution context. The caller enters the function body, evaluates `self()`, and obtains its own PID. A module is a place to organize functions, not a process in which those functions automatically execute.

`spawn/1` changes the model. It accepts a **zero-arity function**—one taking no arguments—and returns the new child's PID. The syntax `fn -> ... end` is the anonymous-function syntax from Chapter 04 with no parameters before the arrow. The function's eventual return value is discarded; it does not become the result of `spawn`.

The start of `spawn_add/1` is:

```elixir
  def spawn_add(number) when is_integer(number) do
    parent = self()

    spawn(fn ->
```

This is a partial excerpt: its body continues below. The guard admits an integer. Before spawning, the caller evaluates `self()` and captures that PID as `parent`. The closure retains both `parent` and `number`. Inside the spawned body, a new evaluation of `self()` means the **child**, not the captured parent. Writing `self()` inside the child when we intend the reply destination would address the child itself.

Here is the child's receive expression, an exact contiguous excerpt including its comment:

```elixir
      receive do
        {:calculate, ^parent} ->
          # Rebinding the captured integer changes only the child's binding.
          number = number + 3
          send(parent, {:calculated, self(), number})
          :discarded_return
      after
        1000 -> :handshake_expired
      end
```

Before following it, read the communication syntax. `send(destination, message)` sends an ordinary Elixir term, such as a tuple, and returns **that term**. It is not a receipt proving that the destination processed anything. `receive do` begins a selection from the executing process's mailbox. Each `pattern -> body` associates a matching message with behavior. As with `case`, the selected body's final expression is the value of the whole `receive`.

The tuple pattern above requires the literal tag `:calculate` and the previously captured PID. `^parent` pins that value rather than binding a new `parent`. The selected message is removed from the mailbox; messages that match no clause remain there. If no matching message is available, the process waits. `after 1000 -> ...` supplies a finite timeout in milliseconds, and `end` closes the receive expression. The timeout body runs if no match is obtained within that wait; it is not a scheduling-speed guarantee.

The [example](../lab/examples/033-first-process.exs) first obtains `child = Lesson033.spawn_add(number)`, then sends `{:calculate, parent}` to that child. This **handshake**, an agreed exchange releasing the child to calculate, lets the caller have the PID before calculation is allowed. The child adds three, explicitly sends a result, and finally returns `:discarded_return`. No second, automatic result message is generated.

```text
Caller / observer                          Child
parent = self()
child = spawn_add(number)  -- starts -->    waits for {:calculate, parent}
  returns child's PID
send(child, {:calculate, parent}) ------>   number = number + 3
                                           self() is child's PID
caller's mailbox          <-------------   send(parent, {:calculated, self(), number})
receive result                             return :discarded_return
print result
```

The diagram describes expression ownership, not a claim that the child must finish before the caller's next expression. Only the observer prints, so the example does not depend on racing output from two processes.

The caller extracts the explicitly delivered payload with this expression from the example:

```elixir
  result =
    receive do
      {:calculated, ^child, value} -> value
    after
      1000 -> raise "child result did not arrive within the safety deadline"
    end
```

Here the selected body is `value`, so `result` becomes the sum. The pin checks the PID field against this particular `child`; unrelated message shapes stay queued. **A PID field is data, not authenticated sender identity.** Another process could construct the same tuple shape and put that PID in it. These controlled fixtures use PID tags to distinguish their traffic, not to provide security.

Run from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/033-first-process.exs)
```

The stable observations are:

| Observation | Baseline | Changed input |
| --- | --- | --- |
| Captured input in caller | `2` | `10` |
| Explicitly delivered sum | `5` | `13` |
| Caller input after child's rebinding | `2` | `10` |
| Direct call equals caller PID | `true` | Same rule |
| Spawned PID differs from caller | `true` | `true` |

Literal PIDs vary. The child rebinding follows Chapter 04's closure model: it computes and names a new integer locally; it cannot change the caller's binding. Receiving the result proves result delivery, **not child death**. The child's `send` occurs before its final expression, so that lifetime conclusion needs separate evidence.

## Receive chooses messages, not an arrival history to rewrite

[Lesson034](../lab/lib/lesson_034.ex) uses another one-shot handshake. After `{:go, parent}`, its sender executes these consecutive expressions:

```elixir
          send(parent, {self(), {:first, 1}})
          send(parent, {self(), {:second, 2}})
          send(parent, {:sent, self()})
          :finished
```

The outer `{sender_pid, payload}` tuple is an **envelope**: a message structure carrying identifying data around a payload. These examples use ordinary messages; they do not enable OTP 28 priority reception. For this setting, ordinary messages enter the queue in arrival order. Signals from one sender to one recipient preserve their send order. Independent senders, however, have no specified combined interleaving. Do not turn one observed scheduler outcome into a global ordering rule, or extend this ordinary-mailbox explanation to every possible priority-message configuration.

`await_sent(sender)` selectively receives `{:sent, sender}` and returns `:ok`. Why add that third message? It is a **barrier**: evidence that both earlier data sends to this recipient have occurred and their ordinary messages are available. Receiving the barrier skips those data messages rather than consuming them. This removes the alternative explanation “perhaps the first message had not arrived yet.” The barrier does not establish that the sender has terminated.

The selection helper is:

```elixir
  def take(sender, kind) when kind in [:first, :second] do
    receive do
      {^sender, {^kind, value}} -> {kind, value}
    after
      1000 -> raise "selected message did not arrive"
    end
  end
```

The guard's `in` accepts either listed atom. Both pins require existing argument values. With `kind = :second`, the first data message fails the pattern and stays queued. The second matches, is removed, and yields `{:second, 2}`. A subsequent call requesting `:first` can still obtain `{:first, 1}`.

After the barrier, the conceptual mailbox trace for one sender is:

| Action | Relevant data before selection | Returned value | Relevant data left |
| --- | --- | --- | --- |
| Take `:second` | first, second | `{:second, 2}` | first |
| Take `:first` | first | `{:first, 1}` | none |

This is **selective consumption**, not reordered arrival. More precisely, `receive` scans messages from the start, selecting the first message that matches a clause. For each candidate message, clauses are tried in source order. Putting a `:first` clause before a `:second` clause would not promote a later first-shaped message over an earlier second-shaped message that also matches. Message selection comes before any intuition that clause order ranks the whole queue.

`take_either/2` contrasts narrow selection with a pattern accepting either data kind from either supplied sender. Its `pattern = envelope` also binds the whole matched tuple, which its body returns. Passing the same sender twice accepts both of that sender's data messages; the results are first then second. The pattern is broad over those two data shapes, not a catch-all consuming arbitrary traffic.

Run from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/034-mailboxes.exs)
```

The first section prints second then first; the contrast prints first then second. The changed section starts two independent senders and collects exactly four data messages. For **each** sender, filtering that list by its PID must preserve `[{:first, 1}, {:second, 2}]`. Inspection may render that list as the equivalent keyword notation `[first: 1, second: 2]`. The combined four-message order and PIDs are not fixed output.

The example also sends an unrelated message before releasing the senders. Every barrier and data receive must skip it. Finally, a matching receive recovers exactly `"keep exactly this"`. Wrong or unrelated traffic is not discarded merely because a receive ran. That is useful for relevance, but not free storage management: repeated scans past a large unmatched prefix can be expensive, and unconsumed traffic can accumulate. These small, fixed-count examples establish retention and ordering, not an unbounded mailbox design.

## A process can own a sequence of immutable states

A single result does not need a long-lived process. The next fixture asks a different question: what if a counter should remain available across several operations? A **protocol** is the agreed set of request and reply shapes and their meanings. [Lesson035](../lab/lib/lesson_035.ex) starts a counter with:

```elixir
  def start(initial) when is_integer(initial) do
    owner = self()
    spawn(fn -> loop(owner, initial) end)
  end
```

The child calls a private recursive function. The initial integer is its first state argument; `owner` is the captured caller PID. This fixture supports one controlled owner making sequential requests: finish one operation before starting the next.

The public addition helper is:

```elixir
  def add(counter, amount) do
    send(counter, {:add, self(), amount})
    await(counter, :add)
  end
```

This helper itself runs in the caller. It sends a request, then waits for a reply shaped `{counter_pid, operation, result}`. The private `await/2` pins both counter and operation, returning the result or raising after a 1000 ms missing-reply wait. `read/1` follows the same pattern with `{:read, caller_pid}`; `stop/1` uses `{:stop, caller_pid}`.

Inside the counter, the accepted and rejected addition branches are consecutive source:

```elixir
      {:add, ^owner, amount} when is_integer(amount) ->
        next_state = state + amount
        send(owner, {self(), :add, {:ok, next_state}})
        loop(owner, next_state)

      {:add, ^owner, _amount} ->
        send(owner, {self(), :add, {:error, :not_integer}})
        loop(owner, state)
```

The first pattern plus guard admits integer additions, including negative integers. The next clause handles the same request shape with an unsupported amount. It replies with an error value and passes the **unchanged** state forward. This is rejection as data, not an arithmetic crash.

Recall [tail position](05-recursion-and-enum.md): no work remains after a tail call. Each continuing branch finishes by calling `loop/2` with its next state. There is no pending addition or result construction waiting for that recursive call to return. The loop handles one selected request at a time, then the next invocation waits for another. Unlike list traversal, progress here is not toward an empty list; the process intentionally continues until stop or idle expiry.

State changes because the **next invocation has a different argument**, not because an old integer becomes mutable. Reading replies with the current integer and recurses with that same integer. The process owns this evolving sequence; callers interact through the protocol rather than directly rewriting its local binding.

Run from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/035-process-state.exs)
```

[The example](../lab/examples/035-process-state.exs) establishes these transitions through acknowledged operations and reads:

| Operation | First counter | Second counter | Reply from operation |
| --- | --- | --- | --- |
| Start each | `0` | `10` | Each start returns a distinct PID |
| Add `2` to first | `2` | `10` | `{:ok, 2}` |
| Add `3` to first | `5` | `10` | `{:ok, 5}` |
| Add `-1` to second | `5` | `9` | `{:ok, 9}` |
| Add `"2"` to first | `5` | `9` | `{:error, :not_integer}` |

The caller's `original` remains `0`. Independent counters do not accidentally share a variable just because both execute `loop/2` in the same module.

An owner reply means this operation was **handled by that loop**. It does not mean durable storage, a global transaction, or automatic security. The pinned owner field checks message data, not the actual sender's identity. Reply tags likewise do not authenticate replies. Nor do these counter-and-operation tags distinguish overlapping requests of the same kind. Keep this fixture's one-owner, sequential scope; request correlation comes next.

## Lifetime obligations are separate from state arithmetic

The examples deliberately bound their fixtures. The one-shot children stop waiting after 1000 ms if unused. The counter has a 5000 ms idle fallback; each handled request leads to a fresh receive wait. Neither deadline is production reliability, persistence, or rollback. A caller's timeout does not cancel a request or undo work the counter may already have handled.

The counter's stop branch sends `:ok`, then returns without recursion. That acknowledgement proves the stop clause was reached, not that exit has already completed. Monitors, introduced later, address independent lifetime observation.

The counter example and test also use `try do ... after ... end`. Here `after` means **cleanup after ordinary completion or exception**, not a receive timeout. Cleanup executes in the original owner process and sends stop requests only to the two PIDs this fixture created. It does not wait for more replies that could hide the original error. Sending to an already exited local PID is harmless. This narrow best effort plus idle fallback is fixture ownership, not a guarantee that cleanup runs after an untrapped abrupt process termination.

## Check evidence, then choose the simpler tool

Run each focused test from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/033-first-process_test.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/034-mailboxes_test.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/035-process-state_test.exs)
```

Expected summaries are **2**, **3**, and **1 test**, respectively, all with **0 failures**, exit status `0`. Seeds and timings are not evidence for ordering. [The first-process tests](../lab/test/033-first-process_test.exs) assert PID relationships, delivered sums, and unchanged caller values. [The mailbox tests](../lab/test/034-mailboxes_test.exs) establish selective retention, broad same-sender order, and per-sender order across two senders. Their scoped `after 0` checks ask whether known completed fixture traffic remains now; they are not sleeps or predictions about future messages. [The counter test](../lab/test/035-process-state_test.exs) checks both independent states, rejection, and stop acknowledgements without inspecting private state memory.

The versioned contracts for [self](https://hexdocs.pm/elixir/1.19.5/Kernel.html#self/0), [spawn](https://hexdocs.pm/elixir/1.19.5/Kernel.html#spawn/1), [send](https://hexdocs.pm/elixir/1.19.5/Kernel.html#send/2), [receive](https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#receive/1), and [OTP 28 processes and signal ordering](https://www.erlang.org/docs/28/system/ref_man_processes.html) support the model behind these observations.

For plain arithmetic, keep an ordinary pure function: a process is unnecessary just to add numbers. Use a process when state needs an independent lifetime or an explicit coordination boundary. Raw primitives make ownership visible, but also expose protocol, waiting, and cleanup obligations. Standard tools such as Task, Agent, and GenServer build on processes and will later handle common mechanics; this tiny loop is not a replacement framework.

Carry forward three distinctions: **PID versus returned calculation; arrival order versus receive selection; immutable value versus evolving owned state**. The next chapter asks how to distinguish requests and how to interpret a missing reply. A timeout alone cannot tell us whether an operation happened.

---

[Previous: 10](10-streams-and-files.md) · [Course](README.md) · [Next: 12](12-requests-and-timeouts.md)
