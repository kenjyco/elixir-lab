# EC-B06 · Enumeration and destination construction

**Phase:** B — dispatch, access and collections. **Status:** proposed for review; unimplemented.

**Observable outcome:** Separate Enumerable consumption from Collectable construction using lists, maps, sets and incompatible destinations.

**Direct prerequisites:** [EC-B02](EC-B02-protocol-dispatch.md), [EC-B05](EC-B05-comprehensions.md), [O022](../../../goals/022-sets.md), [O030](../../../goals/030-streams.md).

## Central question and sufficient foundations

Why can a value be traversable without being a valid destination? EC-B02 supplies protocol dispatch; EC-B05 supplies traversal/filtering; O022 supplies set equality and O030 eager/lazy consumption.

## Mechanism, baseline and controlled variation

Library/compiler: Enumerable exposes traversal, Collectable destination construction. They are different protocols; a Range is enumerable but not collectable. Enum.into may use specialized fast paths, so it need not literally call Collectable for every list/map case. Comprehensions accept into destinations; their emitted element must fit the destination contract.

Baseline input `[{:a, 1}, {:a, 2}, {:b, 3}]`, preserving this explicit order. Compare `Enum.into(input, destination)` with `for entry <- input, into: destination, do: entry`:

| Destination | Both successful results |
| --- | --- |
| `[]` | original ordered list, including both :a entries |
| `%{}` | `%{a: 2, b: 3}`; later :a entry replaces earlier |
| `MapSet.new()` | set of all three distinct tuples, no order assertion |
| `%{a: 0, c: 4}` | `%{a: 2, b: 3, c: 4}`; original destination unchanged |

Variation input repeats exactly `{:a, 1}` twice: list keeps both, map has one key/value, set has one tuple. Distinguish duplicate keys from duplicate entire elements. Empty input preserves the destination: initially empty list/map/set stays empty, while the seeded map remains `%{a: 0, c: 4}`. Explain map/set equality without ordering promises.

Negative matrix (each separately observed):

| Operation | Predicted boundary |
| --- | --- |
| `Enum.to_list(1..2)` | `[1, 2]` — traversal works |
| `Enum.into([1], 1..2)` | Protocol.UndefinedError for Collectable Range |
| `for n <- [1], into: 1..2, do: n` | same unsupported destination category |
| `Enum.into([1], %{})` | ArgumentError through list-to-map conversion on 1.19.5 |
| `for n <- [1], into: %{}, do: n` | ArgumentError for this exact empty-map literal form; pinned compiler lowering constructs a list then calls :maps.from_list |
| Direct standard Collectable.Map collector receiving `{:cont, 1}` | ArgumentError from its documented tuple requirement |

The comprehension class is grounded separately in `elixir_erl_for.erl` build_inline_each/build_into on v1.19.5, which lower the empty-map literal destination to :maps.from_list. Do not generalize that lowering to every destination expression; capture the actual class in the future receipt. Use only a tiny standard collector call to distinguish that path, no custom protocol implementation.

## Future layout and commands

Use `lab/lib/ec_b06.ex`, `lab/examples/ec_b06.exs`, `lab/test/ec_b06_test.exs`. The normal replay can narrowly report supported outcomes and known exceptions; place the unrescued invalid-map comprehension in `fixtures/ec_b06/invalid-map-entry.exs`, run with `elixir extensions/core/fixtures/ec_b06/invalid-map-entry.exs`. Keep all inputs fixed and tiny.

From the standalone repository root, after separate implementation authorization:

```sh
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=dev mix run --no-start examples/ec_b06.exs)
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=test mix test --no-start test/ec_b06_test.exs)
```

Use only the dependency-free extension project, app `:elixir_core`, namespace `ElixirCore`. These are future paths/commands; none were executed during specification authoring. Original prerequisites supply concepts, not imported source. `--no-start` suppresses target application startup, not compilation/configuration.

## Independent verification and cleanup

Compare both construction APIs against literal expected contents for every destination, duplicates and emptiness; retain and check original destinations. Record protocol impl_for results for Range traversal/construction without expecting their exact module printing order. Run each negative independently and distinguish input-shape failure from missing protocol. End fixture VMs; avoid consolidation manipulation here.

Normal replay and focused tests exit 0; isolated unrescued negative scripts exit nonzero. Capture stdout/stderr separately and inspect assertions independently of printed examples. Diagnostics are matched by category, not complete text or stack trace.

## Ordinary alternative, scope ceiling and stop

Map.new and MapSet.new clearly express these destination choices; a list comprehension or Enum.map suffices for a list. This goal teaches standard construction protocols, not how to implement a collection. Exclude nonempty-list destinations (deprecated Collectable behavior), binaries, custom protocols, performance claims and resource streams. Stop after destination/content/invalid-entry evidence and the source-derived exception classes are checked by future execution.

## Versioned evidence and remaining uncertainty

Reference: Elixir 1.19.5 / OTP 28.3.2. Contracts are grounded in the matching documentation and source; example observations remain predictions for later implementation. No exact warning text, timing, internal AST metadata or cross-version compatibility is promised. The exact empty-map literal comprehension is source-grounded to ArgumentError; actual execution is still unverified. Other lowering shapes are outside this fixed probe.

- [Enumerable, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Enumerable.html)
- [Collectable, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Collectable.html)
- [Enum.into, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Enum.html#into/2)
- [comprehension destinations, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Kernel.SpecialForms.html#for/1)
- [Pinned comprehension lowering](https://github.com/elixir-lang/elixir/blob/v1.19.5/lib/elixir/src/elixir_erl_for.erl)
- [Pinned Elixir source](https://github.com/elixir-lang/elixir/tree/v1.19.5/lib/elixir)

[Goal inventory](README.md) · [Extension entry](../README.md)
