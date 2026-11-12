# 12 · Replies, identity, and timeout ambiguity

Which operation does a reply describe, and what can a timed-out caller know? These are two parts of one problem: a caller submits work, another process may perform it, and the caller must interpret messages as evidence about that work. Submission, effect, reply delivery, and observation are different events. Neither sending a request nor failing to observe its reply collapses them into one event.

In [Independent processes and owned state](11-processes-and-state.md), a selective receive skipped messages without discarding them. The counter then used a PID and an operation tag to select replies, within a deliberately sequential protocol. If two operations have the same tag, those fields no longer tell us which individual request a reply describes. We will add a request identity, then keep that identity while deliberately separating a state change from its reply.

The original specifications are [036: request/reply](../goals/036-request-reply.md) and [037: timeouts](../goals/037-timeouts.md). **Every shell command below is invoked from the `elixir-lab` repository root.** Mix enters `lab/` in a subshell and writes build output outside the checkout. We use two existing examples and two focused test files; all four commands should exit successfully.

## Give each request an identity worth retaining

**Correlation** means associating a response with the particular request it describes. It is more precise than recognizing that a message looks like an echo reply from a particular server.

[Lesson036](../lab/lib/lesson_036.ex) is a tiny echo server owned by one controlled caller, not a generic remote procedure call system. Like the previous chapter's counter, `start/0` captures the caller's PID before spawning a closure. Its private tail-recursive loop receives requests from that owner and sends explicit replies. It does not need changing application state to echo a payload.

The public request helper is:

```elixir
  def request(server, payload) do
    ref = make_ref()
    send(server, {self(), ref, {:echo, payload}})
    ref
  end
```

`make_ref/0` takes no arguments and returns a **reference**, an opaque runtime value. Opaque means we retain, compare, and match the value rather than parse its printed representation or do arithmetic on it. Each call supplies a fresh, practically unique token. The installed contract calls references “almost unique”; they are not an unlimited mathematical guarantee of uniqueness forever. For these experiments, separate calls distinguish separate requests.

Read the request tuple from outside inward:

- The outer tuple has three fields: caller PID, reference, and request.
- `self()` is evaluated in the process calling `request/2`, so it supplies that caller's PID.
- `ref` is the token to return with this response.
- `{:echo, payload}` identifies the operation and contains any Elixir payload term.

`send/2` returns the message it sends, not proof of handling. The helper deliberately ends with `ref`, so its returned value is the token, **without waiting for the echo**. Retaining this token lets the caller decide later which outstanding response to select.

The server accepts an owner-tagged echo whose token passes `is_reference/1`, a guard type check. It replies with `{server_pid, ref, {:echo, payload}}`, preserving the reference and payload, then recurses. The caller's selection helper is:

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

The [echo example](../lab/examples/036-request-reply.exs) begins with this exact sequence:

```elixir
  first_ref = Lesson036.request(server, {:first, "original payload"})
  second_ref = Lesson036.request(server, {:second, 42})
  true = first_ref != second_ref
```

Both requests are submitted before either `await`. In this controlled ordinary-message protocol, the same caller sends to one server, which handles the echoes in order and sends their replies back in order. But arrival order does not force consumption order. Awaiting `second_ref` skips the first reply, selects `{:second, 42}`, and leaves the first reply available. Awaiting `first_ref` afterward returns `{:first, "original payload"}`. This is Chapter 11's selective receive, now selecting by individual operation identity rather than just message kind.

Run from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/036-request-reply.exs)
```

The stable observations are `references differ: true`, second payload `{:second, 42}`, and first payload `{:first, "original payload"}`. No literal PID or printed reference is part of the expected output.

The changed section first sends a constructed echo-shaped message to the caller's own mailbox. It uses the real server PID field but an unrelated reference, with payload `{:unrelated, "keep me"}`. Only afterward does it request `{:real, "changed payload"}`. The wrong-reference message is therefore already queued before the real reply can arrive. `await/2` must skip it and return the real payload; a later receive pins the entire constructed tuple and recovers it unchanged. Narrow selection preserves traffic rather than quietly cleaning it up.

The [focused echo tests](../lab/test/036-request-reply_test.exs) also queue a message with the **correct reference but wrong PID field**, before sending the real request envelope. Both misleading tuples remain recoverable after the real reply is selected. This catches two plausible incomplete implementations: matching only server/tag would take the wrong-reference message; matching only reference/tag would take the wrong-server message. Neither field alone expresses this protocol's full selection rule.

## Follow the effect before discussing the timeout machinery

Now keep the reference but separate the operation from its reply. [Lesson037](../lab/lib/lesson_037.ex) owns an integer state and can hold back one addition reply. First follow the causal trace of the [timeout example](../lab/examples/037-timeouts.exs), starting from `0`:

1. The caller submits `+5` under a fresh reference.
2. The state-owning server computes `5`. A coordinator receives an **application acknowledgement** before the client begins waiting for the result. The result reply is still held.
3. A state query returns `5`.
4. A bounded client wait returns `:timeout`; another state query still returns `5`.
5. Only then does the coordinator release the held reply. The client selects it with the **original reference** and receives `{:ok, 5}`.
6. Repeating the logical `+5` under a new request reference applies another addition. State becomes `10`.

Here “application” means applying the addition to this process's in-memory state. It is not a durable storage commit. The coordinator has evidence that the effect occurred before the wait began; the client has not yet observed its result reply. In this fixture one caller performs both roles, but their responsibilities and messages remain distinct.

The important state transitions are:

| Action / changed ordering | Owned state afterward | Result-reply status | Caller observation |
| --- | --- | --- | --- |
| Start baseline server | `0` | None held | Server PID |
| Apply `+5`, acknowledge application | `5` | Held under original ref | `add/2` returns ref; read returns `5` |
| Await while reply remains held | `5` | Still held | `:timeout` |
| Query after timeout | `5` | Still held | `5`, not rollback |
| Release original reply, await original ref | `5` | Queued, then selected | `{:ok, 5}` |
| Retry logical `+5` with new ref | `10` | New reply held | Read returns `10` |
| Release and await retry | `10` | Queued, then selected | `{:ok, 10}` |
| Fresh server: apply `+5`, release **before** await | `5` | Already queued before wait | `{:ok, 5}` |

Nothing here needs a sleep or a guess about which process is faster. Changing the release ordering, not hoping for a favorable scheduler interleaving, produces the contrast.

## What `after` bounds—and what it does not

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

The guard admits a finite nonnegative integer duration in milliseconds. Underscores group digits without changing the integer value; `4_294_967_295` is the largest finite receive timeout. The receive body selects only this server/reference pair and the `:reply` shape. On a match it wraps the state as `{:ok, state}`. If no matching reply is selected within the receive wait, the `after` body returns the ordinary atom `:timeout`.

That atom is a choice made by **this helper**, not a universal result returned by every timed API. Chapter 08 distinguished returned failures from interrupted evaluation. Later OTP calls can instead time out by exiting the caller; do not carry this helper's returned-tag contract into every API.

The timeout bounds waiting for a matching reply, not server execution duration. It does not send cancellation, remove the request, undo the addition, or invalidate the reference. Scheduler delays also mean “10 milliseconds” is not a promise that the caller's next expression runs at an exact wall-clock deadline. Unrelated traffic is retained; its presence is not success for this receive.

Without the separate acknowledgements and queries, `:timeout` alone would not tell us whether the request was unhandled, already applied, or had a reply still on its way. Here the extra evidence proves one particular possibility: **work already applied, result not yet delivered**. A single reproducible counterexample is enough to reject “timeout proves failure.” These are local fixture observations, not proofs about network delivery, distributed failures, persistence, or production availability.

The original late reply cannot accidentally satisfy a later request's pinned receive: its reference is different. But it has not disappeared. The example intentionally selects it under its original token. Code that forgets old references without a late-message policy can leave traffic accumulating; selective receive is relevance, not automatic mailbox management.

## How the small barriers establish the trace

Only now do we need the supporting protocol. `start/1` spawns a state owner whose recursive arguments are `owner`, `state`, and `pending`. As in Chapter 11, changing state means passing a new immutable integer to the next invocation. `pending` is either `nil` or one `{ref, result}` pair: **one held reply slot**, not an arbitrary queue of jobs.

`add/2` creates a reference, sends the addition, and waits for `:applied` evidence before returning the reference. It is unlike Lesson036's submission-only `request/2`. The state owner's addition branch is:

```elixir
      {^owner, ref, {:add, amount}} when pending == nil and is_integer(amount) ->
        next = state + amount
        send(owner, {self(), ref, {:applied, next}})
        loop(owner, next, {ref, next})
```

The arithmetic precedes the application acknowledgement. The next loop invocation owns both updated state and the held response. A read branch can still respond while `pending` is occupied: the server does not block inside a second receive that accepts only release messages. `read/1` uses a separate reference and a `:state` response, so reading does not consume the addition reply.

`release/2` sends a release request carrying the held reference and waits for `:queued` evidence. The server checks that reference against its pending pair, then performs these consecutive expressions:

```elixir
        send(owner, {self(), ref, {:reply, result}})
        send(owner, {self(), ref, {:queued, :ok}})
        loop(owner, state, nil)
```

Both messages go from the same server to the same owner. Ordinary per-sender ordering means selecting the later `:queued` acknowledgement establishes that the earlier reply is already in the mailbox. Selection skips that reply rather than consuming it. This is the **queued-success barrier**, distinct from the earlier **applied-effect acknowledgement**. Neither is a claim about general production behavior: they are explicit messages implemented by this fixture.

This is why the fresh contrast can reliably return success with the same `10` millisecond wait. It releases and observes the queued acknowledgement **before** calling `await/3`. The reply is already available; no race against server computation supplies the success evidence. Other 1000 ms acknowledgement waits and the server's 5000 ms idle fallback are finite failure/lifetime guards, not measurements used to prove the trace. Keep to the supplied finite sequences; this is not a general concurrent addition service.

Run from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/037-timeouts.exs)
```

Expect client wait `:timeout`, state despite timeout `5`, original late reply `{:ok, 5}`, second application `10`, and fresh-run reply `{:ok, 5}`. The retry is one explicit demonstration, not an implemented retry mechanism. A fresh **request** reference does not make the **business operation** idempotent. Idempotent means that repetition has the same effect as one application; adding five twice does not. Safe retries need a separate operation policy, potentially including recognition of repeated logical operations. This lesson implements no deduplication and promises no exactly-once execution.

## Own cleanup as carefully as selection

The examples use `try do ... after ... end`. Unlike receive's timeout `after`, this `after` performs cleanup after ordinary completion or exception. It is not a promise that cleanup runs after forced process death.

Lesson036's failure cleanup makes a nonblocking stop send to its own server PID with a fresh token. Normal `stop/1` separately awaits a correlated acknowledgement. The tests verify that cleanup still requests stop when the body raises. A stop acknowledgement says the server reached its stop clause, **not that the caller has observed process death**.

Lesson037's `stop/1` also accounts for held or already-queued replies. The server releases any pending reply, then sends a stop marker. The caller's private `finish/2` selects that marker or consumes only this server's known `:applied`, `:reply`, `:queued`, and `:state` protocol shapes until the marker arrives. It does not flush arbitrary mailbox messages. This bounded ownership discipline handles a body failing before a held reply is released, or after release but before the queued reply is consumed. Cleanup itself has a finite failure guard and can fail; it is not an infallible shutdown system.

Run the focused tests from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/036-request-reply_test.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/037-timeouts_test.exs)
```

Expected summaries are **3 tests, 0 failures** and **4 tests, 0 failures**, respectively. Seeds and timings are incidental. The [timeout tests](../lab/test/037-timeouts_test.exs) check the applied-before-timeout trace, original late reply, duplicate effect, and a fresh success case with initial `20` plus `3`, yielding `{:ok, 23}`. They also contain expected assertion/exception failures inside passing cleanup tests. Unrelated traffic survives cleanup and is recovered explicitly; only then do scoped mailbox snapshots check for leftovers. Those empty snapshots are evidence for these completed fixtures, not permission for general mailbox flushing.

## Carry two independent questions forward

The installed contracts for [make_ref](https://hexdocs.pm/elixir/1.19.5/Kernel.html#make_ref/0) and [receive](https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#receive/1) supply the essential tools: practical fresh identities, pinned selective matching, retained nonmatches, and bounded waits. Standard receive patterns are enough for these experiments. Later Task and GenServer APIs handle common request bookkeeping; we should not turn these teaching loops into a homemade framework. Their conveniences still require reading the API's failure and timeout contract and deciding whether repeating the application operation is safe.

Keep the two questions independent: **Which request does this reply describe? What does the available evidence establish about its effect?** A reference answers the first within the protocol. A timeout alone does not answer the second. In the controlled trace, acknowledgements and reads add the missing evidence, without making timeout into cancellation or correlation into deduplication.

The next chapter separates process death notification from application results and studies linked lifetimes. Even a correctly correlated result or stop acknowledgement is not yet an independent observation that a process has terminated.

---

[Previous: 11](11-processes-and-state.md) · [Course](README.md) · [Next: 13](13-lifetime-and-tasks.md)
