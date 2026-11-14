# EC-B04 · Explicit Access support for a struct

**Phase:** B — dispatch, access and collections. **Status:** proposed for review; unimplemented.

**Observable outcome:** Implement only the three Access callbacks for a fixed two-slot struct, including logical removal and present-nil handling.

**Direct prerequisites:** [EC-B01](EC-B01-behaviours.md), [EC-B03](EC-B03-nested-access.md).

## Central question and sufficient foundations

What must a struct explicitly implement to support brackets and nested updates? EC-B01 supplies behaviour callbacks; EC-B03 supplies Access traversal and operation-specific expectations. No protocol implementation is involved.

## Mechanism, baseline and controlled variation

Library: bracket reads call the struct module's fetch/2; nested updates use get_and_update/3; pop operations use pop/2 or the callback's :pop branch. A plain struct supplies none automatically. A callback must distinguish absent keys from present nil and return a new container after changes.

Start with a plain two-field `%Plain{left: 1, right: 2}`: `.left` and `get_in(plain, [Access.key!(:left)])` return 1; `plain[:left]` raises UndefinedFunctionError identifying missing fetch/2. This is the ordinary explicit-access baseline.

For the Access demonstration use exactly two struct fields, `left` and `right`, each storing `:absent` or `{:present, value}`. Initial `%Pair{left: {:present, 1}, right: {:present, 2}}`. The only supported logical keys are :left and :right. Slot tagging is a deliberately small representation choice: logical key removal must not delete a required struct field, and stored nil must not mean absent. No other public collection operations, enumeration or arbitrary fields.

Define the three callbacks completely:

- `fetch(pair, key)`: present slot gives `{:ok, value}`; absent slot or unknown key gives `:error`.
- `get_and_update(pair, key, fun)`: for a supported key, invoke fun once with present value or nil. `{get, new}` stores `{:present, new}` and returns `{get, new_pair}`; `:pop` returns old value (nil when absent) and a pair with that slot `:absent`. For unsupported key raise KeyError before invoking fun. Reject an invalid callback return with ArgumentError.
- `pop(pair, key)`: supported key returns old value and sets its slot absent; unknown key returns `{nil, unchanged_pair}`. Preserve both physical fields and the other slot. The accessible logical key is now absent, even though its storage slot remains.

Required evidence matrix:

| Operation/input | Prediction |
| --- | --- |
| plain bracket vs explicit access | UndefinedFunctionError vs 1 |
| `pair[:left]`; `Access.fetch(pair, :left)` | 1; `{:ok, 1}` |
| put left=3 through Access | new left `{:present, 3}`, old left still 1 |
| get_and_update left with `{v, v+1}` | get 1, new left 2, callback once |
| callback `:pop` on left | get 1, slot absent, fetch :error, bracket nil |
| `Access.pop` on left | same logical removal as :pop callback |
| repeat pop on absent left | nil, unchanged absent pair |
| store nil in left | fetch `{:ok, nil}`; pop produces absent, fetch :error |
| update an absent supported slot | callback receives nil once; tuple result reinstates slot |
| unknown `:third` read/pop/update | nil / `{nil, pair}` / KeyError before callback |
| callback returns `:invalid` | ArgumentError; original unchanged |

This design is proposed for review within the fixed two-field ceiling. It must be explained as logical absence, not physical field deletion or hidden runtime enforcement.

## Future layout and commands

Use `lab/lib/ec_b04.ex` for Plain and Pair, `lab/examples/ec_b04.exs`, `lab/test/ec_b04_test.exs`. Declare `@behaviour Access`, annotate exactly fetch/get_and_update/pop. Fixed helpers may be private. No custom Enumerable or Collectable and no compiler-negative fixtures.

From the standalone repository root, after separate implementation authorization:

```sh
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=dev mix run --no-start examples/ec_b04.exs)
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=test mix test --no-start test/ec_b04_test.exs)
```

Use only the dependency-free extension project, app `:elixir_core`, namespace `ElixirCore`. These are future paths/commands; none were executed during specification authoring. Original prerequisites supply concepts, not imported source. `--no-start` suppresses target application startup, not compilation/configuration.

## Independent verification and cleanup

Assert callback return tuples, callback counts, both slot values, preserved originals and present-nil versus absent fetch results. Compare Access.pop with get_and_update's :pop, including repetition. Inspect all three callbacks against the behaviour contract; success of bracket reads alone is insufficient. Fresh VM, no config or processes; no mutation of original O024 struct.

Normal replay and focused tests exit 0; isolated unrescued negative scripts exit nonzero. Capture stdout/stderr separately and inspect assertions independently of printed examples. Diagnostics are matched by category, not complete text or stack trace.

## Ordinary alternative, scope ceiling and stop

For fixed mandatory records prefer dot access and Access.key!; for arbitrary deletable keys prefer a map. This two-slot adapter only earns explanation of the Access contract. No generic struct-to-map delegation that deletes the struct tag/fields, arbitrary key insertion, custom collection API or protocol. Stop at the stated matrix and complete three-callback semantics.

## Versioned evidence and remaining uncertainty

Reference: Elixir 1.19.5 / OTP 28.3.2. Contracts are grounded in the matching documentation and source; example observations remain predictions for later implementation. No exact warning text, timing, internal AST metadata or cross-version compatibility is promised. No unresolved semantic contradiction was found for these fixed cases; execution is still unverified.

- [Access behaviour, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Access.html#callbacks)
- [Access fetch, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Access.html#c:fetch/2)
- [update callback, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Access.html#c:get_and_update/3)
- [pop callback, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Access.html#c:pop/2)
- [Pinned Elixir source](https://github.com/elixir-lang/elixir/tree/v1.19.5/lib/elixir)

[Goal inventory](README.md) · [Extension entry](../README.md)
