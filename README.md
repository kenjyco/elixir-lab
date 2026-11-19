# One Language Deep · Elixir

Learn Elixir through small, executable examples and connected explanations of how they work and why their choices matter. No prior Elixir is required.

**[Start Chapter 01](lessons/01-values-and-bindings.md)** · **[Complete course](lessons/README.md)** · [Setup and operators guide](OPERATORS-GUIDE.md)

## What you'll explore

The foundations build from expressions, immutable values, and pattern matching to functions, recursion, collections, and failure contracts. Then you'll work with text, binaries, streams, and files. Chapters connect each idea to source you can run, with changed inputs and failure cases that make the behavior visible.

After the foundations in Chapters 01–10, choose either or both paths:

- **[Processes on the BEAM](lessons/11-processes-and-state.md), Chapters 11–15:** explore Elixir's runtime through processes, messaging, owned state, and supervision, building toward standard OTP abstractions such as Task, Agent, and GenServer.
- **[Binary data and design](lessons/16-frames-and-remainders.md), Chapters 16–18:** follow binary framing, incremental decoding, and fragment validation into representation choices. The experiments show when ordinary collections suffice. This path does not require the process chapters.

## Try it

Start with a standalone checkout and a compatible Elixir/Erlang toolchain installed. Run the commands from the directory containing this README. Try the arithmetic script first.

```sh
elixir examples/001-values.exs
```

It prints:

```text
14
20
```

[The complete arithmetic script](examples/001-values.exs) evaluates `2 + 3 * 4` and `(2 + 3) * 4`. Multiplication comes first in the former; parentheses group the addition in the latter. `IO.inspect` makes each result visible.

Later examples use the dependency-free Mix project in `lab/`. Mix compiles its reusable modules before running an example. Try the integer summary, then run the test suite:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/021-repeatable-tests.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test)
```

The example prints `{12, 3}`, `{0, 0}`, and `{0, 2}` on separate lines: the sum and count for a list of integers, an empty list, and two integers that cancel. [Chapter 06](lessons/06-summaries-and-tests.md) connects the example to its tests.

Each subshell leaves your working directory unchanged and keeps build output in `runs/mix-build` beside the checkout. No dependency installation is needed.

## How to navigate

- [lessons/](lessons/README.md) provides connected teaching chapters and the guided reading path, with commands and expected observations.
- [examples/](examples/) contains the elementary standalone scripts.
- [lab/examples/](lab/examples/), [lab/lib/](lab/lib/), and [lab/test/](lab/test/) contain later runnable examples, reusable modules, and executable checks.

Read a chapter alongside its linked source, run the example, then compare its changed-input or failure case. Intentional failing scripts are marked in the chapters and run separately.

## Requirements

An installed Elixir/Erlang toolchain with `elixir` and `mix` available in your terminal. Verified with **Elixir 1.19.5 / Erlang/OTP 28.3.2 (ERTS 16.2.1)**. ExUnit, the test framework, ships with Elixir.

See the [Operators guide](OPERATORS-GUIDE.md) for installation, version checks, and troubleshooting.
