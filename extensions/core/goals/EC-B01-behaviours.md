# EC-B01 · Module-selected behaviour implementations

**Phase:** B — dispatch, access and collections. **Status:** proposed for review; unimplemented.

**Observable outcome:** Select two callback implementations explicitly by module and distinguish a missing-callback warning from a later failed invocation.

**Direct prerequisites:** [EC-A04](EC-A04-declared-types.md), [O027](../../../goals/027-with.md).

## Central question and sufficient foundations

Who chooses an implementation of a behaviour? EC-A04 establishes declared contracts versus runtime policy; O027 supplies tagged success/failure composition. The module choice is an explicit function argument, not a plugin discovery mechanism.

## Mechanism, baseline and controlled variation

Language/compiler: a module declaring `@callback convert(integer()) :: integer()` defines a behaviour contract. `@behaviour` asks the compiler to check callbacks; `@impl true` documents implementations. No behaviour dispatch is inserted automatically.

Baseline: `ElixirCore.B01.Convert` declares only convert/1. `Double` implements n * 2; `Increment` implements n + 1, both with integer guards. A tiny `run(module, n)` calls `module.convert(n)`. Input 3 yields 6 when Double is selected and 4 when Increment is selected; changing only the module changes the operation. An ordinary function argument (`fn n -> n * 2 end`) gives the same first result without a behaviour.

Variation: an isolated Missing module declares the behaviour but omits convert/1, keeping an unrelated marker/0. Compiling it emits a missing-callback warning and can still exit 0 with ordinary warning settings. A separate invocation of its absent callback through `apply/3` raises UndefinedFunctionError and exits nonzero. Separate compile-only and invoke scripts; don't promote the warning to an error or claim that the compiler checked result values.

## Future layout and commands

Use `lab/lib/ec_b01.ex`, `lab/examples/ec_b01.exs`, `lab/test/ec_b01_test.exs`. Self-contained warning cases are `fixtures/ec_b01/missing-callback.exs` and `fixtures/ec_b01/invoke-missing.exs`, each defining a separate local behaviour and incomplete module before the optional call. Future commands: `elixir extensions/core/fixtures/ec_b01/missing-callback.exs` and `elixir extensions/core/fixtures/ec_b01/invoke-missing.exs`. Keep both outside normal lib/test discovery.

From the standalone repository root, after separate implementation authorization:

```sh
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=dev mix run --no-start examples/ec_b01.exs)
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=test mix test --no-start test/ec_b01_test.exs)
```

Use only the dependency-free extension project, app `:elixir_core`, namespace `ElixirCore`. These are future paths/commands; none were executed during specification authoring. Original prerequisites supply concepts, not imported source. `--no-start` suppresses target application startup, not compilation/configuration.

## Independent verification and cleanup

Verify module selection with the same 3 input, direct module calls and function alternative. Capture compile-only stderr/status and actual invocation error independently. Inspect `behaviour_info(:callbacks)` for convert/1; a warning is not runtime rejection. End both fixture VMs so their missing definitions do not leak. No code loading, app environment or registries.

Normal replay and focused tests exit 0; isolated unrescued negative scripts exit nonzero. Capture stdout/stderr separately and inspect assertions independently of printed examples. Diagnostics are matched by category, not complete text or stack trace.

## Ordinary alternative, scope ceiling and stop

A passed function is simpler for one anonymous operation; a behaviour is useful for a named module contract. Ceiling: one callback, two implementations, one selector and one deliberately incomplete module. No plugin loader, inferred implementation discovery or object hierarchy. Stop when selection, warning and invocation failure have distinct evidence.

## Versioned evidence and remaining uncertainty

Reference: Elixir 1.19.5 / OTP 28.3.2. Contracts are grounded in the matching documentation and source; example observations remain predictions for later implementation. No exact warning text, timing, internal AST metadata or cross-version compatibility is promised. No unresolved semantic contradiction was found for these fixed cases; execution is still unverified.

- [behaviours, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/typespecs.html#behaviours)
- [behaviour checking, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Module.html#module-behaviour)
- [Pinned Elixir source](https://github.com/elixir-lang/elixir/tree/v1.19.5/lib/elixir)

[Goal inventory](README.md) · [Extension entry](../README.md)
