# EC-B03 · Nested access and immutable updates

**Phase:** B — dispatch, access and collections. **Status:** proposed for review; unimplemented.

**Observable outcome:** Compare nested reads, puts and updates for missing, nil and wrongly shaped data while retaining each original.

**Direct prerequisites:** [O009](../../../goals/009-map-fetch.md), [O010](../../../goals/010-map-put.md), [O024](../../../goals/024-structs.md), [O026](../../../goals/026-exceptions.md).

## Central question and sufficient foundations

Does a successful missing-value read tell us whether a write can traverse the same path? O009/O010 establish presence and immutable replacement; O024 provides structs; O026 supplies error-class assertions. This goal introduces Access functions directly and does not require the protocol goal.

## Mechanism, baseline and controlled variation

Library/language: use only the function forms `get_in(data, path)`, `put_in(data, path, 9)`, `update_in(data, path, fun)`. They traverse Access keys/functions; Access is a behaviour. `get_in/2` short-circuits nil before applying even a strict accessor. Writes do not have that nil shortcut. `Access.key/2` supplies a default for an absent key, not for a present nil. `Access.key!/1` checks map/struct and key presence when invoked.

Fix the update callback to `fn v -> {:seen, v} end`, so missing-value behavior is not confused with arithmetic failure. Below `u(x)` means `%{user: %{score: x}}`; all outputs describe a new value; retained originals stay exactly equal to saved inputs. `G/P/U` mean read, put 9, update with that callback. Three matrices share the same seven inputs; these are the complete required traversal scope.

Raw path `[:user, :score]`:

| Input | G | P | U |
| --- | --- | --- | --- |
| `u(2)` | 2 | `u(9)` | `u({:seen, 2})` |
| `%{user: %{}}` (absent leaf) | nil | `u(9)` | `u({:seen, nil})` |
| `u(nil)` | nil | `u(9)` | `u({:seen, nil})` |
| `%{}` (absent intermediate) | nil | ArgumentError | ArgumentError |
| `%{user: nil}` | nil | ArgumentError | ArgumentError |
| `%{user: 7}` | FunctionClauseError | FunctionClauseError | FunctionClauseError |
| `nil` (root) | nil | ArgumentError | ArgumentError |

Defaulted map path `[Access.key(:user, %{}), Access.key(:score, :missing)]`:

| Input | G | P | U |
| --- | --- | --- | --- |
| `u(2)` | 2 | `u(9)` | `u({:seen, 2})` |
| `%{user: %{}}` | :missing | `u(9)` | `u({:seen, :missing})` |
| `u(nil)` | nil | `u(9)` | `u({:seen, nil})` |
| `%{}` | :missing | `u(9)` | `u({:seen, :missing})` |
| `%{user: nil}` | nil | BadMapError | BadMapError |
| `%{user: 7}` | BadMapError | BadMapError | BadMapError |
| `nil` | nil | BadMapError | BadMapError |

Strict map path `[Access.key!(:user), Access.key!(:score)]`:

| Input | G | P | U |
| --- | --- | --- | --- |
| `u(2)` | 2 | `u(9)` | `u({:seen, 2})` |
| `%{user: %{}}` | KeyError | KeyError | KeyError |
| `u(nil)` | nil | `u(9)` | `u({:seen, nil})` |
| `%{}` | KeyError | KeyError | KeyError |
| `%{user: nil}` | nil | RuntimeError | RuntimeError |
| `%{user: 7}` | RuntimeError | RuntimeError | RuntimeError |
| `nil` | nil | RuntimeError | RuntimeError |

Controlled change is always one input shape or one path policy. Add one arithmetic boundary: raw-path update of `u(nil)` with `&(&1 + 1)` raises ArithmeticError, whereas the total callback above succeeds. That is callback failure, not traversal failure. Include a direct nested Map.fetch/put reconstruction for the baseline; do not generalize this map-only matrix to keyword lists or arbitrary structs.

## Future layout and commands

Use `lab/lib/ec_b03.ex` for the three path constructors/operations, `lab/examples/ec_b03.exs` to present labeled subcases, `lab/test/ec_b03_test.exs` for a literal expected-case table. Use narrowly rescued exception classes in the passing replay; no intentionally uncompilable source is needed.

From the standalone repository root, after separate implementation authorization:

```sh
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=dev mix run --no-start examples/ec_b03.exs)
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=test mix test --no-start test/ec_b03_test.exs)
```

Use only the dependency-free extension project, app `:elixir_core`, namespace `ElixirCore`. These are future paths/commands; none were executed during specification authoring. Original prerequisites supply concepts, not imported source. `--no-start` suppresses target application startup, not compilation/configuration.

## Independent verification and cleanup

Check all 63 traversal cells and the separate arithmetic case. Assertions must contain independent literal expected values/classes; never calculate the oracle using the same traversal under test. For failed writes, also confirm original equality; for successful writes, inspect both old and new values. Preserve map equality rather than printed key order. No named processes, global config, protocol caches or filesystem resources; fresh VM suffices.

Normal replay and focused tests exit 0; isolated unrescued negative scripts exit nonzero. Capture stdout/stderr separately and inspect assertions independently of printed examples. Diagnostics are matched by category, not complete text or stack trace.

## Ordinary alternative, scope ceiling and stop

Direct map pattern matching and explicit Map.fetch/put make schema policy clear. Access paths reduce repeated nested traversal but do not create a schema validator. Scope is two levels, two atom keys and the three specified paths, no generic deep-merge tool or arbitrary collection. Stop when every operation-specific matrix cell and immutable-original assertion has independent evidence.

## Versioned evidence and remaining uncertainty

Reference: Elixir 1.19.5 / OTP 28.3.2. Contracts are grounded in the matching documentation and source; example observations remain predictions for later implementation. No exact warning text, timing, internal AST metadata or cross-version compatibility is promised. No unresolved semantic contradiction was found for these fixed cases; execution is still unverified.

- [Access key and callbacks, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Access.html)
- [nested reads, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Kernel.html#get_in/2)
- [nested writes, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Kernel.html#get_and_update_in/3)
- [Map error contracts, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Map.html)
- [Pinned Elixir source](https://github.com/elixir-lang/elixir/tree/v1.19.5/lib/elixir)

[Goal inventory](README.md) · [Extension entry](../README.md)
