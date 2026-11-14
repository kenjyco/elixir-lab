# EC-A08 · use invokes a compile-time hook

**Phase:** A — compilation and contracts. **Status:** proposed for review; unimplemented.

**Observable outcome:** Show that use expands a __using__/1 hook into caller code and that incompatible caller definitions still fail compilation.

**Direct prerequisites:** [EC-A07](EC-A07-macro-expansion-and-hygiene.md).

## Central question and sufficient foundations

What definition appears because of use, and what happens without it? EC-A07 supplies minimal macros, expansion environments and compilation ordering; nothing about inheritance is required.

## Mechanism, baseline and controlled variation

Language/compiler: `use Module, opts` requires Module and invokes its `__using__/1` macro with opts. Returned quoted code is inserted into the caller; use does not instantiate a parent class or create inherited runtime state.

Define `ElixirCore.A08.Hook.__using__/1` accepting only the fixed empty option list and returning exactly `def tag(), do: :from_hook`. A With module uses it; a Without module has no use and a small independent marker/0 to remain nonempty. Baseline: With.tag returns :from_hook; `function_exported?(With, :tag, 0)` is true after loading With; the same check on loaded Without is false. Invoking Without.tag via apply raises UndefinedFunctionError. Compare With to a module with the same handwritten tag/0.

Inspect one expansion step of use in a requiring caller environment to see require plus the hook call; inspect the hook's emitted AST separately to see the public definition. Do not mistake one root expansion for fully compiled caller code.

Controlled collision: `fixtures/ec_a08/collision.exs` defines its own hook and a later caller with `use Hook` followed by `defp tag(), do: :local`. Mixing def and defp for the same name/arity is a compile-time kind conflict: nonzero exit and diagnostic identifying tag/0. This deliberately avoids predicting what two ordinary public clauses would do. No defoverridable is used.

## Future layout and commands

Use `lab/lib/ec_a08.ex` for Hook and the positive callers, `lab/examples/ec_a08.exs`, `lab/test/ec_a08_test.exs`. Keep the conflicting caller only in its self-contained fixture; run `elixir extensions/core/fixtures/ec_a08/collision.exs`. Separate macro definition from its caller compilation context.

From the standalone repository root, after separate implementation authorization:

```sh
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=dev mix run --no-start examples/ec_a08.exs)
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=test mix test --no-start test/ec_a08_test.exs)
```

These commands are proposals, not Stage B execution receipts. Use the extension project only, app `:elixir_core`, `deps: []`, namespace `ElixirCore`; no original source imports. No application callback is needed here.

## Independent verification and cleanup

Check actual exported function presence after `Code.ensure_loaded!/1`, the returned atom, the missing-function exception and the independent compile conflict. Inspect expansion by structure. Capture compiler category rather than exact formatting. Fresh fixture VM prevents stale definitions; no inherited compiler options or modules.

Passing replay/tests exit 0; uncaught intentional failures exit nonzero. Capture stdout and stderr separately; incidental compile progress is not lesson output. Inspect assertions independently of example printouts. End each isolated VM; remove only future test-owned temporary resources.

## Ordinary alternative, scope ceiling and stop

Write the definition directly or call a module function when that is clearer. The hook only demonstrates how standard uses such as GenServer and ExUnit add code; it supplies no object hierarchy. Ceiling: one emitted public definition, one with/without comparison, one collision. Stop after all three contracts are independently verified.

## Versioned evidence and remaining uncertainty

Target: Elixir 1.19.5 / OTP 28.3.2. The language/library contracts above were checked against matching documentation/source; proposed example outcomes are source-derived and still require future implementation verification. Exact compiler prose, line numbers, AST metadata and incremental-build logs are intentionally unspecified. No analyzer diagnostic or cross-version guarantee is asserted.

- [use, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Kernel.html#use/2)
- [definitions, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Kernel.html#def/2)
- [expansion, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Macro.html#expand_once/2)
- [Pinned Elixir source](https://github.com/elixir-lang/elixir/tree/v1.19.5/lib/elixir)

[Goal inventory](README.md) · [Extension entry](../README.md)
