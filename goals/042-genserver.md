# 042 · Express a stateful protocol with GenServer

**Outcome and question.** How can a stateful component expose several validated operations and clear lifecycle callbacks?

**Prerequisites.** [024](024-structs.md), [037](037-timeouts.md), [041](041-agents.md). Named record shapes, process-owned state, request/reply, timeout ambiguity and Agent limits.

**Dispatch gate.** Core

**Language and library.** `GenServer.start_link/3`, `call/3`, `cast/2`; `init/1`, `handle_call/3`, `handle_cast/2`; `use GenServer`, `@impl` and behaviour contracts.

**Permitted scope.** Create a tiny bounded reservation counter: reserve returns success or full, release frees a slot, status reports occupancy. Explain callback return tuples and that use supplies standard support code; no macro internals are needed.

**Expected artifacts.** `lab/lib/lesson_042.ex`, `lab/examples/042-genserver.exs`, and `lab/test/042-genserver_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/042-genserver.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/042-genserver_test.exs)
```

**Baseline observations.** With capacity 2, two reservations succeed, a third returns full, release followed by reserve succeeds again.

**Changed input or failure.** Reject an invalid capacity or malformed reservation without corrupting state. Demonstrate cast returning before acknowledgement and use a same-sender call barrier when testing a preceding cast.

**Driver verification.** Assert occupancy stays between 0 and capacity, rejected operations preserve state, and calls/casts have the documented acknowledgement semantics. Use start_supervised! in tests only after explaining its cleanup role. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** A behaviour specifies callbacks; GenServer handles standard process mechanics while callback code defines policy. Call timeout remains ambiguous, and cast returning :ok is not proof that the operation ran.

**Explicit exclusions.** Blocking external work inside callbacks, public registries, supervision design and a generic RPC layer.

**Stop condition.** The validated protocol, callback contracts and call/cast distinction are replayable.
