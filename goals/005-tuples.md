# 005 · Group fixed-position values in tuples

**Outcome and question.** How can a small fixed-shape value carry both a tag and some data?

**Prerequisites.** [004](004-atoms.md). Atoms, strings, numbers, bindings and module/function call notation.

**Dispatch gate.** Core

**Language and library.** Tuple syntax `{...}`; `tuple_size/1`, `elem/2`, `put_elem/3`; `Tuple` documentation.

**Permitted scope.** Construct a pair such as `{:ok, "tea"}` and inspect positions 0 and 1. This is manually constructed data, not yet a fallible library call. Retain the original when making an updated tuple.

**Expected artifacts.** `examples/005-tuples.exs`, with concise explanation beside the expressions. Also create and run `elixir examples/005-tuples-failure.exs` for the invalid index.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
elixir examples/005-tuples.exs
```

**Baseline observations.** Size is 2, element 0 is `:ok`, element 1 is `"tea"`; updating index 1 to `"coffee"` produces a new pair while the original remains unchanged.

**Changed input or failure.** Use `{:ok, ""}` to show that an empty payload is still a two-element tuple. In a separate failing script, access index 2 and observe ArgumentError.

**Driver verification.** Compare all positions and both old/new tuples. Run the failure companion separately and require nonzero status with ArgumentError, without depending on stack-trace line numbers. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Tuple positions are zero-based and shape carries meaning by convention. A tag does not enforce a type or automatically handle failure. Positional access is useful, but destructuring will often be clearer.

**Explicit exclusions.** Maps, custom records, nested result protocols and exception recovery.

**Stop condition.** Construction, immutable update, empty payload and invalid-position failure are all visible.
