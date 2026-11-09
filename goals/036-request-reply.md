# 036 · Correlate requests with replies

**Outcome and question.** How can a caller avoid mistaking another request's reply for its own?

**Prerequisites.** [035](035-process-state.md). Process state, mailbox selection, tuples and pinned patterns.

**Dispatch gate.** Core

**Language and library.** `make_ref/0`, reference values; `{caller, ref, request}` envelopes; pinned reply matching.

**Permitted scope.** Add request IDs to a small counter or echo protocol and return each ID with its response. Issue two requests while controlling the order in which the client receives their replies.

**Expected artifacts.** `lab/lib/lesson_036.ex`, `lab/examples/036-request-reply.exs`, and `lab/test/036-request-reply_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/036-request-reply.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/036-request-reply_test.exs)
```

**Baseline observations.** Each reply has its originating reference and expected result; selecting the second reference leaves the first response for its own receive.

**Changed input or failure.** Place an unrelated tagged reply in the mailbox before awaiting the real reply; it must not satisfy the receive or be silently discarded.

**Driver verification.** Assert reference distinction, matching and retained unrelated messages with finite receives; use bounded clients and stop the server. Keep server PID identity explicit. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Correlation establishes which operation a reply describes. A fresh reference is a convenient unique token, not proof of authorization, cancellation or exactly-once execution.

**Explicit exclusions.** Timeout recovery, retries, distributed IDs and generic RPC libraries.

**Stop condition.** Two outstanding requests and unrelated traffic cannot be confused by the example.
