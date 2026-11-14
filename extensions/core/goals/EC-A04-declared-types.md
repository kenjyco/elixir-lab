# EC-A04 · Declared types and runtime enforcement

**Phase:** A — compilation and contracts. **Status:** proposed for review; unimplemented.

**Observable outcome:** Show that declared types document a small API while explicit clauses enforce runtime input policy.

**Direct prerequisites:** [EC-A03](EC-A03-module-evaluation-and-attributes.md), [O024](../../../goals/024-structs.md), [O025](../../../goals/025-parse-results.md), [O026](../../../goals/026-exceptions.md).

## Central question and sufficient foundations

Does adding @spec reject an out-of-spec value? EC-A03 supplies attributes and definition timing; O024 supplies named records and constructor limitations; O025/O026 distinguish ordinary rejection values from exceptions.

## Mechanism, baseline and controlled variation

Language/tooling: `@type` defines a public named type; `@typep` a private type; `@spec` records a function contract. These annotations do not inject runtime checks. Elixir 1.19 compiler inference is distinct from Erlang typespecs; do not equate a possible inferred warning with runtime enforcement or a Dialyzer result.

Define `@typedoc` and `@type count :: non_neg_integer()`, a genuinely used `@typep payload :: integer()`, and documented `echo/1` with `@spec echo(count()) :: count()` returning its input unchanged. A private helper `same/1` uses payload in its spec and returns its argument; echo delegates to it. Define `checked/1` using `is_integer(n) and n >= 0`, returning `{:ok, n}` or `{:error, :invalid_count}` with a corresponding spec.

Baseline 3: echo returns 3; checked returns `{:ok, 3}`. Variation inputs -1 and `"3"`: the permissive echo returns each unchanged, while checked returns `{:error, :invalid_count}`. Invoke out-of-spec calls at runtime using `apply/3` in the replay to separate observable behavior from optional static inference. This is a deliberate contract violation, not a recommendation to lie in specifications. Include zero as an accepted boundary.

Future metadata check: use the documented OTP API `:beam_lib.chunks(:code.which(ElixirCore.A04), [:abstract_code])` on the compiled module with debug information. Inspect only `:type`, `:export_type` and `:spec` attributes: count is exported, payload is not, and echo/1 has a spec. Do not compare complete Erlang forms or claim `@typep` creates a private runtime value. Code.Typespec was inspected as compiler tooling evidence but is undocumented (`@moduledoc false`), so it is not a required learner API. Debug metadata inspection is a tooling observation, separate from the runtime pairs.

## Future layout and commands

Use `lab/lib/ec_a04.ex`, `lab/examples/ec_a04.exs`, `lab/test/ec_a04_test.exs`. Keep normal debug information in the future project; document missing debug information as a metadata-check failure, not a lost runtime contract. No external analyzer or docs generator is installed.

From the standalone repository root, after separate implementation authorization:

```sh
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=dev mix run --no-start examples/ec_a04.exs)
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=test mix test --no-start test/ec_a04_test.exs)
```

These commands are proposals, not Stage B execution receipts. Use the extension project only, app `:elixir_core`, `deps: []`, namespace `ElixirCore`; no original source imports. No application callback is needed here.

## Independent verification and cleanup

Independently assert 3, 0, -1 and string cases for both APIs. Inspect the guard clauses and the declared metadata; a metadata check alone cannot prove enforcement. Capture any actual compiler warnings during future implementation without inventing one now. Fresh Mix process loads the extension only; no environment or process resources remain.

Passing replay/tests exit 0; uncaught intentional failures exit nonzero. Capture stdout and stderr separately; incidental compile progress is not lesson output. Inspect assertions independently of example printouts. End each isolated VM; remove only future test-owned temporary resources.

## Ordinary alternative, scope ceiling and stop

Ordinary pattern matching, guards and tagged results implement the policy; a prose contract plus tests is preferable to pretending a spec validates data. Ceiling: one count API, one used private type, two public operations. No schema library, analyzer installation or broad type tutorial. Stop at documented metadata plus demonstrably different runtime acceptance.

## Versioned evidence and remaining uncertainty

Target: Elixir 1.19.5 / OTP 28.3.2. The language/library contracts above were checked against matching documentation/source; proposed example outcomes are source-derived and still require future implementation verification. Exact compiler prose, line numbers, AST metadata and incremental-build logs are intentionally unspecified. No analyzer diagnostic or cross-version guarantee is asserted.

- [typespecs reference, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/typespecs.html)
- [OTP 28.3.2 BEAM metadata source](https://github.com/erlang/otp/blob/OTP-28.3.2/lib/stdlib/src/beam_lib.erl)
- [type attributes, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Module.html#module-typespec-attributes)
- [Pinned Elixir source](https://github.com/elixir-lang/elixir/tree/v1.19.5/lib/elixir)

[Goal inventory](README.md) · [Extension entry](../README.md)
