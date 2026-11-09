# 033 · Run a function in a separate BEAM process

**Outcome and question.** What changes when a calculation runs in a process instead of an ordinary function call?

**Prerequisites.** [015](015-closures.md), [021](021-repeatable-tests.md). Closures, function calls, immutable values, tuples and ExUnit; no binary-framing prerequisites.

**Dispatch gate.** Core

**Language and library.** `spawn/1`, `self/0`, PID values, `send/2`, `receive`; receive timeout as a finite test guard.

**Permitted scope.** Compare calling a function returning self() with spawning a closure. Capture the parent PID, let the child calculate 2 + 3, send its PID and result back, and receive that message. Explain each messaging construct before use.

**Expected artifacts.** `lab/lib/lesson_033.ex`, `lab/examples/033-first-process.exs`, and `lab/test/033-first-process_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/033-first-process.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/033-first-process_test.exs)
```

**Baseline observations.** The direct call reports the caller PID; spawn returns a distinct PID, and the child sends result 5. The child's function return is not the return value of spawn.

**Changed input or failure.** Change the child input to 10 + 3 and receive 13. Rebind a captured integer inside the child and show the parent's binding is unchanged.

**Driver verification.** Assert PID equality/inequality and returned values, never literal PID strings or scheduler print order. Use a message handshake and a bounded receive, clean up any live child, and do not use sleeps as synchronization. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** BEAM processes are isolated execution contexts with their own state and mailboxes; they are not ordinary calls or OS processes. Values can be communicated without giving another process permission to mutate the sender's binding.

**Explicit exclusions.** Binary fragments, Tasks, servers, shared-state APIs and performance comparisons.

**Stop condition.** Separate identity, explicit result delivery and binding isolation have deterministic evidence.
