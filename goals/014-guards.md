# 014 · Refine patterns with permitted guards

**Outcome and question.** How can a clause accept only nonnegative integer quantities?

**Prerequisites.** [013](013-clauses.md). Function clauses, numeric comparison and type predicates.

**Dispatch gate.** Core

**Language and library.** `when`, `is_integer/1`, comparison and boolean guards; documented guard restrictions.

**Permitted scope.** Implement a quantity classifier with a guarded success clause and an explicit rejection clause. Contrast a valid guard with an ordinary helper that cannot run in guard context.

**Expected artifacts.** `examples/014-guards.exs`, with concise explanation beside the expressions. Create and run `elixir examples/014-guards-invalid.exs` as the intentionally invalid companion.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
elixir examples/014-guards.exs
```

**Baseline observations.** 0 and 3 return `{:ok, 0}` and `{:ok, 3}`; -1 and `"3"` return `{:error, :invalid_quantity}`. Guard failure continues clause selection.

**Changed input or failure.** An isolated invalid-source companion calls a locally defined helper in a guard and fails compilation; the corrected ordinary-body alternative remains in the working example.

**Driver verification.** Run boundary inputs, then require nonzero compilation status and a diagnostic identifying the disallowed guard call. Do not match exact compiler formatting. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Guards are a restricted, predictable subset of expressions. They refine pattern dispatch; arbitrary side effects and local function calls are not permitted. A failed guard can fall through instead of raising like a body expression.

**Explicit exclusions.** Custom guard macros, optimization folklore and exhaustive guard catalogues.

**Stop condition.** Boundary behavior works and the prohibited helper call has an observed compiler rejection.
