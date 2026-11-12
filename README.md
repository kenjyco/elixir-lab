# One Language Deep · Elixir

**[Start Chapter 01: Values, names, and decisions](lessons/01-values-and-bindings.md)** · **[Explore the 18-chapter course](lessons/README.md)**

Learn Elixir by following small runnable programs from immutable values and pattern matching to functions, collection choices, failure contracts, text, and lazy input. Then explore two paths: process ownership and lifetime on the BEAM, or binary framing, byte coverage, and evidence-based design. Each chapter connects the syntax to actual source, changed inputs, and the limits of the guarantees involved. No prior Elixir is required; you need a terminal and an installed Elixir toolchain.

The **18 teaching chapters** form a guided route through **53 implemented numbered goals** (001–044 and 047–055). Chapter numbers and goal numbers are different: a chapter usually connects several goals. Use the [original goal catalog](goals/README.md) for exhaustive specifications, prerequisites, and source/example/test links, or the [repository map](.context/README.md) for orientation.

## Run your first example

**Working directory for every command below: the `elixir-lab` repository root.** Examples run in fresh processes; no previous IEx session is needed.

```sh
elixir examples/001-values.exs
```

[This standalone script](examples/001-values.exs) prints:

```text
14
20
```

Multiplication precedes addition in the first expression; parentheses group the addition in the second. [Chapter 01](lessons/01-values-and-bindings.md) explains evaluation, output, bindings, and the existing changed-input companion.

## Toolchain and repeatable checks

The verified environment is **Elixir 1.19.5 / Erlang/OTP 28.3.2 (ERTS 16.2.1)**, with `elixir`, Mix, and the interactive shell IEx available. This identifies the environment used for the examples and contracts, not a compatibility promise for untested releases. You can inspect your Elixir and Mix versions from the repository root:

```sh
elixir --version
mix --version
```

Goals 001–020 use standalone scripts. Goal 021 introduces the existing, dependency-free Mix project in `lab/`; ExUnit ships with Elixir. No project generation or dependency installation is needed. Try its [integer summary example](lab/examples/021-repeatable-tests.exs), then the focused and full test suites:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/021-repeatable-tests.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/021-repeatable-tests_test.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test)
```

The example prints `{12, 3}`, `{0, 0}`, and `{0, 2}` on separate lines. The focused run reports **5 tests, 0 failures**; the full suite reports **174 tests, 0 failures**. Seeds and timings vary. Each subshell preserves your root working directory and directs build output to `runs/mix-build` in the parent workspace, outside this checkout. [Chapter 06](lessons/06-summaries-and-tests.md) connects the module, example, and assertions.

Chapters provide their exact replay commands and expected observations. Run intentional failure companions separately as marked; a nonzero exit there demonstrates a specific failure contract, not a broken setup.

## Where the course stops

Four numbered goals are conditional specifications, **not implemented examples**:

- [045: ETS ownership](goals/045-ets-ownership.md) is deferred: no concrete shared-read requirement with a failing GenServer baseline has been demonstrated.
- [046: recovery snapshots](goals/046-recovery-snapshot.md) is deferred: a concrete recovery requirement and approved durability scope are absent. Restart alone is not state recovery. [Chapter 15](lessons/15-supervision-and-backpressure.md) explains both boundaries.
- [056: resequencing buffer](goals/056-resequencing-buffer.md) and [057: framing composition](goals/057-compose-framing.md) are deliberately closed after the ordinary solution won Goal 055. [Chapter 18](lessons/18-coverage-and-design.md) explains why useful early output did not justify a new collection or further composition.

There are no runnable artifacts for those four goals. Their specifications describe conditional scope, not capabilities available here. The [course route](lessons/README.md) ends with the successful standard-solution decision.
