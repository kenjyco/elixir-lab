# EC-A03 · Module evaluation and attribute snapshots

**Phase:** A — compilation and contracts. **Status:** proposed for review; unimplemented.

**Observable outcome:** Separate one module-body evaluation from repeated function calls and show that attribute reads capture different values.

**Direct prerequisites:** [EC-A01](EC-A01-lexical-module-names.md).

## Central question and sufficient foundations

When is an attribute expression evaluated, and which value does each function retain? EC-A01 and its O021 ancestry supply modules, Enum and tests; this goal introduces module-body evaluation explicitly.

## Mechanism, baseline and controlled variation

Language/compiler: a module body executes while its definition is compiled. An attribute read in a function captures the value at that definition; later rebinding does not turn it into runtime mutable state. Ordinary attributes need not persist as runtime introspection metadata.

Use a self-contained module-evaluation script: emit `body` once in the module body; set `@mark :before`, define `first/0` returning `@mark`; set `@mark :after`, define `second/0`; define `called/0` to print `call` and return `:ok`. After the module definition, call first/second twice and called twice. Predicted markers: one `body`, two `call`; each first/second pair remains `{:before, :after}`. The script compiles the definition every fresh invocation, so it avoids Mix's incremental compilation hiding the body marker.

Add exactly two generated constant definitions from the fixed literal list `[{:red, 1}, {:blue, 2}]` using module-body `Enum.each` and `def unquote(name)(), do: unquote(value)`. Explain this limited unquote use inside definitions; general quote/expansion comes later. Calls return 1 and 2; compare with two handwritten functions.

Variation: move `first/0` below the rebinding in an independent variant script. Both captured values are now `:after`, with the same call count. Change only placement. Do not use recompilation in a persistent VM as a substitute for this controlled comparison.

## Future layout and commands

Use `lab/lib/ec_a03.ex` for the pure snapshot/generated API, `lab/test/ec_a03_test.exs` for returned values, `lab/examples/ec_a03.exs` for normal replay. Put self-contained compile-marker cases in `examples/ec_a03-module-body.exs` and `examples/ec_a03-reordered.exs` under the extension, run separately with `elixir extensions/core/examples/ec_a03-module-body.exs` and `elixir extensions/core/examples/ec_a03-reordered.exs`. Their distinct script-local module names must not also be defined in lib.

From the standalone repository root, after separate implementation authorization:

```sh
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=dev mix run --no-start examples/ec_a03.exs)
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=test mix test --no-start test/ec_a03_test.exs)
```

These commands are proposals, not Stage B execution receipts. Use the extension project only, app `:elixir_core`, `deps: []`, namespace `ElixirCore`; no original source imports. No application callback is needed here.

## Independent verification and cleanup

Count captured markers in each fresh script and assert returned tuples/constant functions separately. Read the full two-definition loop and compare its exact exported names with the handwritten pair. A warm Mix run need not emit a module-body marker; that is compilation caching, not repeated function execution. End script VMs; never purge original modules.

Passing replay/tests exit 0; uncaught intentional failures exit nonzero. Capture stdout and stderr separately; incidental compile progress is not lesson output. Inspect assertions independently of example printouts. End each isolated VM; remove only future test-owned temporary resources.

## Ordinary alternative, scope ceiling and stop

Ordinary functions returning constants are sufficient for production. The tiny fixed generation table only makes module evaluation visible; no user-generated atoms, external data, callbacks, compiler plug-ins or larger generated API. Stop when capture timing, body/call timing and the two fixed definitions are explained by independent observations.

## Versioned evidence and remaining uncertainty

Target: Elixir 1.19.5 / OTP 28.3.2. The language/library contracts above were checked against matching documentation/source; proposed example outcomes are source-derived and still require future implementation verification. Exact compiler prose, line numbers, AST metadata and incremental-build logs are intentionally unspecified. No analyzer diagnostic or cross-version guarantee is asserted.

- [module attributes guide, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/module-attributes.html)
- [module definition, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Kernel.html#defmodule/2)
- [attributes, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Module.html)
- [Pinned Elixir source](https://github.com/elixir-lang/elixir/tree/v1.19.5/lib/elixir)

[Goal inventory](README.md) · [Extension entry](../README.md)
