# 11 · Independent processes and owned state

How can independent execution and evolving state coexist with immutable values? In [Functions carry contracts and behavior](04-functions-and-closures.md), invoking a closure was still an ordinary call: the caller ran the body and obtained its return value. In [Laziness, files, and bounded consumption](10-streams-and-files.md), constructing a stream did not start background work. We now introduce something genuinely different: another execution context that can proceed independently and communicate through messages.

A **BEAM process** is an independently scheduled execution managed by the Erlang runtime, with its own mailbox and local state. It is not an operating-system process, and it is not a function's returned answer. A **mailbox** holds messages awaiting selection by that process. We will first separate identity from results, then separate message arrival from message selection, and finally keep state alive across successive requests.

**Run the commands below from the `elixir-lab` repository root.** Each command uses `lab/` as its working directory and writes build output outside the checkout.

## An ordinary call stays in its caller

A **PID**, or process identifier, is a runtime value identifying a process. `self()` returns the PID of the process executing that expression. [ElixirLab.OneShotCalculation](../lab/lib/lesson_033.ex) begins with this ordinary function:

```elixir
  def identity do
    self()
  end
```

Calling `ElixirLab.OneShotCalculation.identity()` does not create an execution context. The caller enters the function body, evaluates `self()`, and obtains its own PID. A module is a place to organize functions, not a process in which those functions automatically execute.

In the next example, `spawn` takes a function that needs no arguments and returns the new child’s PID. You can see that the function takes no arguments because nothing appears between `fn` and `->`. The child runs that function. Its eventual return value is discarded.

> See official docs on: [Current process PID (`self/0`)](https://hexdocs.pm/elixir/1.19.5/Kernel.html#self/0), [Starting a process (`spawn/1`)](https://hexdocs.pm/elixir/1.19.5/Kernel.html#spawn/1).

The `when is_integer(number)` guard admits only integer inputs. Here is the start of `spawn_add(number)`:

```elixir
  def spawn_add(number) when is_integer(number) do
    parent = self()

    spawn(fn ->
```

This is a partial excerpt: its body continues below. Before spawning, the caller evaluates `self()` and captures that PID as `parent`. The closure retains both `parent` and `number`. Inside the spawned body, a new evaluation of `self()` means the **child**, not the captured parent. Writing `self()` inside the child when we intend the reply destination would address the child itself.

`send(destination, message)` sends an ordinary Elixir term, such as a tuple, and returns **that term**. It is not a receipt proving that the destination processed anything. `receive do` begins a selection from the executing process's mailbox. Each `pattern -> body` associates a matching message with behavior. As with `case`, the selected body's final expression is the value of the whole `receive`.

In the child's pattern below, `:calculate` is a literal tag and `^parent` pins the previously captured PID rather than binding a new `parent`. The selected message is removed; messages that match no clause remain queued. If no matching message is available, the process waits. `after 1000 -> ...` supplies a finite timeout in milliseconds, and `end` closes the receive expression. The timeout body runs if no match is obtained within that wait; it is not a scheduling-speed guarantee.

> See official docs on: [Sending a message (`send/2`)](https://hexdocs.pm/elixir/1.19.5/Kernel.html#send/2), [Receiving a matching message (`receive/1`)](https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#receive/1).

Here is the child's receive expression:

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

The [example](../lab/examples/033-first-process.exs) first obtains `child = ElixirLab.OneShotCalculation.spawn_add(number)`, then sends `{:calculate, parent}` to that child. This **handshake**, an agreed exchange releasing the child to calculate, gives the caller the PID before the child is allowed to calculate.

The caller extracts the explicitly delivered payload with this expression from the example:

```elixir
  result =
    receive do
      {:calculated, ^child, value} -> value
    after
      1000 -> raise "child result did not arrive within the safety deadline"
    end
```

The pin checks the PID field against this particular `child`; unrelated message shapes stay queued. **A PID field is data, not authenticated sender identity.** Another process could construct the same tuple shape and put that PID in it. These examples use PID tags to distinguish their traffic, not to provide security.

**Think it through.** Trace inputs `2` and `10`. Which PID does the direct call return, which does `spawn_add` return, and what values will the caller print for `result` and `number`? If the child merely returned `{:calculated, self(), number}` instead of sending it, what would the caller's `receive` do?

Run from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/033-first-process.exs)
```

**Answer.** The child adds three and explicitly sends a tuple; the caller's matching clause makes its `value` field the result. The child then returns `:discarded_return`, which generates no automatic message. If it merely returned the tuple instead of sending it, the caller would find no matching reply in this example and raise at the receive deadline.

The stable observations are:

| Observation | Baseline | Changed input |
| --- | --- | --- |
| Captured input in caller | `2` | `10` |
| Explicitly delivered sum | `5` | `13` |
| Caller input after child's rebinding | `2` | `10` |
| Direct call equals caller PID | `true` | Same rule |
| Spawned PID differs from caller | `true` | `true` |

Literal PIDs vary. The child rebinding follows Chapter 04's closure model: it computes and names a new integer locally; it cannot change the caller's binding. Receiving the result proves result delivery, **not child death**. The child's `send` occurs before its final expression, so that lifetime conclusion needs separate evidence.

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

This conceptual trace shows who runs each expression, not a claim that the child must finish before the caller's next expression. Only the observer prints, so the example does not depend on racing output from two processes.

## Receive chooses messages, not an arrival history to rewrite

[ElixirLab.MailboxExperiment](../lab/lib/lesson_034.ex) uses another one-shot handshake. After `{:go, parent}`, its sender executes these consecutive expressions:

```elixir
          send(parent, {self(), {:first, 1}})
          send(parent, {self(), {:second, 2}})
          send(parent, {:sent, self()})
          :finished
```

The outer `{sender_pid, payload}` tuple is an **envelope**: a message structure carrying identifying data around a payload. These examples use ordinary messages; they do not enable OTP 28 priority reception. For this setting, ordinary messages enter the queue in arrival order. Signals from one sender to one recipient preserve their send order. Independent senders, however, have no specified combined interleaving. Do not turn one observed scheduler outcome into a global ordering rule, or extend this ordinary-mailbox explanation to every possible priority-message configuration.

> See official docs on: [OTP 28 process signals and message ordering](https://www.erlang.org/docs/28/system/ref_man_processes.html), [Selective receive (`receive/1`)](https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#receive/1).

`await_sent(sender)` selectively receives `{:sent, sender}` and returns `:ok`. Why add that third message? It is a **barrier**: evidence that both earlier data sends to this recipient have occurred and their ordinary messages are available. Receiving the barrier skips those data messages rather than consuming them. This removes the alternative explanation “perhaps the first message had not arrived yet.” The barrier does not establish that the sender has terminated.

In the selection helper, the guard's `in` accepts either listed atom. Both pins require the existing argument values:

```elixir
  def take(sender, kind) when kind in [:first, :second] do
    receive do
      {^sender, {^kind, value}} -> {kind, value}
    after
      1000 -> raise "selected message did not arrive"
    end
  end
```

After the barrier, the [mailbox example](../lab/examples/034-mailboxes.exs) makes these two calls:

```elixir
IO.inspect(ElixirLab.MailboxExperiment.take(sender, :second), label: "selected later shape")
IO.inspect(ElixirLab.MailboxExperiment.take(sender, :first), label: "retained earlier shape")
```

For contrast, `take_either(left, right)` uses a pattern accepting either data kind from either supplied sender. Its `pattern = envelope` also binds the whole matched tuple, which its body returns. Passing the same sender twice accepts both of that sender's data messages. The pattern is broad over those two data shapes, not a catch-all consuming arbitrary traffic.

**Think it through.** What do the two calls select, and what remains after the first call? What changes if both calls instead use `take_either(sender, sender)`? Suppose a second-shaped message is already ahead of a first-shaped one and both match: would listing a `:first` clause before a `:second` clause make the later message win?

Run from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/034-mailboxes.exs)
```

**Answer.** With `kind = :second`, the first data message fails the pattern and stays queued. The second matches, is removed, and yields `{:second, 2}`. The next call can therefore obtain `{:first, 1}`. When both shapes match, the same sender's messages are selected first then second.

After the barrier, the conceptual mailbox trace for the narrow selections is:

| Action | Relevant data before selection | Returned value | Relevant data left |
| --- | --- | --- | --- |
| Take `:second` | first, second | `{:second, 2}` | first |
| Take `:first` | first | `{:first, 1}` | none |

This is **selective consumption**, not reordered arrival. `receive` scans messages from the start, selecting the first message that matches a clause. For each candidate message, clauses are tried in source order. Putting a `:first` clause before a `:second` clause would not promote a later first-shaped message over an earlier second-shaped message that also matches.

The changed section starts two independent senders and collects exactly four data messages. For **each** sender, filtering that list by its PID must preserve `[{:first, 1}, {:second, 2}]`. Inspection may render that list as the equivalent keyword notation `[first: 1, second: 2]`. The combined four-message order and PIDs are not fixed output.

The example also sends an unrelated message before releasing the senders. Every barrier and data receive must skip it. Finally, a matching receive recovers exactly `"keep exactly this"`. Wrong or unrelated traffic is not discarded merely because a receive ran. That is useful for relevance, but not free storage management: repeated scans past a large unmatched prefix can be expensive, and unconsumed traffic can accumulate. These small, fixed-count examples establish retention and ordering, not an unbounded mailbox design.

## A process can own a sequence of immutable states

A single result does not need a long-lived process. The next fixture asks a different question: what if a counter should remain available across several operations? A **protocol** is the agreed set of request and reply shapes and their meanings. [ElixirLab.SequentialCounter](../lab/lib/lesson_035.ex) starts a counter with:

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

This helper runs in the caller. After sending the addition, `await(counter, :add)` waits for `{counter_pid, operation, result}` with both the counter and operation pinned. It returns the result or raises if the reply is missing after 1000 ms. The read and stop helpers follow the same pattern with `{:read, caller_pid}` and `{:stop, caller_pid}`.

> See official docs on: [Sending the request or reply (`send/2`)](https://hexdocs.pm/elixir/1.19.5/Kernel.html#send/2), [Waiting for a matching reply (`receive/1`)](https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#receive/1).

Inside the counter, both branches match an addition request with the pinned `owner` field. The first also tests `is_integer(amount)`; the fallback's `_amount` accepts the field without using it:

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

Recall [tail position](05-recursion-and-enum.md): no work remains after a tail call. Each continuing branch finishes by calling `loop` with the owner and its next state. There is no pending addition or result construction waiting for that recursive call to return. The loop handles one selected request at a time, then the next invocation waits for another. Unlike list traversal, progress here is not toward an empty list; the process intentionally continues until stop or idle expiry.

State changes because the **next invocation has a different argument**, not because an old integer becomes mutable. Reading replies with the current integer and recurses with that same integer. The process owns this evolving sequence; callers interact through the protocol rather than directly rewriting its local binding.

[The example](../lab/examples/035-process-state.exs) starts two loops:

```elixir
original = 0
first = ElixirLab.SequentialCounter.start(original)
second = ElixirLab.SequentialCounter.start(10)
```

**Think it through.** Trace the example's requests in order: add `2` and then `3` to `first`, add `-1` to `second`, then try adding the string `"2"` to `first`. For each request, predict the reply and the next state of the addressed loop. What would reads of both counters show at the end? If the caller used only `send` for the first addition, would its return value show that the loop had handled it?

Run from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/035-process-state.exs)
```

**Answer.** Each acknowledged addition supplies the next argument to just one loop; the rejected request passes the old argument forward. The example checks these transitions through replies and reads:

| Operation | First counter | Second counter | Reply from operation |
| --- | --- | --- | --- |
| Start each | `0` | `10` | Each start returns a distinct PID |
| Add `2` to first | `2` | `10` | `{:ok, 2}` |
| Add `3` to first | `5` | `10` | `{:ok, 5}` |
| Add `-1` to second | `5` | `9` | `{:ok, 9}` |
| Add `"2"` to first | `5` | `9` | `{:error, :not_integer}` |

In the runner, `{:ok, 2} = result = ElixirLab.SequentialCounter.add(first, 2)` uses two matches. Read from the call outward. Its reply binds `result`, then the outer pattern requires that same reply to be `{:ok, 2}`. A different reply raises `MatchError`. The surrounding `try ... after` still sends the cleanup messages if that match raises.

After rejection the runner reads `first` again and observes `5`. The earlier read of `second` gave `9`. The same caller owns both counters. It sent the invalid addition only to the first counter PID. Each counter keeps its own loop state, so the second still holds `9`. The [counter test](../lab/test/035-process-state_test.exs) reads both counters after rejection and checks that pair directly.

The caller's `original` remains `0`. Independent counters do not accidentally share a variable just because both run the same loop.

A bare `send` returns the request term, not evidence that it was handled. In this example, the counter's matching reply tells the owner the operation was **handled by that loop**. It does not mean durable storage, a global transaction, or automatic security. The pinned owner field checks message data, not the actual sender's identity. Reply tags likewise do not authenticate replies. Nor do these counter-and-operation tags distinguish overlapping requests of the same kind. Keep this fixture's one-owner, sequential scope; request correlation comes next.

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

For plain arithmetic, keep an ordinary pure function: a process is unnecessary just to add numbers. Use a process when state needs an independent lifetime or an explicit coordination boundary. Raw primitives make ownership visible, but also expose protocol, waiting, and cleanup obligations. Standard tools such as Task, Agent, and GenServer build on processes and will later handle common mechanics; this tiny loop is not a replacement framework.

Carry forward three distinctions: **PID versus returned calculation; arrival order versus receive selection; immutable value versus evolving owned state**. The next chapter asks how to distinguish requests and how to interpret a missing reply. A timeout alone cannot tell us whether an operation happened.

---

[Previous: 10](10-streams-and-files.md) · [Course](README.md) · [Next: 12](12-requests-and-timeouts.md)
