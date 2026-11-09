# 006 · Understand a list as head and tail

**Outcome and question.** What makes adding to the front of an Elixir list natural?

**Prerequisites.** [005](005-tuples.md). Values, tuple notation, bindings and explicit output.

**Dispatch gate.** Core

**Language and library.** `[]`, list literals, `[head | tail]`; `hd/1`, `tl/1`, `length/1`, `++`; `List.first/1`.

**Permitted scope.** Build `[10, 20, 30]` from a head and a proper list tail. Compare prepend and append while keeping the earlier list. Explain that lists can contain different types; use numbers outside printable character examples to avoid misleading IEx charlist display.

**Expected artifacts.** `examples/006-lists.exs`, with concise explanation beside the expressions. Also create and run `elixir examples/006-lists-failure.exs` for `hd([])`.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
elixir examples/006-lists.exs
```

**Baseline observations.** Head is 10, tail is `[20, 30]`, length is 3, and prepending 5 produces `[5, 10, 20, 30]` without changing the original.

**Changed input or failure.** For the empty list, `List.first([])` returns nil while a separate `hd([])` probe raises ArgumentError.

**Driver verification.** Run both cases and the failure companion. Trace the head/tail cells by hand beside the code; check that no claim treats list indexing or append as constant-time. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** A proper list is linked cons cells ending in `[]`; prepending shares the tail, while `++` traverses/copies its left spine. The empty list has no head. Mention an improper tail only to delimit the contract.

**Explicit exclusions.** Custom linked lists, recursive traversal, charlist conversion and timing benchmarks.

**Stop condition.** The list representation, preserved original, empty case and head failure can be replayed.
