# EC-A07 · Macro expansion and hygiene

**Phase:** A — compilation and contracts. **Status:** proposed for review; unimplemented.

**Observable outcome:** Inspect a minimal macro expansion, count one runtime operand evaluation and prove its temporary binding does not capture the caller variable.

**Direct prerequisites:** [EC-A02](EC-A02-imports-and-required-macros.md), [EC-A06](EC-A06-quoted-code.md).

## Central question and sufficient foundations

What can expansion teach that an ordinary function cannot? EC-A02 supplies required macro availability; EC-A06 supplies AST construction. These jointly suffice for a caller-side rewrite and its runtime effect.

## Mechanism, baseline and controlled variation

Pre-authoring gate: an ordinary function or closure is sufficient for squaring a number. This macro is justified only as an experiment in caller AST expansion and hygiene. Acceptance requires both AST/compilation evidence and runtime counts; a square result alone does not justify it.

Define one primary `defmacro square_once(expr)` that returns quoted code binding a hygienic temporary `value = unquote(expr)` then multiplying value by itself. The macro module must be compiled before its requiring caller. In the caller environment, inspect `Macro.expand_once(quote(do: ElixirCore.A07.square_once(marked())), __ENV__)`. Require an environment that actually requires the macro. Structural evidence: the input expression appears once in a binding, then the temporary is read twice; expansion returns syntax and must not invoke marked/0. `Macro.expand/2` repeatedly expands the root, not every nested node.

Baseline: caller binds value = :caller, invokes macro with a marker function printing `operand` and returning 3; result is 9, exactly one marker appears, caller value remains :caller. Function alternative `square(n) = n * n` and a closure alternative give 9 with one marker too; the distinction is inspectable code generation, not arithmetic superiority.

Variation: isolated `fixtures/ec_a07/duplicate.exs` defines a separately named bad macro returning `unquote(expr) * unquote(expr)`. Compile the macro before a separate caller module in the script. Same input gives 9 with two operand markers. This is a successful process exposing a semantic defect, not a compiler-negative script. No `var!` escape or unbounded generation.

## Future layout and commands

Use `lab/lib/ec_a07.ex` for the primary macro and ordinary alternative; `lab/examples/ec_a07.exs` and `lab/test/ec_a07_test.exs` require it. Run the duplicate probe with `elixir extensions/core/fixtures/ec_a07/duplicate.exs` independently. Do not define and require a module in the same top-level compilation context; put the use site inside a later caller module.

From the standalone repository root, after separate implementation authorization:

```sh
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=dev mix run --no-start examples/ec_a07.exs)
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=test mix test --no-start test/ec_a07_test.exs)
```

These commands are proposals, not Stage B execution receipts. Use the extension project only, app `:elixir_core`, `deps: []`, namespace `ElixirCore`; no original source imports. No application callback is needed here.

## Independent verification and cleanup

Capture expansion and runtime separately; assert no operand output during expansion, one versus two operand effects at runtime, same numeric result and unchanged caller binding. Check expanded structure while ignoring counters/metadata/generated names. Fresh subprocess isolates the bad macro. No global compiler configuration or original module modification.

Passing replay/tests exit 0; uncaught intentional failures exit nonzero. Capture stdout and stderr separately; incidental compile progress is not lesson output. Inspect assertions independently of example printouts. End each isolated VM; remove only future test-owned temporary resources.

## Ordinary alternative, scope ceiling and stop

Use a function for ordinary computation and a closure to defer it. This macro's ceiling is a single binding and expression, plus one isolated negative version. No DSL, reusable macro framework, compiler plug-in or claim that macros are faster. Stop when AST rewrite, evaluation count and hygiene each have independent evidence.

## Versioned evidence and remaining uncertainty

Target: Elixir 1.19.5 / OTP 28.3.2. The language/library contracts above were checked against matching documentation/source; proposed example outcomes are source-derived and still require future implementation verification. Exact compiler prose, line numbers, AST metadata and incremental-build logs are intentionally unspecified. No analyzer diagnostic or cross-version guarantee is asserted.

- [macro definition, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Kernel.html#defmacro/2)
- [variable hygiene, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Kernel.SpecialForms.html#quote/2-hygiene-in-variables)
- [expansion, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Macro.html#expand_once/2)
- [Pinned Elixir source](https://github.com/elixir-lang/elixir/tree/v1.19.5/lib/elixir)

[Goal inventory](README.md) · [Extension entry](../README.md)
