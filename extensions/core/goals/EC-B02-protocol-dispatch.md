# EC-B02 · Protocol dispatch by data type

**Phase:** B — dispatch, access and collections. **Status:** proposed for review; unimplemented.

**Observable outcome:** Dispatch one protocol operation by value type and expose the unsupported-type and late-implementation boundaries.

**Direct prerequisites:** [EC-A01](EC-A01-lexical-module-names.md), [O024](../../../goals/024-structs.md), [O026](../../../goals/026-exceptions.md).

## Central question and sufficient foundations

How does protocol dispatch differ from choosing a module? EC-A01 supplies lexical names and Mix foundations; O024 supplies a named struct; O026 supplies exception assertions. B01 is not a prerequisite: explain the module-versus-value contrast locally.

## Mechanism, baseline and controlled variation

Language/compiler/library: define `ElixirCore.B02.Label` with one `label(value)` operation, no fallback to Any. Implement it for Integer returning `:integer`, and one `ElixirCore.B02.Reading` struct returning `:reading`. Put protocol, struct and both implementations in lib so Mix sees them before consolidation. Protocol dispatch uses the first argument's type; a struct has its own dispatch identity rather than automatically using a Map implementation.

Baseline: 3 returns :integer; `%Reading{value: 3}` returns :reading. `Label.impl_for/1` returns the corresponding implementation module. `Label.impl_for("3")` returns nil and `Label.label("3")` raises Protocol.UndefinedError. Changed numeric value 4 still selects Integer; the selector is type, not value.

Consolidation subcases:

| Boundary | Planned evidence |
| --- | --- |
| Normal compiled implementations | Both baseline implementations work in a fresh `mix run`; record `Protocol.consolidated?(Label)` as true under default consolidation. |
| Late Atom implementation in a consolidated VM | Fixture first verifies consolidation, then defines Atom impl at runtime. Warning identifies already-consolidated protocol; `impl_for(:sample)` remains nil and label raises Protocol.UndefinedError. |
| Fresh unconsolidated script control | A separate script defines a uniquely named protocol, Integer impl and then Atom impl, with no Mix consolidation; `Protocol.consolidated?` false and Atom dispatch returns :atom. |

Do not change project consolidation globally to hide the negative. A compiler warning plus the unchanged dispatch proves the boundary; module existence alone is insufficient.

## Future layout and commands

Use `lab/lib/ec_b02.ex`, `lab/examples/ec_b02.exs`, `lab/test/ec_b02_test.exs`. Consolidated fixture: `fixtures/ec_b02/late-impl.exs`, invoked from repository root as `(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=dev mix run --no-start ../fixtures/ec_b02/late-impl.exs)`. Unconsolidated control: `elixir extensions/core/fixtures/ec_b02/unconsolidated.exs`. Each fixture exits 0 after narrowly asserting its expected outcomes; no late impl enters lib.

From the standalone repository root, after separate implementation authorization:

```sh
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=dev mix run --no-start examples/ec_b02.exs)
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=test mix test --no-start test/ec_b02_test.exs)
```

Use only the dependency-free extension project, app `:elixir_core`, namespace `ElixirCore`. These are future paths/commands; none were executed during specification authoring. Original prerequisites supply concepts, not imported source. `--no-start` suppresses target application startup, not compilation/configuration.

## Independent verification and cleanup

Assert implementation module identity, result atoms, nil lookup and exception class independently. Fail the late fixture if its initial consolidated precondition is false. Use a fresh OS process for each case; no code purge/reload tricks, IEx leftovers or test-defined baseline implementations. Capture warning text by category only.

Normal replay and focused tests exit 0; isolated unrescued negative scripts exit nonzero. Capture stdout/stderr separately and inspect assertions independently of printed examples. Diagnostics are matched by category, not complete text or stack trace.

## Ordinary alternative, scope ceiling and stop

Ordinary clauses or explicit module selection are simpler for a closed operation. This custom protocol earns only the data-type dispatch demonstration; two implementations are enough. No deriving, fallback-to-Any policy, custom Enumerable, collection framework or performance claims. Stop at both supported types, unsupported type and isolated consolidation contrast.

## Versioned evidence and remaining uncertainty

Reference: Elixir 1.19.5 / OTP 28.3.2. Contracts are grounded in the matching documentation and source; example observations remain predictions for later implementation. No exact warning text, timing, internal AST metadata or cross-version compatibility is promised. No unresolved semantic contradiction was found for these fixed cases; execution is still unverified.

- [protocol dispatch and consolidation, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Protocol.html)
- [protocol definition, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Kernel.html#defprotocol/2)
- [implementation, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Kernel.html#defimpl/3)
- [Pinned Elixir source](https://github.com/elixir-lang/elixir/tree/v1.19.5/lib/elixir)

[Goal inventory](README.md) · [Extension entry](../README.md)
