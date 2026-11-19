# The Elixir course

**[Start Chapter 01: Values, names, and decisions](01-values-and-bindings.md)** · [Setup and operators guide](../OPERATORS-GUIDE.md)

With Elixir installed, run the first example from the repository root.

```sh
elixir examples/001-values.exs
```

Expect `14` then `20`, on separate lines. Open the [complete arithmetic script](../examples/001-values.exs) to see how the parentheses change the calculation.

Read the explanation alongside its linked source, run the existing baseline, then follow the changed input or negative case. Each chapter declares its commands' working directory: the `elixir-lab` repository root. Mix commands enter `lab/` in a subshell and keep build output outside the checkout. Intentional failing scripts are marked and run separately. Examples do not depend on an earlier script or leftover IEx state. Review questions are optional; no quiz or source edit is required to continue.

## Choose a path

**Foundations, Chapters 01–10**, build the shared language model: immutable values and bindings, patterns, functions, traversal, representation and failure contracts, then text units and lazy input.

After foundations, take either or both paths:

- **[Processes on the BEAM](11-processes-and-state.md), Chapters 11–15:** independent execution, owned state, request identity, lifetime, standard state holders, supervision, and cooperative load limits.
- **Binary data and design, Chapters 16–18:** exact remainders, incremental decoding, fragment coverage, and choosing ordinary representations from evidence. This path needs no process-chapter knowledge. Start at [Chapter 16](16-frames-and-remainders.md), which links its foundation prerequisites; [Chapter 17](17-incremental-decoding.md) also builds on Chapter 10's file streams, and [Chapter 18](18-coverage-and-design.md) returns to collection choices and executable contracts.

The chapter footers link neighboring chapters and the course index. You can instead return here to switch paths. Each chapter's opening links identify the concepts it actually uses.

## Route at a glance

| Chapter | Central question |
| --- | --- |
| **Foundations** | |
| [01 · Values, names, and decisions](01-values-and-bindings.md) | What changes when an expression is evaluated or a name is rebound? |
| [02 · Shapes, lists, and matching](02-shapes-and-matching.md) | How can a value describe several facts, and how can a pattern demand them? |
| [03 · Keys, presence, and case](03-keys-and-case.md) | How can a program distinguish a missing field from a present empty value? |
| [04 · Functions carry contracts and behavior](04-functions-and-closures.md) | How do functions state supported inputs and carry behavior as data? |
| [05 · Repetition as smaller problems](05-recursion-and-enum.md) | How does repetition work without a mutable loop counter, and when can Enum handle it? |
| [06 · Summaries, pipelines, and executable contracts](06-summaries-and-tests.md) | How can a transformation be stated clearly and checked repeatedly? |
| [07 · Choose the information a collection preserves](07-collection-choices.md) | Which facts must a collection retain: order, duplicates, keyed values, or a named shape? |
| [08 · Failures as values and interrupted evaluation](08-failure-contracts.md) | How can fallible steps preserve enough information for the caller to respond? |
| [09 · Text units and binary layouts](09-text-and-binaries.md) | What exactly is counted or matched when handling text and bytes? |
| [10 · Laziness, files, and bounded consumption](10-streams-and-files.md) | When does work happen, and what does consuming a prefix actually bound? |
| **Processes on the BEAM** | |
| [11 · Independent processes and owned state](11-processes-and-state.md) | How can independent execution and evolving state coexist with immutable values? |
| [12 · Replies, identity, and timeout ambiguity](12-requests-and-timeouts.md) | Which operation does a reply describe, and what can a timed-out caller know? |
| [13 · Lifetime, linked failure, and Tasks](13-lifetime-and-tasks.md) | How do we observe a worker, share its fate, or own a result using standard tools? |
| [14 · Standard state holders and protocols](14-agents-and-genservers.md) | When is a small state callback enough, and when should operations form a named protocol? |
| [15 · Restart policies and cooperative limits](15-supervision-and-backpressure.md) | What can supervision restore, and where must a producer respect a work limit? |
| **Binary data and design** | |
| [16 · Frames, remainders, and recursive progress](16-frames-and-remainders.md) | How does decoding one message determine the exact input for the next? |
| [17 · Decode across chunk boundaries](17-incremental-decoding.md) | What state survives a chunk boundary, and what does finishing mean? |
| [18 · Validate coverage, then justify representation](18-coverage-and-design.md) | Does useful early output require a new collection, or better use of ordinary data? |

Keep the distinctions the course develops: laziness is not caching; timeout is not cancellation; restart is not state recovery; admission is not mailbox capacity; decodable bytes do not prove fragment coverage. Knowing where an ordinary solution suffices—and where its guarantees stop—is part of the result.

[Project README](../README.md)
