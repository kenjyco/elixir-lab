# Core goal specifications

[Extension entry](../README.md) · [Original goal catalog](../../../goals/README.md) · [Original teaching chapters](../../../lessons/README.md)

All 19 files form the accepted curriculum; implementation is pending. Individual specification status lines preserve their Stage B review wording and are not runtime completion receipts. Phase A concerns compilation/contracts (8); B dispatch/access/collections (6); C application ownership (5). Direct edges below are exact; prerequisites apply transitively. Reading order does not add dependencies. O goals are conceptual, never source imports.

| ID | Observable focus | Direct prerequisites |
| --- | --- | --- |
| [EC-A01](EC-A01-lexical-module-names.md) | Lexical module names | [O012](../../../goals/012-functions.md), [O021](../../../goals/021-repeatable-tests.md) |
| [EC-A02](EC-A02-imports-and-required-macros.md) | Imports and required macros | [EC-A01](EC-A01-lexical-module-names.md), [O015](../../../goals/015-closures.md) |
| [EC-A03](EC-A03-module-evaluation-and-attributes.md) | Module evaluation and attribute snapshots | [EC-A01](EC-A01-lexical-module-names.md) |
| [EC-A04](EC-A04-declared-types.md) | Declared types and runtime enforcement | [EC-A03](EC-A03-module-evaluation-and-attributes.md), [O024](../../../goals/024-structs.md), [O025](../../../goals/025-parse-results.md), [O026](../../../goals/026-exceptions.md) |
| [EC-A05](EC-A05-opaque-types.md) | Opaque types and representation boundaries | [EC-A04](EC-A04-declared-types.md) |
| [EC-A06](EC-A06-quoted-code.md) | Quoted code as data | [EC-A03](EC-A03-module-evaluation-and-attributes.md), [O007](../../../goals/007-matching.md), [O015](../../../goals/015-closures.md) |
| [EC-A07](EC-A07-macro-expansion-and-hygiene.md) | Macro expansion and hygiene | [EC-A02](EC-A02-imports-and-required-macros.md), [EC-A06](EC-A06-quoted-code.md) |
| [EC-A08](EC-A08-use-hooks.md) | use invokes a compile-time hook | [EC-A07](EC-A07-macro-expansion-and-hygiene.md) |
| [EC-B01](EC-B01-behaviours.md) | Module-selected behaviour implementations | [EC-A04](EC-A04-declared-types.md), [O027](../../../goals/027-with.md) |
| [EC-B02](EC-B02-protocol-dispatch.md) | Protocol dispatch by data type | [EC-A01](EC-A01-lexical-module-names.md), [O024](../../../goals/024-structs.md), [O026](../../../goals/026-exceptions.md) |
| [EC-B03](EC-B03-nested-access.md) | Nested access and immutable updates | [O009](../../../goals/009-map-fetch.md), [O010](../../../goals/010-map-put.md), [O024](../../../goals/024-structs.md), [O026](../../../goals/026-exceptions.md) |
| [EC-B04](EC-B04-struct-access.md) | Explicit Access support for a struct | [EC-B01](EC-B01-behaviours.md), [EC-B03](EC-B03-nested-access.md) |
| [EC-B05](EC-B05-comprehensions.md) | Comprehension traversal and filtering | [O007](../../../goals/007-matching.md), [O014](../../../goals/014-guards.md), [O018](../../../goals/018-enum-transform.md), [O021](../../../goals/021-repeatable-tests.md) |
| [EC-B06](EC-B06-enumeration-and-collection.md) | Enumeration and destination construction | [EC-B02](EC-B02-protocol-dispatch.md), [EC-B05](EC-B05-comprehensions.md), [O022](../../../goals/022-sets.md), [O030](../../../goals/030-streams.md) |
| [EC-C01](EC-C01-application-supervision.md) | Application-owned supervision | [EC-A03](EC-A03-module-evaluation-and-attributes.md), [EC-B01](EC-B01-behaviours.md), [O043](../../../goals/043-supervision.md) |
| [EC-C02](EC-C02-configuration-timing.md) | Configuration timing and visibility | [EC-C01](EC-C01-application-supervision.md) |
| [EC-C03](EC-C03-registration.md) | Registration and name reuse | [EC-C01](EC-C01-application-supervision.md) |
| [EC-C04](EC-C04-dynamic-children.md) | Dynamic child ownership | [EC-C01](EC-C01-application-supervision.md) |
| [EC-C05](EC-C05-replacement-and-availability.md) | Replacement, lost specifications and availability | [EC-C03](EC-C03-registration.md), [EC-C04](EC-C04-dynamic-children.md) |

## Future execution and acceptance

Work from the standalone repository root. Only the extension project will be used. All per-goal `lab/lib`, `lab/test` and `lab/examples` paths are relative to `extensions/core/`; those files do not exist in this documentation proposal. Compiler-negative files remain in `extensions/core/fixtures/`, outside normal compilation and test discovery. Do not automatically require every fixture.

After separate implementation authorization, compare each baseline and changed case by values, exception categories and exit status, with stdout/stderr captured separately. Passing replays normally exit 0; uncaught negative scripts exit nonzero. Compiler messages, source line numbers, timestamps, PID rendering and AST metadata are not golden output. Inspect AST structure and caller environment rather than formatted strings. Capture expected warning categories without promoting all warnings to errors in warning demonstrations.

Use fresh OS processes for negative compilation, consolidation and configuration cases. A/B focused tests use `--no-start`. C tests use `async: false`, start the target application explicitly with temporary restart type, and stop it in `after`/cleanup. Merely starting a supervisor under ExUnit is not application ownership evidence. Every process wait has a finite failure deadline; use monitors, fresh references, acknowledgements and bounded readiness polling, not sleeps to assert an interleaving. Public APIs whose internal wait is infinite require a scenario watchdog in the owned replay VM; on its finite deadline it halts that VM with failure status. Port closure alone is not evidence of OS-process cleanup. Never stop shared OTP dependencies or purge unrelated modules.

A future focused test command does not replace independent replay. A future extension-wide check is `(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=test mix test --no-start)` after the relevant implementations exist; it must preserve serial lifecycle ownership and the deliberate-negative exclusions. It is not authorized during specification authoring. Never run the original suite to claim these new contracts passed.

Source references are pinned to Elixir/Mix 1.19.5 or OTP-28.3.2 source. Public OTP 28 documentation may include later patch revisions; the exact source tag governs consequential predictions. Source-derived predictions still need implementation verification. Each goal states remaining observational uncertainty. No Dialyzer installation or analyzer diagnostic is an acceptance prerequisite.

Stop a future goal at its demonstrated contract; no framework, generic harness, unbounded input, performance claim or automatic progression is earned by its number. No elective or conditional original goal is implicitly selected.
