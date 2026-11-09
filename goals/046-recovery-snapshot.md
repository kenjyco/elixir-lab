# 046 · Recover explicit state from a persisted snapshot

**Outcome and question.** What minimum recovery contract can survive a process crash without pretending every accepted update is durable?

**Prerequisites.** [031](031-files.md), [043](043-supervision.md), [044](044-backpressure.md). File read/error contracts, process restart, volatile-state loss and bounded inputs; ETS is not required.

**Dispatch gate.** Conditional P — dispatch only after Goal 043 demonstrates state loss and a concrete problem explicitly requires recovery after a process crash. Record the approved durability scope and branch selection first. A volatile counter with acceptable reset behavior does not pass this gate.

**Language and library.** `File.write/2`, `File.read/1`, `Integer.parse/1`; temporary-directory creation/cleanup; GenServer initialization; an explicit textual snapshot format.

**Permitted scope.** Persist one bounded nonnegative integer as text in a uniquely named temporary directory created and cleaned up by the example. Explain the few System/File calls used for this owned resource. Save an explicit checkpoint, then let a supervised counter restore it on initialization. Define durability only for a completed snapshot write followed by a child-process crash, not a machine or disk failure.

**Expected artifacts.** `lab/lib/lesson_046.ex`, `lab/examples/046-recovery-snapshot.exs`, and `lab/test/046-recovery-snapshot_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/046-recovery-snapshot.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/046-recovery-snapshot_test.exs)
```

**Baseline observations.** Save 5 successfully, change volatile state to 7 without another snapshot, crash the child, and restore 5 after restart.

**Changed input or failure.** A missing snapshot initializes 0; corrupt text returns `{:error, :invalid_snapshot}` and refuses startup. A failed write reports the File error and must not acknowledge a successful checkpoint.

**Driver verification.** Use temporary files and an isolated supervisor; assert the recovery boundary, corrupt/missing distinction and write-error handling. Verify a corrupt snapshot is not silently replaced and unsaved 7 is not labelled durable. A failed write may leave uncertain file contents; claim no atomic replacement guarantee. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Restart and state recovery are separate operations. A snapshot gives a chosen recovery point, not automatic transactional persistence, idempotent retries or power-loss safety. Compare the tiny File solution with documented DETS/disk_log capabilities before considering a broader design.

**Explicit exclusions.** General serializers, untrusted binary_to_term, databases, distributed recovery and atomic/power-failure guarantees beyond the tested contract.

**Stop condition.** If selected, the exact saved-state boundary and visible failure policies are tested; otherwise leave this goal undispatched.
