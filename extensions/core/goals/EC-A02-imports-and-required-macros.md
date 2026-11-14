# EC-A02 · Imports and required macros

**Phase:** A — compilation and contracts. **Status:** proposed for review; unimplemented.

**Observable outcome:** Distinguish importing a function name from requiring a macro, using one success and two isolated compilation boundaries.

**Direct prerequisites:** [EC-A01](EC-A01-lexical-module-names.md), [O015](../../../goals/015-closures.md).

## Central question and sufficient foundations

What changes at the call site when a function is imported or a macro is required? EC-A01 establishes lexical module resolution; O015 supplies function values and lexical scope. Its transitive foundations supply guards; this goal explains the standard macro at the call site without implementing one.

## Mechanism, baseline and controlled variation

Language/compiler: imports are lexical and may select name/arity; require makes a module's macros available for expansion. Qualified ordinary functions need no require. `import` also requires the imported module. Ambiguous imports become errors when an ambiguous call is used, not merely when both imports are declared.

Baseline: `Enum.reverse([1, 2])` and, in a separate function scope, `import Enum, only: [reverse: 1]` followed by `reverse([1, 2])` both return `[2, 1]`. In another module require Integer and define `classify(n) when Integer.is_even(n), do: :even`, with fallback `:other`. Inputs 4 and 3 yield `:even` and `:other`. Explain that is_even is a guard macro, not a runtime callback.

Negative matrix:

| Changed factor | Isolated source | Prediction |
| --- | --- | --- |
| Delete only `require Integer` from the guarded definition | `fixtures/ec_a02/missing-require.exs` | Compilation rejected for an unexpanded remote macro call in guard context; nonzero status. No exact wording promised. |
| Import `Enum.reverse/1` and `String.reverse/1`, then call `reverse([1, 2])` | `fixtures/ec_a02/ambiguous-import.exs` | Ambiguous imported call rejected during compilation; nonzero status. |
| Keep both imports but qualify the call | positive replay scope | `[2, 1]`; ambiguity belongs to unqualified use. |

The missing-require prediction is specifically a guard compilation case; unrequired remote calls in other contexts can have different warning/runtime behavior.

## Future layout and commands

Use `lab/lib/ec_a02.ex`, `lab/examples/ec_a02.exs`, `lab/test/ec_a02_test.exs`. Each negative file is self-contained and stays outside `lib/`; run it separately with `elixir extensions/core/fixtures/ec_a02/missing-require.exs` or `elixir extensions/core/fixtures/ec_a02/ambiguous-import.exs`. Never include them via a wildcard require.

From the standalone repository root, after separate implementation authorization:

```sh
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=dev mix run --no-start examples/ec_a02.exs)
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=test mix test --no-start test/ec_a02_test.exs)
```

These commands are proposals, not Stage B execution receipts. Use the extension project only, app `:elixir_core`, `deps: []`, namespace `ElixirCore`; no original source imports. No application callback is needed here.

## Independent verification and cleanup

Compare the qualified/imported results, both classifier outcomes, and the qualified ambiguity control. Capture negative stderr and status independently; require the diagnostic category and referenced name/arity, not exact prose or stack frames. Fresh VMs isolate lexical compilation and modules. No global compiler option changes or dependencies.

Passing replay/tests exit 0; uncaught intentional failures exit nonzero. Capture stdout and stderr separately; incidental compile progress is not lesson output. Inspect assertions independently of example printouts. End each isolated VM; remove only future test-owned temporary resources.

## Ordinary alternative, scope ceiling and stop

Prefer qualified functions or selective imports for readability; use a function/closure for ordinary runtime computation. Requiring this existing guard macro exposes compile-time availability without a custom macro. No Kernel replacement, broad helper library or automatic imports. Stop after these three distinctions have independent evidence.

## Versioned evidence and remaining uncertainty

Target: Elixir 1.19.5 / OTP 28.3.2. The language/library contracts above were checked against matching documentation/source; proposed example outcomes are source-derived and still require future implementation verification. Exact compiler prose, line numbers, AST metadata and incremental-build logs are intentionally unspecified. No analyzer diagnostic or cross-version guarantee is asserted.

- [directives, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Kernel.SpecialForms.html#import/2)
- [require, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Kernel.SpecialForms.html#require/2)
- [Integer guard macro, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Integer.html#is_even/1)
- [Pinned Elixir source](https://github.com/elixir-lang/elixir/tree/v1.19.5/lib/elixir)

[Goal inventory](README.md) · [Extension entry](../README.md)
