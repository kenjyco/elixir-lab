# EC-A06 · Quoted code as data

**Phase:** A — compilation and contracts. **Status:** proposed for review; unimplemented.

**Observable outcome:** Construct and inspect quoted syntax without performing its effect, then show how unquote changes the resulting data.

**Direct prerequisites:** [EC-A03](EC-A03-module-evaluation-and-attributes.md), [O007](../../../goals/007-matching.md), [O015](../../../goals/015-closures.md).

## Central question and sufficient foundations

When does code become data, and when would its effect happen? EC-A03 supplies module-body versus function timing; O007 supplies tuple/list matching; O015 supplies closures for the ordinary deferred alternative.

## Mechanism, baseline and controlled variation

Language/compiler: quote produces an Elixir AST; it does not execute the quoted body. Unquote evaluates its expression while constructing that AST and inserts valid quoted data. Integer literals are directly valid AST; arbitrary runtime values may require Macro.escape, which this goal does not need.

Baseline: bind n = 2, build `quote do: IO.puts(unquote(n) + 1)`. Capturing stdout around construction must yield the empty string. Inspect AST as data: remote call IO.puts containing addition with integer leaves 2 and 1. Metadata and alias representations need not be textually identical across contexts. A separate deliberate `Code.eval_quoted(ast, [], __ENV__)` returns `{:ok, bindings}` because IO.puts returns :ok, and prints `3` plus newline. The bindings list is not a stable fixture and evaluation is allowed only on this fixed trusted literal example.

Variation: change n to 4 before building a second AST; construction is still silent, its integer leaf becomes 4, and deliberate evaluation prints `5` plus newline. Retain the first AST and re-evaluate it to show it still prints 3. Add a tiny construction-side marker inside unquote in a separate controlled subcase: that marker runs at construction, while the quoted IO call still waits. Keep those two effect captures separate.

## Future layout and commands

Use `lab/lib/ec_a06.ex`, `lab/examples/ec_a06.exs`, `lab/test/ec_a06_test.exs`. Construction and deliberate evaluation are separate functions/sections with distinct capture boundaries. No evaluated user input, files, external expressions or dynamically generated modules.

From the standalone repository root, after separate implementation authorization:

```sh
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=dev mix run --no-start examples/ec_a06.exs)
(cd extensions/core/lab && unset MIX_BUILD_PATH MIX_BUILD_ROOT && MIX_ENV=test mix test --no-start test/ec_a06_test.exs)
```

These commands are proposals, not Stage B execution receipts. Use the extension project only, app `:elixir_core`, `deps: []`, namespace `ElixirCore`; no original source imports. No application callback is needed here.

## Independent verification and cleanup

Assert empty construction output, changed numeric leaves and evaluation output/return independently. Use structural matching or Macro traversal to locate only the relevant calls/literals; never assert source line metadata, generated context atoms or complete inspect strings. Replaying in a fresh VM prevents stored bindings from masquerading as AST state.

Passing replay/tests exit 0; uncaught intentional failures exit nonzero. Capture stdout and stderr separately; incidental compile progress is not lesson output. Inspect assertions independently of example printouts. End each isolated VM; remove only future test-owned temporary resources.

## Ordinary alternative, scope ceiling and stop

A zero-argument closure is the ordinary way to defer this effect; it is executable behavior, whereas AST can be inspected/transformed before compilation/evaluation. Both are intentionally tiny comparisons. Exclude custom parsers, DSLs, untrusted eval and macro expansion (A07). Stop when construction, insertion and deliberate evaluation are separately observed.

## Versioned evidence and remaining uncertainty

Target: Elixir 1.19.5 / OTP 28.3.2. The language/library contracts above were checked against matching documentation/source; proposed example outcomes are source-derived and still require future implementation verification. Exact compiler prose, line numbers, AST metadata and incremental-build logs are intentionally unspecified. No analyzer diagnostic or cross-version guarantee is asserted.

- [quote and unquote, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Kernel.SpecialForms.html#quote/2)
- [quoted evaluation, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Code.html#eval_quoted/3)
- [AST utilities, Elixir 1.19.5](https://elixir.hexdocs.pm/1.19.5/Macro.html)
- [Pinned Elixir source](https://github.com/elixir-lang/elixir/tree/v1.19.5/lib/elixir)

[Goal inventory](README.md) · [Extension entry](../README.md)
