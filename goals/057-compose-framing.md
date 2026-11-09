# 057 · Compose resequencing with incremental frame decoding

**Outcome and question.** Can two correct components recover messages from out-of-order fragments without violating either component's assumptions?

**Prerequisites.** [051](051-incremental-decoder.md), [054](054-validate-fragments.md), [056](056-resequencing-buffer.md). An accepted level-1 resequencing buffer and the incremental decoder state machine, with both contracts verified.

**Dispatch gate.** Conditional R2 — dispatch only after an accepted Goal 056 and a separately reviewed need for incremental decoded output. Review the component contracts and conflict cases first; if complete-batch decoding suffices, stop the branch successfully.

**Language and library.** Pure composition of buffer new/insert/finish and decoder new/feed/finish; Enum permutation enumeration; OTP decoder oracle.

**Permitted scope.** Name the two first-level components and their operations. Feed the decoder only bytes released by the buffer; keep both states explicit. Define finalization in order: require complete fragment coverage, then require a complete final frame. Preserve error origin and apply the approved pending-byte cap.

**Expected artifacts.** `lab/lib/lesson_057.ex`, `lab/examples/057-compose-framing.exs`, and `lab/test/057-compose-framing_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/057-compose-framing.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/057-compose-framing_test.exs)
```

**Baseline observations.** The three Goal 054 fragments reconstruct `["cat", ""]` for all six arrival permutations, equal to validated complete-batch assembly followed by OTP-based batch decoding.

**Changed input or failure.** Insert a later fragment across an unresolved gap and assert the decoder sees no bytes from it. Include a different split where the released contiguous prefix ends inside a frame; the decoder must retain that incomplete suffix. Distinguish fragment-gap finish from truncated-frame finish.

**Driver verification.** Use an explicit six-permutation oracle comparison, per-arrival emission traces, byte conservation and final-empty-state assertions. Test both collision cases, malformed fragments and cap rejection. Verify failed insertion does not partially advance decoder state. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** The added capability is incremental message recovery from out-of-order arrivals. The buffer may legally retain bytes beyond a gap while the decoder requires contiguous bytes; even a released prefix need not end on a frame boundary. Composition needs an explicit contract at that boundary.

**Explicit exclusions.** Processes, networking, distributed ordering, new custom containers and claims of novelty or automatic superiority.

**Stop condition.** All permutations match the batch oracle, both incompatible assumptions are exercised, and the added capability still justifies the combined complexity; otherwise retain the simpler result.
