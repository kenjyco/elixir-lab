[Read the guided 18-chapter course](../lessons/README.md) · [Start Chapter 01](../lessons/01-values-and-bindings.md)

# Learning goals

Goal 001 has [runnable source and explanation](../examples/001-values.exs) and a [changed-input companion](../examples/001-values-changed.exs). Start there, then read Goal 002's [runnable source and explanation](../examples/002-bindings.exs) and [changed-input companion](../examples/002-bindings-changed.exs). Goals 003 and 004 have [numbers](../examples/003-numbers.exs) and [atoms](../examples/004-atoms.exs) source with explanations and both baseline and changed-input cases. Goal 005 has [tuples source and explanation](../examples/005-tuples.exs) and a separately runnable [invalid-index companion](../examples/005-tuples-failure.exs) that intentionally raises ArgumentError. Goal 006 has [lists source and explanation](../examples/006-lists.exs) and a separately runnable [empty-head companion](../examples/006-lists-failure.exs) that intentionally raises ArgumentError. Goal 007 has [matching source and explanation](../examples/007-matching.exs) and separately runnable [pin-mismatch](../examples/007-matching-pin-failure.exs) and [shape-mismatch](../examples/007-matching-shape-failure.exs) companions that intentionally raise MatchError. Goal 008 has [maps source and explanation](../examples/008-maps.exs) with baseline and changed-input cases for keyed access, subset matching and default-value ambiguity. Goal 009 has [map-fetch source and explanation](../examples/009-map-fetch.exs) contrasting present, empty, nil and missing results with defaulted lookup. Goal 010 has [map-put source and explanation](../examples/010-map-put.exs) showing replacement, insertion and rebinding without mutating earlier maps. Goal 011 has [case source and explanation](../examples/011-case.exs) selecting found, empty and missing messages with branch-local bindings, plus a separately runnable [missing-clause companion](../examples/011-case-failure.exs) that intentionally raises CaseClauseError. Goal 012 has [functions source and explanation](../examples/012-functions.exs) demonstrating `add/2`, `add/3` and retained caller inputs, plus a separately runnable [wrong-arity companion](../examples/012-functions-failure.exs) that intentionally raises UndefinedFunctionError. Goal 013 has [clauses source and explanation](../examples/013-clauses.exs) comparing `describe/1` parameter patterns with equivalent `case` branches, plus a separately runnable [unsupported-shape companion](../examples/013-clauses-failure.exs) that intentionally raises FunctionClauseError. Goal 014 has [guards source and explanation](../examples/014-guards.exs) comparing guarded quantity validation with a helper-based body decision, plus a separately runnable [invalid-guard companion](../examples/014-guards-invalid.exs) that intentionally fails compilation on a local helper call. Goal 015 has [closures source and explanation](../examples/015-closures.exs) showing retained lexical bindings, passing behavior to `apply_twice/2`, and named-function capture versus explicit `fn`. Goal 016 has [recursion source and explanation](../examples/016-recursion.exs) showing a decreasing integer argument, a zero base case, rejected inputs and positive library comparisons. Goal 017 has [list-traversal source and explanation](../examples/017-list-traversal.exs) tracing prepend accumulation and one reverse, with body-recursive and Enum.map comparisons for baseline, empty, singleton and duplicate inputs. Goal 018 has [enum-transform source and explanation](../examples/018-enum-transform.exs) filtering even integers then squaring them, with all-odd, duplicate and inclusive-range cases. Goal 019 has [aggregation source and explanation](../examples/019-aggregation.exs) tracing a combined sum/count reduction, comparing its sum with Enum.sum and using Enum.frequencies for drink counts, including empty inputs. Goal 020 has [pipelines source and explanation](../examples/020-pipelines.exs) comparing named intermediates, nested calls and first-argument pipelines on baseline and all-odd inputs, plus subtraction to expose argument order. Goal 021 has a [compiled summary module](../lab/lib/lesson_021.ex), [runnable example](../lab/examples/021-repeatable-tests.exs) and [ExUnit tests](../lab/test/021-repeatable-tests_test.exs) for integer-only sum/count behavior. Goal 022 has a [shared-label module](../lab/lib/lesson_022.ex), [runnable example](../lab/examples/022-sets.exs) and [tests](../lab/test/022-sets_test.exs) comparing list quantities with set membership and intersection. Goal 023 has a [limit-check module](../lab/lib/lesson_023.ex), [runnable example](../lab/examples/023-keywords.exs) and [tests](../lab/test/023-keywords_test.exs) for duplicate keyword options, replacement and map comparison. Goal 024 has a [reading struct and constructor](../lab/lib/lesson_024.ex), [runnable example](../lab/examples/024-structs.exs) and [tests](../lab/test/024-structs_test.exs) contrasting named shape with domain validation. Goal 025 has a [whole-integer parser](../lab/lib/lesson_025.ex), [runnable example](../lab/examples/025-parse-results.exs) and [tests](../lab/test/025-parse-results_test.exs) comparing library prefix results with explicit whole-input outcomes. Goal 026 has a [narrow conversion boundary](../lab/lib/lesson_026.ex), [runnable example](../lab/examples/026-exceptions.exs) and [tests](../lab/test/026-exceptions_test.exs) contrasting exceptions with ordinary parser failures. Goal 027 has a [case/with quantity module](../lab/lib/lesson_027.ex), [runnable example](../lab/examples/027-with.exs) and [tests](../lab/test/027-with_test.exs) preserving distinct failures across dependent steps. Goal 028 has a [UTF-8 counting module](../lab/lib/lesson_028.ex), [runnable example](../lab/examples/028-unicode.exs) and [tests](../lab/test/028-unicode_test.exs) distinguishing bytes, code points, graphemes and charlists. Goal 029 has a [binary-pattern module](../lab/lib/lesson_029.ex), [runnable example](../lab/examples/029-binary-patterns.exs) and [tests](../lab/test/029-binary-patterns_test.exs) for fixed byte fields, endianness and short-input nonmatches. Goal 030 has an [eager/lazy comparison module](../lab/lib/lesson_030.ex), [runnable example](../lab/examples/030-streams.exs) and [tests](../lab/test/030-streams_test.exs) showing delayed callbacks, bounded consumption and repeated work. Goal 031 has a [source-relative fixture reader](../lab/lib/lesson_031.ex), [runnable example](../lab/examples/031-files.exs) and [tests](../lab/test/031-files_test.exs) for exact bytes, empty success and missing-file errors. Goal 032 has a [scalar byte-total module](../lab/lib/lesson_032.ex), [runnable example](../lab/examples/032-file-streams.exs) and [tests](../lab/test/032-file-streams_test.exs) for bounded chunk consumption, CRLF behavior and deferred file errors. Goal 033 has a [first-process module](../lab/lib/lesson_033.ex), [runnable example](../lab/examples/033-first-process.exs) and [tests](../lab/test/033-first-process_test.exs) for separate identity, explicit result delivery and binding isolation. Goal 034 has a [mailbox module](../lab/lib/lesson_034.ex), [runnable example](../lab/examples/034-mailboxes.exs) and [tests](../lab/test/034-mailboxes_test.exs) for selective retention, ordinary-message ordering and independent senders. Goal 035 has a [counter receive-loop module](../lab/lib/lesson_035.ex), [runnable example](../lab/examples/035-process-state.exs) and [tests](../lab/test/035-process-state_test.exs) for independent evolving state, acknowledged updates and noninteger rejection. Goal 036 has a [correlated echo module](../lab/lib/lesson_036.ex), [runnable example](../lab/examples/036-request-reply.exs) and [tests](../lab/test/036-request-reply_test.exs) for two outstanding requests, reference-selected replies and retained unrelated traffic. Goal 037 has a [controlled timeout server](../lab/lib/lesson_037.ex), [runnable example](../lab/examples/037-timeouts.exs) and [tests](../lab/test/037-timeouts_test.exs) for applied-but-timed-out additions, original-reference late replies, unsafe retry effects and barrier-controlled success. Goal 038 has a [monitored worker](../lab/lib/lesson_038.ex), [example](../lab/examples/038-monitors.exs) and [tests](../lab/test/038-monitors_test.exs) separating results from normal/abnormal death and verifying live demonitor cleanup with an independent witness. Goal 039 has a [linked/monitored pair](../lab/lib/lesson_039.ex), [example](../lab/examples/039-links.exs) and [tests](../lab/test/039-links_test.exs) contrasting abnormal propagation, monitored survival, normal exit and isolated trapping. Goal 040 has an [owned Task module](../lab/lib/lesson_040.ex), [example](../lab/examples/040-tasks.exs) and [tests](../lab/test/040-tasks_test.exs) for async squares, bounded stream barriers, explicit shutdown and isolated linked failure. Goal 041 has an [Agent counter module](../lab/lib/lesson_041.ex), [example](../lab/examples/041-agents.exs) and [tests](../lab/test/041-agents_test.exs) for process-owned state, get-and-update replies and barrier-forced stale versus atomic increments. Goal 042 has a [bounded GenServer reservation module](../lab/lib/lesson_042.ex), [example](../lab/examples/042-genserver.exs) and [tests](../lab/test/042-genserver_test.exs) for validated calls, callback contracts and cast submission versus processing. Goal 043 has a [supervised counter module](../lab/lib/lesson_043.ex), [example](../lab/examples/043-supervision.exs) and [tests](../lab/test/043-supervision_test.exs) for PID replacement, volatile state loss and isolated restart-intensity shutdown. Goal 044 has a [credit/admission module](../lab/lib/lesson_044.ex), [example](../lab/examples/044-backpressure.exs) and [tests](../lab/test/044-backpressure_test.exs) comparing a finite Task stream with cooperative admission and a raw-mailbox counterexample. Goal 047 has a [one-frame module and explanation](../lab/lib/lesson_047.ex), [example](../lab/examples/047-one-frame.exs) and [tests](../lab/test/047-one-frame_test.exs) for a one-byte payload length, exact remainder and explicit incomplete result. Goal 048 has an [OTP comparison and explanation](../lab/lib/lesson_048.ex), [example](../lab/examples/048-otp-packet.exs) and [tests](../lab/test/048-otp-packet_test.exs) for exact rest bytes, incomplete total-size hints and body-size limits. Goal 049 has a [fixed-count two-frame module and explanation](../lab/lib/lesson_049.ex), [example](../lab/examples/049-two-frames.exs) and [tests](../lab/test/049-two-frames_test.exs) tracing the intermediate rest, byte consumption and retained incomplete bytes. Goal 050 has a [recursive batch module and explanation](../lab/lib/lesson_050.ex), [example](../lab/examples/050-frame-recursion.exs) and [tests](../lab/test/050-frame-recursion_test.exs) for ordered payloads, byte conservation and retained incomplete/error suffixes. Goal 051 has a [pure incremental module and explanation](../lab/lib/lesson_051.ex), [example and hand trace](../lab/examples/051-incremental-decoder.exs) and [tests](../lab/test/051-incremental-decoder_test.exs) for ordered chunk arrival, incomplete-only state and explicit EOF/error policies. Goal 052 has a [file-fed scalar consumer and explanation](../lab/lib/lesson_052.ex), [example](../lab/examples/052-streamed-frames.exs) and [tests](../lab/test/052-streamed-frames_test.exs) distinguishing full/truncated EOF from two-payload partial consumption and accounting for chunk overread/discard. Goal 053 has a [known-valid batch assembler and contract](../lab/lib/lesson_053.ex), [example](../lab/examples/053-batch-fragments.exs) and [tests](../lab/test/053-batch-fragments_test.exs) for byte-offset sorting/joining and an outside-contract gap counterexample. Goal 054 has a [strict complete-batch validator and error contract](../lab/lib/lesson_054.ex), [example](../lab/examples/054-validate-fragments.exs) and [tests](../lab/test/054-validate-fragments_test.exs) checking declared extent, gaps, duplicates and overlaps before assembly. Goal 055 has an [offline comparison and collection decision](../lab/lib/lesson_055.ex), [example](../lab/examples/055-structure-decision.exs) and [tests](../lab/test/055-structure-decision_test.exs) observing early contiguous release with ordinary lists; the standard solution wins. Goals 045–046 remain deferred under their conditional gates; Goals 056–057 remain locked authored specifications, not completed lessons. Each finished lesson will include runnable source and a short explanation beside the code. The first twenty lessons use standalone scripts; Goal 021 introduces one shared, dependency-free Mix project at `lab/`.

The reference environment is Elixir 1.19.5 on Erlang/OTP 28.3.2 (ERTS 16.2.1). Verify APIs against the installed release. Goals 001–044 and 047–055 are implemented. Replay Goal 055 and the shared suite from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/055-structure-decision.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/055-structure-decision_test.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test)
```

## Order and branches

Numbers give the default reading order. The prerequisite column lists direct dependencies; their prerequisites apply transitively. A skipped conditional branch does not block later independent goals. No goal may rely on an unlisted prior lesson's module or on a previous IEx session. If implementation reveals another prerequisite, amend the specification before dispatch rather than hiding it in the example.

- Goals 001–032 establish the pure-language and standard-library foundations. Finish the first two-goal checkpoint before dispatching Goal 003.
- Goals 033–044 form an independent BEAM progression. It can start after its stated prerequisites, including Goal 021, and needs no framing implementation.
- Goals 045 and 046 are separate conditional BEAM extensions, not automatic next steps.
- Goals 047–054 are an optional binary-framing path. They need no BEAM implementation. Goal 055 additionally requires the bounded-input work in Goal 032.
- Goals 055–057 require explicit evidence and branch decisions. A standard-library win is a successful conclusion; Goal 056 or 057 must then remain undispatched. Numbers never authorize invention.

Gate evidence and branch decisions belong in the parent workspace. A future driver must have an approved run scope, fulfilled prerequisites and the goal-specific gate before dispatch. Owner questions and experiments are welcome; no goal requires attendance, predictions, quizzes or proof of personal comprehension.

## Shared implementation and verification contract

Every numbered file states an outcome, question, conceptual prerequisites, relevant facilities, permitted scope, artifacts, replay command, baseline, changed/failure case, verification, explanation, exclusions and stop condition. Read the entire file and its direct prerequisites before implementation.

Before solving a meaningful problem, inspect the relevant installed public documentation. In IEx, use `h(Module.function/arity)` and `i(value)`; for operators and special forms consult Kernel and Kernel.SpecialForms. Read the module guide when a function contract alone omits important semantics. For Erlang functions use `h(:erlang.decode_packet/3)` or the installed OTP documentation. A brief source reading is optional when it resolves an actual question; identify the function and release, and link to matching upstream source if local source is absent. Do not vendor implementations.

The nearby explanation must state each central facility's input/output contract, guarantees, important limitations or failures, why programmers normally choose it, and what demonstrated pressure could justify an alternative. Teach syntax when it first becomes necessary. Do not turn early lessons into API catalogues or assume unfamiliar constructs explain themselves.

The future driver, without requiring owner participation, must:

1. Run the exact replay command from a fresh process, then all specified companions. The main example contains clearly identified baseline and changed cases unless a companion is specified. Early examples can identify output by source comments and explanation; they need no new formatting syntax just to print labels.
2. Capture actual stdout, stderr and exit status outside the repository. Compare them with the specified values, error classes and state transitions; a zero exit status alone is insufficient. For intentionally failing scripts, require nonzero status and the named diagnostic category, not unstable stack-trace details.
3. From Goal 021 onward, run the focused tests and relevant existing tests; run the shared project suite before acceptance. Inspect assertions against the contract. Passing tests with missing cases do not satisfy the goal. Tests must expose behavior or invariants, not simply mirror code.
4. Review the entire implementation diff and every new file. Keep only source, necessary configuration/fixtures/tests and concise learner explanations. No operational transcripts, QA receipts, commit plans, private build output or worker instructions belong here.
5. Record verified outcomes, surprising results, unresolved questions and the next eligible goal in the parent workspace. Distinguish executable correctness from any claim about what the owner has learned.

All replay commands are relative to the child repository root. The Mix commands use a subshell to preserve that root, and put build output in `../../runs/mix-build` relative to `lab/`, outside the repository. A clean-checkout verifier may set an equivalent private absolute build path. No external dependencies, services or installations are needed for these specifications. Fixtures are tiny and declared; any writable experiment files use temporary directories and cleanup. Examples must be independently replayable with their declared modules, never leftover VM state or another lesson's processes.

Concurrency evidence must use messages, references and barriers to establish ordering. Give waits finite failure deadlines; do not use sleeps to manufacture reliable interleavings. Assert PID/reference relationships rather than literal rendering, bound job/input counts, isolate deliberate crashes and clean up live processes. Do not generalize a measured fixture into a runtime-wide timing or capacity guarantee.

## Ordered inventory

Every title links to its full specification. Artifacts named there are future deliverables, not files created during goal authoring.

### Values, binding and matching

| Goal | Learning outcome | Direct prerequisites | Gate |
| --- | --- | --- | --- |
| 001 | [Evaluate values and observe results](001-values.md) | None | Core |
| 002 | [Rebind names without mutating values](002-bindings.md) | 001 | Initial checkpoint follows |
| 003 | [Choose integer and floating-point arithmetic](003-numbers.md) | 001, 002 | Core |
| 004 | [Use atoms, booleans and nil deliberately](004-atoms.md) | 003 | Core |
| 005 | [Group fixed-position values in tuples](005-tuples.md) | 004 | Core |
| 006 | [Understand a list as head and tail](006-lists.md) | 005 | Core |
| 007 | [Destructure, pin and recognize failed matches](007-matching.md) | 002, 005, 006 | Core |
| 008 | [Represent values by keys](008-maps.md) | 004, 005, 007 | Core |
| 009 | [Distinguish present, empty and missing values](009-map-fetch.md) | 008 | Core |
| 010 | [Transform a map without changing its source](010-map-put.md) | 009 | Core |
| 011 | [Choose behavior by matching a result](011-case.md) | 007, 009, 010 | Core |

### Functions and transformations

| Goal | Learning outcome | Direct prerequisites | Gate |
| --- | --- | --- | --- |
| 012 | [Name reusable functions and their arities](012-functions.md) | 011 | Core |
| 013 | [Dispatch function calls through patterns](013-clauses.md) | 012 | Core |
| 014 | [Refine patterns with permitted guards](014-guards.md) | 013 | Core |
| 015 | [Pass functions and capture lexical values](015-closures.md) | 014 | Core |
| 016 | [Make progress toward a recursive base case](016-recursion.md) | 014, 015 | Core |
| 017 | [Traverse a list with recursive accumulation](017-list-traversal.md) | 006, 013, 016 | Core |
| 018 | [Filter and map with Enum](018-enum-transform.md) | 015, 017 | Core |
| 019 | [Reduce values into a useful summary](019-aggregation.md) | 010, 018 | Core |
| 020 | [Read function composition as data flow](020-pipelines.md) | 018, 019 | Core |

### Reusable behavior and collection choices

| Goal | Learning outcome | Direct prerequisites | Gate |
| --- | --- | --- | --- |
| 021 | [Put reusable behavior under Mix and ExUnit](021-repeatable-tests.md) | 019, 020 | Core |
| 022 | [Choose membership and uniqueness with MapSet](022-sets.md) | 021 | Core |
| 023 | [Use keyword lists for ordered options](023-keywords.md) | 006, 009, 021 | Core |
| 024 | [Give a record a named shape with a struct](024-structs.md) | 012, 014, 021, 023 | Core |
| 025 | [Represent expected failures as ordinary values](025-parse-results.md) | 011, 014, 021 | Core |
| 026 | [Separate exceptional failures from expected results](026-exceptions.md) | 025 | Core |
| 027 | [Compose fallible steps without losing failure meaning](027-with.md) | 025, 026 | Core |

### Text, binary data and bounded input

| Goal | Learning outcome | Direct prerequisites | Gate |
| --- | --- | --- | --- |
| 028 | [Distinguish text, graphemes and bytes](028-unicode.md) | 018, 021, 023, 026 | Core |
| 029 | [Match binary segments with explicit byte sizes](029-binary-patterns.md) | 007, 014, 028 | Core |
| 030 | [Observe eager and lazy enumeration](030-streams.md) | 018, 020, 021 | Core |
| 031 | [Read a small file through explicit IO contracts](031-files.md) | 023, 026, 028 | Core |
| 032 | [Consume a file in bounded pieces](032-file-streams.md) | 029, 030, 031 | Core |

### Independent BEAM progression

| Goal | Learning outcome | Direct prerequisites | Gate |
| --- | --- | --- | --- |
| 033 | [Run a function in a separate BEAM process](033-first-process.md) | 015, 021 | Core |
| 034 | [Observe mailbox ordering and selective receive](034-mailboxes.md) | 033 | Core |
| 035 | [Own evolving state in a receive loop](035-process-state.md) | 016, 017, 034 | Core |
| 036 | [Correlate requests with replies](036-request-reply.md) | 035 | Core |
| 037 | [Expose the ambiguity of a timed-out operation](037-timeouts.md) | 036 | Core |
| 038 | [Observe process lifetime without joining its failure](038-monitors.md) | 036, 037 | Core |
| 039 | [Compare linked failure with monitoring](039-links.md) | 038 | Core |
| 040 | [Use Task for bounded asynchronous work](040-tasks.md) | 023, 024, 030, 038, 039 | Core |
| 041 | [Coordinate a small state value with Agent](041-agents.md) | 035, 040 | Core |
| 042 | [Express a stateful protocol with GenServer](042-genserver.md) | 024, 037, 041 | Core |
| 043 | [Restart a failed child and observe lost state](043-supervision.md) | 038, 039, 042 | Core |
| 044 | [Bound admitted work and expose overload](044-backpressure.md) | 032, 040, 042, 043 | Core |

### Conditional BEAM extensions

| Goal | Learning outcome | Direct prerequisites | Gate |
| --- | --- | --- | --- |
| 045 | [Test whether shared reads justify ETS](045-ets-ownership.md) | 043, 044 | E: shared-read pressure |
| 046 | [Recover explicit state from a persisted snapshot](046-recovery-snapshot.md) | 031, 043, 044 | P: recovery requirement |

### Optional framing and complete-batch baselines

| Goal | Learning outcome | Direct prerequisites | Gate |
| --- | --- | --- | --- |
| 047 | [Match one complete length-prefixed frame](047-one-frame.md) | 029, 021 | F: optional framing |
| 048 | [Compare the frame match with OTP packet decoding](048-otp-packet.md) | 047 | F: optional framing |
| 049 | [Decode two complete frames without losing the remainder](049-two-frames.md) | 048 | F: optional framing |
| 050 | [Decode a variable-size complete batch recursively](050-frame-recursion.md) | 016, 017, 049 | F: optional framing |
| 051 | [Carry incomplete frames across ordered chunks](051-incremental-decoder.md) | 050 | F: optional framing |
| 052 | [Feed ordered file chunks without collecting the whole input](052-streamed-frames.md) | 032, 051 | F: optional framing |
| 053 | [Assemble a known complete batch by sorting offsets](053-batch-fragments.md) | 019, 022, 029, 050 | F: optional framing |
| 054 | [Reject gaps and overlap before joining bytes](054-validate-fragments.md) | 053 | F: optional framing |

### Evidence before structures and composition

| Goal | Learning outcome | Direct prerequisites | Gate |
| --- | --- | --- | --- |
| 055 | [Test whether incremental reordering earns a structure](055-structure-decision.md) | 032, 051, 054 | R: executable decision |
| 056 | [Implement a justified contiguous-prefix buffer](056-resequencing-buffer.md) | 055 | R1: approved proposal |
| 057 | [Compose resequencing with incremental frame decoding](057-compose-framing.md) | 051, 054, 056 | R2: justified composition |

