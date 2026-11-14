# EC-A01 · Lexical module names

**Phase:** A — compilation and contracts. **Status:** proposed for review; unimplemented.

**Observable outcome:** Explain lexical name resolution by making two scoped aliases call two existing modules without creating another module.

**Direct prerequisites:** [O012](../../../goals/012-functions.md), [O021](../../../goals/021-repeatable-tests.md).

## Central question and sufficient foundations

Can a short name mean different modules in two functions? O012 supplies module/function identity; O021 supplies the dependency-free project and assertions, including the earlier function/collection foundations. No macro prerequisite is needed.

## Mechanism, baseline and controlled variation

Language/compiler: `alias/2` resolves module names in lexical scope. It neither defines a module nor renames a runtime module. A fully qualified `Elixir.ElixirCore.A01.Left` atom remains that module regardless of a local alias. Use explicit `as: Choice` inside each function; no nested `defmodule` shorthand in this case.

Baseline design: `ElixirCore.A01.Left.value/0` returns `:left`; `Right.value/0` returns `:right`. `Reader.left/0` locally aliases Left as Choice; `Reader.right/0` locally aliases Right as Choice; each calls `Choice.value/0`. A third reader uses fully qualified Left. Return/print `{:left, :right, :left}`. These are the only two target modules; `Choice` is just a spelling in source.

Variation: in an isolated `fixtures/ec_a01/alias-removed.exs`, define its own uniquely named Left and Reader, remove only Reader's alias, and call `Choice.value/0`. No real `Elixir.Choice` is provided. The compiler may warn about an unavailable call; invocation raises `UndefinedFunctionError` and the fresh script exits nonzero. A second positive variant moves the alias into one function only; the fully qualified call in the other scope still returns `:left`. Do not infer that every unresolved remote call is a compilation error.

## Future layout and commands

Keep the two modules and Reader in `lab/lib/ec_a01.ex`, assertions in `lab/test/ec_a01_test.exs`, and replay in `lab/examples/ec_a01.exs`. Future A01 may introduce only the minimum dependency-free extension project/test helper and local ignore rules. No application callback yet. The negative script is independently runnable with `elixir extensions/core/fixtures/ec_a01/alias-removed.exs` from repository root.

From the standalone repository root, after separate implementation authorization:

```sh
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=dev mix run --no-start examples/ec_a01.exs)
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=test mix test --no-start test/ec_a01_test.exs)
```

These commands are proposals, not Stage B execution receipts. Use the extension project only, app `:elixir_core`, `deps: []`, namespace `ElixirCore`; no original source imports. No application callback is needed here.

## Independent verification and cleanup

Assert exact returned atoms, both local scopes, and the fully qualified control. Inspect definitions to prove no Choice module was generated; failure of one call alone is not proof of module creation semantics. Replay the missing-alias case in a new VM so a previously loaded Choice cannot rescue it. No process or environment cleanup is needed beyond ending that VM.

Passing replay/tests exit 0; uncaught intentional failures exit nonzero. Capture stdout and stderr separately; incidental compile progress is not lesson output. Inspect assertions independently of example printouts. End each isolated VM; remove only future test-owned temporary resources.

## Ordinary alternative, scope ceiling and stop

Ordinary alternative: fully qualified calls are clearest when names are few. Two local aliases are the complete educational mechanism; no namespace registry, nested module hierarchy, dynamic module generation or source imports from O012. Stop when both scopes, the qualified control and the isolated missing-alias failure are independently verified.

## Versioned evidence and remaining uncertainty

Target: Elixir 1.19.5 / OTP 28.3.2. The language/library contracts above were checked against matching documentation/source; proposed example outcomes are source-derived and still require future implementation verification. Exact compiler prose, line numbers, AST metadata and incremental-build logs are intentionally unspecified. No analyzer diagnostic or cross-version guarantee is asserted.

- [Kernel.SpecialForms alias, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Kernel.SpecialForms.html#alias/2)
- [Pinned Elixir source](https://github.com/elixir-lang/elixir/tree/v1.19.5/lib/elixir)

[Goal inventory](README.md) · [Extension entry](../README.md)
