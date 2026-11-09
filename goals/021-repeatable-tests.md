# 021 · Put reusable behavior under Mix and ExUnit

**Outcome and question.** How do we keep a reusable summary correct as inputs and implementation change?

**Prerequisites.** [019](019-aggregation.md), [020](020-pipelines.md). Modules, public functions, pure aggregation, composition and expected outcomes.

**Dispatch gate.** Core

**Language and library.** Mix project conventions; `.ex` versus `.exs`; ExUnit `test`, `assert`, `assert_raise`; `mix test` and `mix run`.

**Permitted scope.** Create one dependency-free Mix project at `lab/` without a nested Git repository or supervision tree. Extract the sum/count behavior into a module and test its supported domain: lists of integers. Reject a noninteger element with ArgumentError. Explain use Mix.Project, use ExUnit.Case, keyword configuration as atom-key tuple lists, test blocks and the minimal raise/assert_raise syntax as used; remove irrelevant generated examples. Full keyword semantics and exception handling follow in Goals 023 and 026.

**Expected artifacts.** `lab/lib/lesson_021.ex`, `lab/examples/021-repeatable-tests.exs`, and `lab/test/021-repeatable-tests_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021. In addition to the per-goal artifacts, create only necessary `lab/mix.exs`, `lab/test/test_helper.exs`, and ignore rules. Use `deps: []`; do not create a new repository. No Mix project is created during Stage B.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/021-repeatable-tests.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/021-repeatable-tests_test.exs)
```

**Baseline observations.** The example reports `{12, 3}` for `[2, 4, 6]`; tests verify that result and `{0, 0}` for empty input.

**Changed input or failure.** `[-2, 2]` produces `{0, 2}`; `[2, "4"]` raises ArgumentError. Deliberately change the expected baseline sum in a temporary test edit to prove the test fails, then restore it.

**Driver verification.** Run the example, focused tests and full mix test. Verify a deliberate wrong expectation causes failure before restoration. Direct build output outside the checkout; no dependency installation is required. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** A project provides compilation and repeatable execution; assertions encode observable contracts. Green tests support those contracts, not a claim that the owner has learned them. This project is shared by later lessons but earlier scripts stay independently runnable.

**Explicit exclusions.** Dependencies, Phoenix, a generic harness, application processes, formatter churn in earlier examples and deployment.

**Stop condition.** A clean invocation compiles the module, runs the example and passes meaningful tests after the negative control is restored.
