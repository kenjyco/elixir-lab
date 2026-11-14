# EC-B05 · Comprehension traversal and filtering

**Phase:** B — dispatch, access and collections. **Status:** proposed for review; unimplemented.

**Observable outcome:** Trace ordered generators and filters, including dependent traversal, pattern skips and a body exception.

**Direct prerequisites:** [O007](../../../goals/007-matching.md), [O014](../../../goals/014-guards.md), [O018](../../../goals/018-enum-transform.md), [O021](../../../goals/021-repeatable-tests.md).

## Central question and sufficient foundations

Which generator/filter/body expressions run for each input? O007 supplies matching, O014 guards, O018 filter/map and O021 assertions. No dependency on destination construction is needed.

## Mechanism, baseline and controlled variation

Language/compiler: `for` traverses generators left to right; later generators can depend on earlier bindings. Nonmatching generator patterns skip elements; false/nil filters skip remaining qualifiers/body for that candidate. A matching body failure propagates rather than being skipped. Default output is a list; there is no into option in this goal.

Baseline fixed source: `for {:ok, n} <- [{:ok, 1}, :skip, {:ok, 2}], n > 1, m <- [n, n + 10], do: {n, m}` returns `[{2, 2}, {2, 12}]`. Instrument the filter, dependent-generator construction and body with deterministic labels. Pattern skip means :skip reaches none of them. Filter visits n=1 then 2; dependent generator is constructed only for 2; body visits {2,2} then {2,12}. Use pure return values as primary evidence; marker order is only for this single-process finite traversal.

Variations:

| Change | Result/observation |
| --- | --- |
| Remove only `n > 1` filter | `[{1, 1}, {1, 11}, {2, 2}, {2, 12}]`; :skip still skipped |
| Move the filter after dependent generator | same kept result; generator construction also occurs for n=1, and filter evaluated for each generated m |
| Empty outer input | `[]`, no filter/generator/body markers |
| Replace filter with literal 0 | all matching tuples retained; 0 is truthy |
| Body uses `div(10, n)` for input `{:ok, 0}` | ArithmeticError propagates; match success is not input validity |

Compare the baseline with a small Enum.flat_map plus pattern clauses and conditional, preserving order and skipping policy. Explain the introduced flat_map operation rather than assuming B06 knowledge.

## Future layout and commands

Use `lab/lib/ec_b05.ex`, `lab/examples/ec_b05.exs`, `lab/test/ec_b05_test.exs`. Isolate the unrescued body-error script at `fixtures/ec_b05/body-error.exs`; run `elixir extensions/core/fixtures/ec_b05/body-error.exs` (nonzero ArithmeticError). Keep the passing replay's narrow assertion separate.

From the standalone repository root, after separate implementation authorization:

```sh
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=dev mix run --no-start examples/ec_b05.exs)
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=test mix test --no-start test/ec_b05_test.exs)
```

Use only the dependency-free extension project, app `:elixir_core`, namespace `ElixirCore`. These are future paths/commands; none were executed during specification authoring. Original prerequisites supply concepts, not imported source. `--no-start` suppresses target application startup, not compilation/configuration.

## Independent verification and cleanup

Assert each exact list and captured stage counts/order for this one process. Independently hand-trace the baseline input/qualifier decisions; verify the body error in a fresh script. Compare ordinary Enum result, retained input and no escaped comprehension bindings. No sleeps, streams with resources, stateful process markers or compilation fixtures.

Normal replay and focused tests exit 0; isolated unrescued negative scripts exit nonzero. Capture stdout/stderr separately and inspect assertions independently of printed examples. Diagnostics are matched by category, not complete text or stack trace.

## Ordinary alternative, scope ceiling and stop

Enum.filter/map or flat_map are ordinary alternatives; comprehension notation makes dependent generators and filtering compact. Ceiling: two finite generators, one filter, one pattern and the listed subcases. Exclude into, reduce/uniq options, bitstring generators, custom enumerable and benchmarks. Stop when traversal, skipping and actual body failure are distinct observations.

## Versioned evidence and remaining uncertainty

Reference: Elixir 1.19.5 / OTP 28.3.2. Contracts are grounded in the matching documentation and source; example observations remain predictions for later implementation. No exact warning text, timing, internal AST metadata or cross-version compatibility is promised. No unresolved semantic contradiction was found for these fixed cases; execution is still unverified.

- [for, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Kernel.SpecialForms.html#for/1)
- [flat_map, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Enum.html#flat_map/2)
- [Pinned Elixir source](https://github.com/elixir-lang/elixir/tree/v1.19.5/lib/elixir)

[Goal inventory](README.md) · [Extension entry](../README.md)
