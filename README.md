# One Language Deep · Elixir

Small, runnable examples for understanding Elixir. Begin with values and expressions, then binding, immutable transformations, the standard library and the BEAM. Each lesson will show what changes when an input changes and why.

[Goal 001](goals/001-values.md) is runnable: `elixir examples/001-values.exs` prints `14` then `20`; `elixir examples/001-values-changed.exs` prints `22` then `28`. Read the [source and explanation](examples/001-values.exs).

[Goal 002](goals/002-bindings.md) is runnable: `elixir examples/002-bindings.exs` prints `3` then `4`; `elixir examples/002-bindings-changed.exs` prints `10` then `11`. Read the [source and explanation](examples/002-bindings.exs).

[Goal 003](goals/003-numbers.md) is runnable: `elixir examples/003-numbers.exs` compares integer and floating-point arithmetic with baseline and changed inputs. Read the [source and explanation](examples/003-numbers.exs).

[Goal 004](goals/004-atoms.md) is runnable: `elixir examples/004-atoms.exs` contrasts atoms and strings, then checks truthiness with baseline and changed inputs. Read the [source and explanation](examples/004-atoms.exs).

[Goal 005](goals/005-tuples.md) is runnable: `elixir examples/005-tuples.exs` shows fixed positions, immutable update and an empty payload. Read the [source and explanation](examples/005-tuples.exs); run the [invalid-index companion](examples/005-tuples-failure.exs) separately with `elixir examples/005-tuples-failure.exs` (expected `ArgumentError` and nonzero exit).

[Goal 006](goals/006-lists.md) is runnable: `elixir examples/006-lists.exs` shows head/tail construction, prepend versus append, the preserved original and empty-list behavior. Read the [source and explanation](examples/006-lists.exs); run the [empty-head companion](examples/006-lists-failure.exs) separately with `elixir examples/006-lists-failure.exs` (expected `ArgumentError` and nonzero exit).

[Goal 007](goals/007-matching.md) is runnable: `elixir examples/007-matching.exs` shows destructuring, repeated variables, pinning and unpinned rebinding. Read the [source and explanation](examples/007-matching.exs); run the [pin mismatch](examples/007-matching-pin-failure.exs) and [shape mismatch](examples/007-matching-shape-failure.exs) separately with `elixir` (each expects `MatchError` and nonzero exit).

[Goal 008](goals/008-maps.md) is runnable: `elixir examples/008-maps.exs` shows named fields, exact key identity, subset matching and the limits of defaulted lookup. Read the [source and explanation](examples/008-maps.exs).

[Goal 009](goals/009-map-fetch.md) is runnable: `elixir examples/009-map-fetch.exs` distinguishes present values, empty and nil payloads, and missing keys with tagged lookup results. Read the [source and explanation](examples/009-map-fetch.exs).

[Goal 010](goals/010-map-put.md) is runnable: `elixir examples/010-map-put.exs` contrasts replacement, insertion and rebinding while preserving earlier map values. Read the [source and explanation](examples/010-map-put.exs).

[Goal 011](goals/011-case.md) is runnable: `elixir examples/011-case.exs` selects found, empty and missing messages from lookup results, preserves present nil, and compares branch-local bindings with a returned case value. Read the [source and explanation](examples/011-case.exs); run the [missing-clause companion](examples/011-case-failure.exs) separately with `elixir examples/011-case-failure.exs` (expected `CaseClauseError` and nonzero exit).

[Goal 012](goals/012-functions.md) is runnable: `elixir examples/012-functions.exs` calls public `add/2` and `add/3` functions with baseline and changed inputs, showing retained caller values. Read the [source and explanation](examples/012-functions.exs); run the [wrong-arity companion](examples/012-functions-failure.exs) separately with `elixir examples/012-functions-failure.exs` (expected `UndefinedFunctionError` and nonzero exit).

[Goal 013](goals/013-clauses.md) is runnable: `elixir examples/013-clauses.exs` compares pattern-dispatched `describe/1` clauses with equivalent `case` branches for empty lists, head/tail shapes and tagged tuples. Read the [source and explanation](examples/013-clauses.exs); run the [unsupported-shape companion](examples/013-clauses-failure.exs) separately with `elixir examples/013-clauses-failure.exs` (expected `FunctionClauseError` and nonzero exit).

[Goal 014](goals/014-guards.md) is runnable: `elixir examples/014-guards.exs` compares guarded quantity validation with an ordinary helper-based body decision. Read the [source and explanation](examples/014-guards.exs); run the [invalid-guard companion](examples/014-guards-invalid.exs) separately with `elixir examples/014-guards-invalid.exs` (expected compilation failure naming the disallowed local helper call and nonzero exit).

[Goal 015](goals/015-closures.md) is runnable: `elixir examples/015-closures.exs` shows retained lexical values, passing a closure to `apply_twice/2`, and named-function capture versus explicit `fn`. Read the [source and explanation](examples/015-closures.exs).

[Goal 016](goals/016-recursion.md) is runnable: `elixir examples/016-recursion.exs` traces a sum toward its zero base case, rejects invalid inputs, and compares positive sums with `Enum.sum/1`. Read the [source and explanation](examples/016-recursion.exs).

[Goal 017](goals/017-list-traversal.md) is runnable: `elixir examples/017-list-traversal.exs` doubles lists with prepend accumulation and one reverse, comparing body recursion and `Enum.map/2` on baseline, empty, singleton and duplicate inputs. Read the [source and explanation](examples/017-list-traversal.exs).

[Goal 018](goals/018-enum-transform.md) is runnable: `elixir examples/018-enum-transform.exs` filters even integers then squares them with explicit intermediate lists, including all-odd, duplicate and inclusive-range cases. Read the [source and explanation](examples/018-enum-transform.exs).

[Goal 019](goals/019-aggregation.md) is runnable: `elixir examples/019-aggregation.exs` traces a combined sum/count reduction, compares its sum with `Enum.sum/1`, and uses `Enum.frequencies/1` for drink counts, including empty inputs. Read the [source and explanation](examples/019-aggregation.exs).

[Goal 020](goals/020-pipelines.md) is runnable: `elixir examples/020-pipelines.exs` compares named intermediates, nested calls and a pipeline for an even-square-sum, yielding 20 for `[1, 2, 3, 4]` and 0 for `[1, 3]`, then demonstrates first-argument insertion with subtraction. Read the [source and explanation](examples/020-pipelines.exs).

[Goal 021](goals/021-repeatable-tests.md) introduces the shared dependency-free Mix project. Read the [summary module](lab/lib/lesson_021.ex), [example](lab/examples/021-repeatable-tests.exs) and [tests](lab/test/021-repeatable-tests_test.exs). From this repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/021-repeatable-tests.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/021-repeatable-tests_test.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test)
```

The example prints `{12, 3}`, `{0, 0}` and `{0, 2}`; tests also require `ArgumentError` for string and float elements. Build output stays outside the checkout. Earlier scripts remain independently runnable.

[Goal 022](goals/022-sets.md) compares list quantities with unordered set membership. Read the [shared-label module](lab/lib/lesson_022.ex), [example](lab/examples/022-sets.exs) and [tests](lab/test/022-sets_test.exs). Replay from this repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/022-sets.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/022-sets_test.exs)
```

[Goal 023](goals/023-keywords.md) compares duplicate keyword options with unique map keys. Read the [limit-check module](lab/lib/lesson_023.ex), [example](lab/examples/023-keywords.exs) and [tests](lab/test/023-keywords_test.exs). Replay from this repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/023-keywords.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/023-keywords_test.exs)
```

[Goal 024](goals/024-structs.md) gives readings a named struct shape while keeping numeric-value/unit validation in an explicit constructor. Read the [record module](lab/lib/lesson_024.ex), [example](lab/examples/024-structs.exs) and [tests](lab/test/024-structs_test.exs). Replay from this repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/024-structs.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/024-structs_test.exs)
```

[Goal 025](goals/025-parse-results.md) distinguishes complete integers, numeric prefixes and absent numbers with explicit result values. Read the [parser and policy](lab/lib/lesson_025.ex), [example](lab/examples/025-parse-results.exs) and [tests](lab/test/025-parse-results_test.exs). Replay from this repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/025-parse-results.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/025-parse-results_test.exs)
```

[Goal 026](goals/026-exceptions.md) contrasts raised conversion failures with parser values and demonstrates a class-specific, lossy rescue. Read the [conversion boundary](lab/lib/lesson_026.ex), [example](lab/examples/026-exceptions.exs) and [tests](lab/test/026-exceptions_test.exs). Replay from this repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/026-exceptions.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/026-exceptions_test.exs)
```

[Goal 027](goals/027-with.md) compares nested `case` with linear `with` composition while preserving distinct quantity failures. Read the [module and explanation](lab/lib/lesson_027.ex), [example](lab/examples/027-with.exs) and [tests](lab/test/027-with_test.exs). Replay from this repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/027-with.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/027-with_test.exs)
```

The example also documents an isolated inline `WithClauseError` probe.

[Goal 028](goals/028-unicode.md) distinguishes UTF-8 bytes, code points and graphemes, with charlists and an invalid-binary counterexample. Read the [counting module](lab/lib/lesson_028.ex), [example and explanation](lab/examples/028-unicode.exs) and [tests](lab/test/028-unicode_test.exs). Replay from this repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/028-unicode.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/028-unicode_test.exs)
```

[Goal 029](goals/029-binary-patterns.md) matches an unsigned 16-bit header, two arbitrary payload bytes and a remainder, comparing big/little endian interpretation and short-input nonmatches. Read the [module and explanation](lab/lib/lesson_029.ex), [example](lab/examples/029-binary-patterns.exs) and [tests](lab/test/029-binary-patterns_test.exs). Replay from this repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/029-binary-patterns.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/029-binary-patterns_test.exs)
```

[Goal 030](goals/030-streams.md) compares eager callbacks with lazy construction, bounded consumption and repeated work. Read the [module](lab/lib/lesson_030.ex), [example and explanation](lab/examples/030-streams.exs) and [tests](lab/test/030-streams_test.exs). Replay from this repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/030-streams.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/030-streams_test.exs)
```

[Goal 031](goals/031-files.md) reads source-relative fixtures as exact bytes, contrasting empty success, ordinary file errors and raised exceptions. Read the [module](lab/lib/lesson_031.ex), [example and explanation](lab/examples/031-files.exs) and [tests](lab/test/031-files_test.exs). Replay from this repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/031-files.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/031-files_test.exs)
(cd .. && elixir -r elixir-lab/lab/lib/lesson_031.ex elixir-lab/lab/examples/031-files.exs)
```

[Goal 032](goals/032-file-streams.md) consumes fixed byte chunks with a bounded prefix or scalar reduction, contrasting CRLF line normalization and deferred file errors. Read the [module and contracts](lab/lib/lesson_032.ex), [example](lab/examples/032-file-streams.exs) and [tests](lab/test/032-file-streams_test.exs). Replay from this repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/032-file-streams.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/032-file-streams_test.exs)
```

[Goal 033](goals/033-first-process.md) contrasts a direct call with a separate BEAM process, explicit result messages and isolated bindings. Read the [module and contracts](lab/lib/lesson_033.ex), [example](lab/examples/033-first-process.exs) and [tests](lab/test/033-first-process_test.exs). Replay from this repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/033-first-process.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/033-first-process_test.exs)
```

[Goal 034](goals/034-mailboxes.md) contrasts selective receive with ordinary-message arrival order, preserving per-sender order and unrelated messages. Read the [module and contracts](lab/lib/lesson_034.ex), [example](lab/examples/034-mailboxes.exs) and [tests](lab/test/034-mailboxes_test.exs). Replay from this repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/034-mailboxes.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/034-mailboxes_test.exs)
```

[Goal 035](goals/035-process-state.md) owns an evolving integer in a tail-recursive receive loop, with independent counters, acknowledged operations and rejected noninteger updates. Read the [module and contracts](lab/lib/lesson_035.ex), [example](lab/examples/035-process-state.exs) and [tests](lab/test/035-process-state_test.exs). Replay from this repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/035-process-state.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/035-process-state_test.exs)
```

[Goal 036](goals/036-request-reply.md) correlates two outstanding echoes with fresh references, selects the second reply first, and retains unrelated traffic. Read the [module and contracts](lab/lib/lesson_036.ex), [example](lab/examples/036-request-reply.exs) and [tests](lab/test/036-request-reply_test.exs). Replay from this repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/036-request-reply.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/036-request-reply_test.exs)
```

[Goal 037](goals/037-timeouts.md) proves that a timed-out wait can follow an already-applied addition, receives its late reply under the original reference, and exposes an unsafe retry's duplicate effect. A fresh run uses a queued-reply barrier for success before the deadline. Read the [controlled server and explanation](lab/lib/lesson_037.ex), [example](lab/examples/037-timeouts.exs) and [tests](lab/test/037-timeouts_test.exs). Replay from this repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/037-timeouts.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/037-timeouts_test.exs)
```

[Goal 038](goals/038-monitors.md) separates application results from normal and abnormal death notifications, then removes a live worker's monitor while an independent witness observes termination. Read the [worker and explanation](lab/lib/lesson_038.ex), [example](lab/examples/038-monitors.exs) and [tests](lab/test/038-monitors_test.exs). Replay from this repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/038-monitors.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/038-monitors_test.exs)
```

[Goal 039](goals/039-links.md) compares linked abnormal propagation, monitored survival, normal linked exit and isolated exit trapping. Read the [module and contracts](lab/lib/lesson_039.ex), [example](lab/examples/039-links.exs) and [tests](lab/test/039-links_test.exs). Replay from this repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/039-links.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/039-links_test.exs)
```

[Goal 040](goals/040-tasks.md) compares direct squares with owned Tasks, a lazy bounded stream and isolated timeout/crash probes. Read the [module and contracts](lab/lib/lesson_040.ex), [example](lab/examples/040-tasks.exs) and [tests](lab/test/040-tasks_test.exs). Replay from this repository root (one intentional Task crash log is expected):

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/040-tasks.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/040-tasks_test.exs)
```

[Goal 041](goals/041-agents.md) uses Agent for a small counter and forces two Task clients to contrast stale read/write updates with atomic increments. Read the [module and explanation](lab/lib/lesson_041.ex), [example](lab/examples/041-agents.exs) and [tests](lab/test/041-agents_test.exs). Replay from this repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/041-agents.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/041-agents_test.exs)
```

[Goal 042](goals/042-genserver.md) implements a bounded reservation protocol with GenServer, validated calls and a deterministic cast-before-processing probe. Read the [module and callback contracts](lab/lib/lesson_042.ex), [example](lab/examples/042-genserver.exs) and [tests](lab/test/042-genserver_test.exs). Replay from this repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/042-genserver.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/042-genserver_test.exs)
```

[Goal 043](goals/043-supervision.md) observes a supervised counter restart with lost state, then exceeds a small restart limit in an isolated tree. Read the [module and ownership notes](lab/lib/lesson_043.ex), [example](lab/examples/043-supervision.exs) and [tests](lab/test/043-supervision_test.exs). Crash/supervisor reports for three intentional child failures and restart-intensity shutdown are expected:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/043-supervision.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/043-supervision_test.exs)
```

[Goal 044](goals/044-backpressure.md) compares a finite Task stream with two cooperative admission credits and a bounded raw-mailbox counterexample. Read the [module and contracts](lab/lib/lesson_044.ex), [example](lab/examples/044-backpressure.exs) and [tests](lab/test/044-backpressure_test.exs):

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/044-backpressure.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/044-backpressure_test.exs)
```

[Goal 047](goals/047-one-frame.md) matches one unsigned-byte length prefix and payload, retaining the exact remainder and reporting incomplete input explicitly. Read the [module and explanation](lab/lib/lesson_047.ex), [example](lab/examples/047-one-frame.exs) and [tests](lab/test/047-one-frame_test.exs):

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/047-one-frame.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/047-one-frame_test.exs)
```

[Goal 048](goals/048-otp-packet.md) compares Goal 047 with OTP's packet decoder, including exact rest bytes, incomplete total-size hints and body-size rejection. Read the [comparison and explanation](lab/lib/lesson_048.ex), [example](lab/examples/048-otp-packet.exs) and [tests](lab/test/048-otp-packet_test.exs):

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/048-otp-packet.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/048-otp-packet_test.exs)
```

[Goal 049](goals/049-two-frames.md) passes the first frame's exact rest to a second OTP decode call, tracing byte consumption and preserving completed payloads on incomplete input. Read the [fixed-count module and explanation](lab/lib/lesson_049.ex), [example](lab/examples/049-two-frames.exs) and [tests](lab/test/049-two-frames_test.exs):

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/049-two-frames.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/049-two-frames_test.exs)
```

[Goal 050](goals/050-frame-recursion.md) recursively collects a variable-size batch through OTP, preserving order, incomplete tails and decoder errors with completed prefixes. Read the [module and explanation](lab/lib/lesson_050.ex), [example](lab/examples/050-frame-recursion.exs) and [tests](lab/test/050-frame-recursion_test.exs):

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/050-frame-recursion.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/050-frame-recursion_test.exs)
```

[Goal 051](goals/051-incremental-decoder.md) carries only incomplete suffixes across ordered chunks with pure `new`, `feed` and `finish` operations. Read the [state contracts and costs](lab/lib/lesson_051.ex), [example and hand trace](lab/examples/051-incremental-decoder.exs) and [tests](lab/test/051-incremental-decoder_test.exs):

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/051-incremental-decoder.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/051-incremental-decoder_test.exs)
```

[Goal 052](goals/052-streamed-frames.md) feeds ordered file chunks into Goal 051 while retaining scalar counts, with distinct EOF, truncated and two-payload partial results. Read the [consumer contracts and memory limits](lab/lib/lesson_052.ex), [example](lab/examples/052-streamed-frames.exs) and [tests](lab/test/052-streamed-frames_test.exs):

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/052-streamed-frames.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/052-streamed-frames_test.exs)
```

[Goal 053](goals/053-batch-fragments.md) sorts and joins a known-valid complete batch by byte offset, with an unchecked coverage precondition and a gap counterexample. Read the [module and contract](lab/lib/lesson_053.ex), [example](lab/examples/053-batch-fragments.exs) and [tests](lab/test/053-batch-fragments_test.exs):

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/053-batch-fragments.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/053-batch-fragments_test.exs)
```

[Goal 054](goals/054-validate-fragments.md) validates complete byte coverage and a declared total before joining, with strict gap, duplicate and overlap rejection. Read the [validator and error contract](lab/lib/lesson_054.ex), [example](lab/examples/054-validate-fragments.exs) and [tests](lab/test/054-validate-fragments_test.exs):

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/054-validate-fragments.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/054-validate-fragments_test.exs)
```

[Goal 055](goals/055-structure-decision.md) compares waiting for a complete batch with ordinary list sorting and early prefix release. Read the [trace contract and native-collection decision](lab/lib/lesson_055.ex), [example](lab/examples/055-structure-decision.exs) and [tests](lab/test/055-structure-decision_test.exs). The standard solution wins; no custom buffer is justified by this trace.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/055-structure-decision.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/055-structure-decision_test.exs)
```

Follow the [ordered inventory and prerequisites](goals/README.md). Goals 045–046 remain deferred under separate conditional gates; Goals 056–057 remain locked authored scope.

Reference environment: Elixir 1.19.5 / Erlang/OTP 28.3.2 (ERTS 16.2.1).

[Learning goals](goals/) · [Repository map](.context/README.md)
