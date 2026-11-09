# 034 · Observe mailbox ordering and selective receive

**Outcome and question.** What happens to an earlier message when receive selects a later matching one?

**Prerequisites.** [033](033-first-process.md). PIDs, send, receive, patterns and finite timeout guards.

**Dispatch gate.** Core

**Language and library.** `send/2`, selective `receive`, `after`; same-sender ordering guarantees.

**Permitted scope.** One controlled sender sends `{:first, 1}` then `{:second, 2}` to one receiver. Receive the second shape first, then receive the first. Contrast this with receiving either shape in arrival order.

**Expected artifacts.** `lab/lib/lesson_034.ex`, `lab/examples/034-mailboxes.exs`, and `lab/test/034-mailboxes_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/034-mailboxes.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/034-mailboxes_test.exs)
```

**Baseline observations.** Selective receive returns second then first, proving the unmatched first message remained queued; a broad matching receive observes first then second from that sender.

**Changed input or failure.** Use two independent senders and assert each sender's internal sequence only, without requiring an inter-sender total order. Include an unmatched message and verify it remains available.

**Driver verification.** Use acknowledgement barriers, unique test tags and bounded receives. Assert per-sender order and message retention; do not assert timing-derived interleavings or treat a single observed order as a runtime guarantee. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Mailbox arrival order and selection order differ. Signals from one sender to one recipient preserve order; multiple senders supply no single global ordering guarantee. Repeated selective scans can become expensive.

**Explicit exclusions.** Custom mailbox queues, busy receive loops, networks and strict scheduler expectations.

**Stop condition.** Same-sender order, selective retention and inter-sender uncertainty are distinguished by runnable examples.
