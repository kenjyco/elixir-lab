# 12 · Replies, identity, and timeout ambiguity

Which operation does a reply describe, and what can a timed-out caller know? These are two parts of one problem: a caller submits work, another process may perform it, and the caller must interpret messages as evidence about that work. Submission, effect, reply delivery, and observation are different events. Neither sending a request nor failing to observe its reply collapses them into one event.

In [Independent processes and owned state](11-processes-and-state.md), a selective receive skipped messages without discarding them. The counter then used a PID and an operation tag to select replies, within a deliberately sequential protocol. If two operations have the same tag, those fields no longer tell us which individual request a reply describes. We will add a request identity, then keep that identity while deliberately separating a state change from its reply.

**Run each command from the `elixir-lab` repository root.** The commands enter `lab/` in a subshell and keep Mix build output outside the checkout.

## Give each request an identity worth retaining

**Correlation** means associating a response with the particular request it describes. It is more precise than recognizing that a message looks like an echo reply from a particular server.

The [echo server](../lab/lib/lesson_036.ex) serves one caller and includes the request reference in each reply. Like the previous chapter's counter, `ElixirLab.CorrelatedEcho.start()` captures the caller's PID before spawning a closure. Its private tail-recursive loop receives requests from that owner and sends explicit replies. It does not need changing application state to echo a payload.

The request helper uses `make_ref()` to create a fresh reference and `send(pid, message)` to send a tuple. The tuple's last field is itself a tuple, tagged with the atom `:echo`. The helper returns its last expression, `ref`, rather than the value of `send`.

> See official docs on: [Creating a fresh reference with `make_ref/0`](https://hexdocs.pm/elixir/1.19.5/Kernel.html#make_ref/0).

The public request helper is:

```elixir
  def request(server, payload) do
    ref = make_ref()
    send(server, {self(), ref, {:echo, payload}})
    ref
  end
```

`make_ref()` gives this request a fresh **reference**. It is opaque. The caller keeps the value and matches it against the reference in a reply, without interpreting its printed representation. Separate calls give these requests practically unique identities. That practical guarantee does not extend to mathematical uniqueness for all time.

Read the request tuple from outside inward:

- The outer tuple has three fields: caller PID, reference, and request.
- `self()` is evaluated in the process calling `request(server, payload)`, so it supplies that caller's PID.
- `ref` is the token to return with this response.
- `{:echo, payload}` identifies the operation and contains any Elixir payload term.

The `send` call returns the envelope as soon as it sends it. The server may still have to handle it. The helper deliberately ends with `ref`, so its returned value is the token, **without waiting for the echo**. Retaining this token lets the caller decide later which outstanding response to select.

The server accepts an owner-tagged echo whose token passes `is_reference(ref)`, a guard type check. It replies with `{server_pid, ref, {:echo, payload}}`, preserving the reference and payload, then recurses. In the caller's `receive`, `^` pins an already-bound value instead of binding a new one, `->` introduces a clause body, and `after` gives the wait a time limit in milliseconds.

> See official docs on: [Selective receive and its `after` clause](https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#receive/1).

The caller's selection helper is:

```elixir
  def await(server, ref) do
    receive do
      {^server, ^ref, {:echo, payload}} -> payload
    after
      1000 -> raise "echo reply did not arrive"
    end
  end
```

Both arguments are already bound. `^server` requires the exact expected PID value in the first field; `^ref` requires the exact request token in the second. The nested tuple must have the literal tag `:echo`; only `payload` is newly bound. The selected body's result is that payload. There is no catch-all clause, so a wrong reference, wrong PID field, or unrelated shape stays in the mailbox. The finite receive timeout here raises as a fixture failure guard; it is not a recovery policy.

A reference is not a secret credential. Anyone who knows the tuple fields could construct the same term, and a PID field is data rather than authenticated sender identity. Correlation is neither authorization nor cancellation. It also does not record that an operation has already run. Those distinctions matter even when accidental token collisions are practically avoided.

## Select the second reply without losing the first

The [echo example](../lab/examples/036-request-reply.exs) begins with this exact sequence. `!=` tests inequality; `true = ...` requires the test to succeed or raises a match error:

```elixir
  first_ref = ElixirLab.CorrelatedEcho.request(server, {:first, "original payload"})
  second_ref = ElixirLab.CorrelatedEcho.request(server, {:second, 42})
  true = first_ref != second_ref
```

Both requests are submitted before either `await`. The same caller sends to one server, which handles the echoes in order and sends their replies back in order. In the changed run, the caller first queues an echo-shaped tuple in its own mailbox, with the expected server PID field but a different reference from the real request.

**Think it through.** If the caller awaits `second_ref` first, which payload does it get, and what can a later await of `first_ref` still select? In the changed run, is the echo-shaped tuple ignored, consumed, or left available for a later receive?

Run from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/036-request-reply.exs)
```

**Answer.** The references differ, so awaiting `second_ref` skips the first reply and returns `{:second, 42}`. Awaiting `first_ref` afterward still returns `{:first, "original payload"}`. Arrival order does not force consumption order. In the changed run, the wrong-reference tuple is already queued when the real reply arrives. The caller skips it to select `{:real, "changed payload"}`; a later receive pins the whole constructed tuple and recovers it unchanged, including `{:unrelated, "keep me"}`. No literal PID or printed reference is needed to check these results.

## Follow the effect before discussing the timeout machinery

Now keep the reference but separate the operation from its reply. [The counter with delayed replies](../lab/lib/lesson_037.ex) owns an integer state and can hold back one addition reply. The [timeout example](../lab/examples/037-timeouts.exs) starts at `0` and saves the reference returned by `add`:

```elixir
  ref = ElixirLab.DelayedReplyCounter.add(server, 5)
```

Unlike the echo request helper, `add` waits for an acknowledgement that the addition was applied before returning the reference. Here “applied” means updating this process's in-memory state, not making a durable commit. The result reply stays held until release. One caller acts as both coordinator (it checks application and controls release) and client (it waits for the result), but those are separate roles and messages.

## What `after` bounds—and what it does not

The bounded helper uses the same pinned `receive` as the echo, but its `after` duration comes from an argument. A `when` guard restricts which arguments the clause accepts; here `and` requires all three checks to hold, and underscores just group digits in the integer literal.

> See official docs on: [Receive timeouts and nonmatching messages](https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#receive/1).

Here is the exact bounded result-selection helper:

```elixir
  def await(server, ref, milliseconds)
      when is_integer(milliseconds) and milliseconds >= 0 and milliseconds <= 4_294_967_295 do
    receive do
      {^server, ^ref, {:reply, state}} -> {:ok, state}
    after
      milliseconds -> :timeout
    end
  end
```

The guard admits a finite nonnegative integer duration in milliseconds, up to `4_294_967_295`, the largest finite receive timeout. The receive body selects only this server/reference pair and the `:reply` shape. On a match it wraps the state as `{:ok, state}`. If no matching reply is selected within the receive wait, the `after` body returns the ordinary atom `:timeout`.

That atom is a choice made by **this helper**, not a universal result returned by every timed API. Chapter 08 distinguished returned failures from interrupted evaluation. Later OTP calls can instead time out by exiting the caller; do not carry this helper's returned-tag contract into every API.

The timeout bounds waiting for a matching reply, not server execution duration. It does not send cancellation, remove the request, undo the addition, or invalidate the reference. Scheduler delays also mean “10 milliseconds” is not a promise that the caller's next expression runs at an exact wall-clock deadline. Unrelated traffic is retained; its presence is not success for this receive.

A timeout alone cannot distinguish a request still waiting to be handled from one whose effect happened but whose reply has not been selected. This local exchange gives no delivery or recovery guarantee across a network. A reply for one request cannot satisfy a later receive pinned to a different reference. But forgetting the old reference does not remove the old reply; selective receive is not automatic mailbox management.

## How the small barriers establish the trace

`ElixirLab.DelayedReplyCounter.start(0)` spawns a state owner whose recursive arguments are `owner`, `state`, and `pending`. As in Chapter 11, changing state means passing a new immutable integer to the next invocation. `pending` is either `nil` or one `{ref, result}` pair: **one held reply slot**, not an arbitrary queue of jobs.

`ElixirLab.DelayedReplyCounter.add(server, 5)` creates a reference, sends the addition, and waits for `:applied` evidence before returning the reference. The echo request in ElixirLab.CorrelatedEcho returned its reference immediately after sending. The state owner's addition branch is:

```elixir
      {^owner, ref, {:add, amount}} when pending == nil and is_integer(amount) ->
        next = state + amount
        send(owner, {self(), ref, {:applied, next}})
        loop(owner, next, {ref, next})
```

The arithmetic precedes the application acknowledgement. The next loop invocation owns both updated state and the held response. A read branch can still respond while `pending` is occupied: the server does not block inside a second receive that accepts only release messages. `ElixirLab.DelayedReplyCounter.read(server)` uses a separate reference and a `:state` response, so reading does not consume the addition reply.

`ElixirLab.DelayedReplyCounter.release(server, ref)` takes the reference of the one reply the server currently holds. It sends that reference in a release request and waits for `:queued` evidence. The server checks that reference against its pending pair, then performs these consecutive expressions:

```elixir
        send(owner, {self(), ref, {:reply, result}})
        send(owner, {self(), ref, {:queued, :ok}})
        loop(owner, state, nil)
```

Both messages go from the same server to the same owner. Ordinary per-sender ordering means selecting the later `:queued` acknowledgement establishes that the earlier reply is already in the mailbox. Selection skips that reply rather than consuming it. This is the **queued-success barrier**, distinct from the earlier **applied-effect acknowledgement**. Neither is a claim about general production behavior: they are explicit messages implemented by this fixture.

In the baseline, the caller reads the state, waits up to 10 ms while the reply is held, and reads again before releasing it. It then awaits using the saved reference and repeats `+5` under a fresh reference. On a fresh server starting at `0`, the caller instead releases the reply **before** the 10 ms wait. The separate 1000 ms acknowledgement waits guard against missing messages, and the 5000 ms idle fallback bounds the server’s idle lifetime. No sleep or relative-speed guess establishes the ordering.

**Think it through.** Starting from `0`, what will the baseline wait and the following state read report? Which reference can select the reply after release, what happens to the state if the caller submits `+5` again, and why can the same 10 ms wait give a different result on the fresh server?

Run from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/037-timeouts.exs)
```

**Answer.** The two acknowledgements establish different facts: `:applied` makes the effect knowable before the wait, and `:queued` establishes that the reply is already available. Follow those facts through the run:

| Action / changed ordering | Owned state afterward | Result-reply status | Caller observation |
| --- | --- | --- | --- |
| Start baseline server | `0` | None held | Server PID |
| Apply `+5`, acknowledge application | `5` | Held under original ref | `ElixirLab.DelayedReplyCounter.add(server, 5)` returns the ref and the read returns `5` |
| Await while reply remains held | `5` | Still held | `:timeout` |
| Query after timeout | `5` | Still held | `5`, not rollback |
| Release original reply, await original ref | `5` | Queued, then selected | `{:ok, 5}` |
| Retry logical `+5` with new ref | `10` | New reply held | Read returns `10` |
| Release and await retry | `10` | Queued, then selected | `{:ok, 10}` |
| Fresh server: apply `+5`, release **before** await | `5` | Already queued before wait | `{:ok, 5}` |

The retry is one explicit demonstration, not an implemented retry mechanism. A fresh **request** reference does not make the **business operation** idempotent. Idempotent means that repetition has the same effect as one application; adding five twice does not. Safe retries need a separate operation policy, potentially including recognition of repeated logical operations. This lesson implements no deduplication and promises no exactly-once execution.

## Own cleanup as carefully as selection

The examples use `try do ... after ... end`. Unlike receive's timeout `after`, this `after` performs cleanup after ordinary completion or exception. It is not a promise that cleanup runs after forced process death.

ElixirLab.CorrelatedEcho's failure cleanup makes a nonblocking stop send to its own server PID with a fresh token. On the normal path, `ElixirLab.CorrelatedEcho.stop(server)` separately awaits a correlated acknowledgement. The tests verify that cleanup still requests stop when the body raises. A stop acknowledgement says the server reached its stop clause, **not that the caller has observed process death**.

`ElixirLab.DelayedReplyCounter.stop(server)` also accounts for held or already-queued replies. The server releases any pending reply, then sends a stop marker. The caller’s private `finish(server, stop_ref)` pins the server field so other servers’ traffic stays queued. It stops at the matching marker. Until then, the guard admits the four tags this server can leave in the mailbox: `:applied`, `:reply`, `:queued`, and `:state`. Replies from different requests can carry different references and values, so the drain leaves those fields open. This bounded ownership discipline handles a body failing before a held reply is released, or after release but before the queued reply is consumed. Cleanup itself has a finite failure guard and can fail; it is not an infallible shutdown system.

The [focused echo tests](../lab/test/036-request-reply_test.exs) queue a wrong-reference tuple, then queue another tuple before sending the real request envelope. The second tuple uses `self()` (the caller PID) in the server field but shares `real_ref` with the real request:

```elixir
      wrong_server = {self(), real_ref, {:echo, :wrong_server}}
      send(self(), wrong_server)
      send(server, {self(), real_ref, {:echo, {:real, 17}}})
```

**Think it through.** If `await` checked only the reference and `:echo` tag, what would it select here? What would checking only the server field and tag select instead?

The [timeout tests](../lab/test/037-timeouts_test.exs) use `assert_raise` to check a deliberate exception and continue the test afterward. In one cleanup case, these lines run inside a `try` whose `after` calls `stop`:

```elixir
        ref = ElixirLab.DelayedReplyCounter.add(server, 2)
        :ok = ElixirLab.DelayedReplyCounter.release(server, ref)
        raise "body failed"
```

**Think it through.** When this body raises, is its result reply still held by the server or already in the caller's mailbox? If cleanup selected only the stop marker, what would it leave behind?

Run the focused tests from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/036-request-reply_test.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/037-timeouts_test.exs)
```

**Answer.** Reference-and-tag matching alone would take `:wrong_server`; server-and-tag matching alone would take the earlier wrong-reference message. The tests check that the full pattern instead selects `{:real, 17}` and that both misleading tuples can still be recovered unchanged. The echo suite reports **3 tests, 0 failures**.

**Answer.** The release acknowledgement means the result reply is already queued when the body raises. A receive that selected only the stop marker would skip that reply and leave it behind; the actual cleanup consumes it before selecting the marker. The timeout tests also check cleanup with a still-held reply, recovery of unrelated traffic before checking for leftovers, and the applied-before-timeout, original late reply, and duplicate-effect cases. Their separate success case uses initial `20` plus `3`, yielding `{:ok, 23}`. The suite reports **4 tests, 0 failures**: the intentional failures are checked inside passing tests. The empty mailbox snapshots describe these completed fixtures, not permission for general mailbox flushing. Seeds and timings are incidental.

## Carry two independent questions forward

Pinning the server and reference lets the caller select one reply and leave other messages queued. The timeout limits how long that caller waits. Task and GenServer handle much of this request bookkeeping. With either one, the caller still has to decide what a timeout means for its operation. If a first addition took effect, sending it again can change the state twice.

Keep the two questions independent: **Which request does this reply describe? What does the available evidence establish about its effect?** A reference answers the first within the protocol. A timeout alone does not answer the second. In the controlled trace, acknowledgements and reads add the missing evidence, without making timeout into cancellation or correlation into deduplication.

The next chapter separates process death notification from application results and studies linked lifetimes. Even a correctly correlated result or stop acknowledgement is not yet an independent observation that a process has terminated.

---

[Previous: 11](11-processes-and-state.md) · [Course](README.md) · [Next: 13](13-lifetime-and-tasks.md)
