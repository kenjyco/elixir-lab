# EC-A05 · Opaque types and representation boundaries

**Phase:** A — compilation and contracts. **Status:** proposed for review; unimplemented.

**Observable outcome:** Use an opaque value through a constructor/reader and demonstrate that its representation is still accessible and forgeable at runtime.

**Direct prerequisites:** [EC-A04](EC-A04-declared-types.md).

## Central question and sufficient foundations

What boundary does @opaque express if callers can inspect the value? EC-A04 supplies named types, specifications and the distinction between annotations and checks.

## Mechanism, baseline and controlled variation

Language/tooling: `@opaque t :: {:count, non_neg_integer()}` exposes a named type while asking external code/analysis to respect its representation boundary. It does not encrypt, hide, seal or authenticate values. Analyzer behavior is out of scope and no analyzer rejection is predicted.

Define constructor `new(n)` with a nonnegative integer guard and reader `value({:count, n})` returning n; use `@spec new(term()) :: t() | {:error, :invalid_count}` and `@spec value(t()) :: non_neg_integer()`. The constructor's fallback returns `{:error, :invalid_count}`. Reader deliberately checks only tuple shape, not the count invariant.

Baseline: `new(3)` returns `{:count, 3}` and reader returns 3. Show direct tuple pattern extraction returns the same 3. Variation: externally forge `{:count, -1}` and pass it through a runtime call to reader; it returns -1, while `new(-1)` rejects. This breaks the advertised opaque contract at the caller boundary but is executable because the reader's clauses allow it. An invalid tuple shape raises `FunctionClauseError`; that failure is caused by the pattern, not @opaque.

Use `:beam_lib.chunks(:code.which(ElixirCore.A05), [:abstract_code])` with debug information and inspect the `:opaque` attribute for t, ignoring line metadata. This documented OTP API avoids relying on the undocumented Code.Typespec module. Neither metadata availability nor the word opaque proves runtime secrecy.

## Future layout and commands

Use `lab/lib/ec_a05.ex`, `lab/examples/ec_a05.exs`, `lab/test/ec_a05_test.exs`. Keep the forged runtime call in the explicit counterexample section. No Dialyzer dependency, PLT, external analysis fixture or hidden source loading.

From the standalone repository root, after separate implementation authorization:

```sh
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=dev mix run --no-start examples/ec_a05.exs)
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=test mix test --no-start test/ec_a05_test.exs)
```

These commands are proposals, not Stage B execution receipts. Use the extension project only, app `:elixir_core`, `deps: []`, namespace `ElixirCore`; no original source imports. No application callback is needed here.

## Independent verification and cleanup

Check constructor/reader success, direct extraction, forged -1 result, constructor rejection and wrong-shape exception independently. Compare runtime behavior with the written clauses; inspect metadata without matching AST internals. Fresh VM ends all loaded example modules; no configuration changes.

Passing replay/tests exit 0; uncaught intentional failures exit nonzero. Capture stdout and stderr separately; incidental compile progress is not lesson output. Inspect assertions independently of example printouts. End each isolated VM; remove only future test-owned temporary resources.

## Ordinary alternative, scope ceiling and stop

An ordinary tuple with a documented API is enough here. Opaque notation communicates intended representation ownership to tools and maintainers; it cannot enforce that ownership. Ceiling: constructor, reader, one tuple representation. No security claims, secret values, custom type system or analyzer diagnostic. Stop when the intended API and its runtime limit are both observable.

## Versioned evidence and remaining uncertainty

Target: Elixir 1.19.5 / OTP 28.3.2. The language/library contracts above were checked against matching documentation/source; proposed example outcomes are source-derived and still require future implementation verification. Exact compiler prose, line numbers, AST metadata and incremental-build logs are intentionally unspecified. No analyzer diagnostic or cross-version guarantee is asserted.

- [opaque types, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/typespecs.html#user-defined-types)
- [OTP 28.3.2 BEAM metadata source](https://github.com/erlang/otp/blob/OTP-28.3.2/lib/stdlib/src/beam_lib.erl)
- [Pinned Elixir source](https://github.com/elixir-lang/elixir/tree/v1.19.5/lib/elixir)

[Goal inventory](README.md) · [Extension entry](../README.md)
