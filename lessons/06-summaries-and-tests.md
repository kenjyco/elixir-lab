# 06 · Summaries, pipelines, and executable contracts

How can a transformation be stated clearly and checked repeatedly? In [Repetition as smaller problems](05-recursion-and-enum.md), we separated traversal from the callback that decides what to do with each element. We also gave an accumulator a meaning that remained true after each step. Now we will carry that idea through three levels: a summary that preserves meaning during traversal, composition that exposes value flow, and tests that preserve observable behavior when code changes.

The original specifications are [019: aggregation](../goals/019-aggregation.md), [020: pipelines](../goals/020-pipelines.md), and [021: repeatable tests](../goals/021-repeatable-tests.md). **Every shell command below is invoked from the `elixir-lab` repository root.** The Mix commands enter the existing `lab/` project in a subshell and put build output outside the checkout. There is no project generator or dependency-install step, and no source edits are needed.

## Give the summary a meaning before choosing its update

Suppose we want both the sum and the number of elements in `[2, 4, 6]`. A tuple `{sum, count}` can represent the two answers together. More importantly, it can represent the answers for the portion already visited. Our **invariant**, the statement preserved at every step, is:

> After visiting a prefix of the input, the first position is that prefix's sum and the second position is its element count.

Before the first visit, the visited prefix is empty. Its summary is `{0, 0}`. When the next number arrives, add it to the first position and add one to the second. This rule preserves both parts of the meaning, rather than merely producing a plausible final tuple.

[The aggregation script](../examples/019-aggregation.exs) binds this callback:

```elixir
step = fn number, {sum, count} ->
  next = {sum + number, count + 1}
  IO.inspect(next)
  next
end
```

The `fn` syntax builds on [Functions carry contracts and behavior](04-functions-and-closures.md). This anonymous function takes **two arguments**: an element, then the current accumulator. The comma separates the parameters; `{sum, count}` is one tuple pattern in the second parameter, not two more arguments. Matching that pattern makes the current totals available as local names.

`next` is a new tuple. Neither arithmetic nor tuple construction changes the old accumulator in place. The inspection exposes the new state, and the final expression `next` returns it. That final result is what the traversal will carry forward.

The script starts the traversal with:

```elixir
numbers = [2, 4, 6]
initial = {0, 0}
IO.inspect(initial)
summary = Enum.reduce(numbers, initial, step)
```

`Enum.reduce/3` takes the enumerable, an **explicit initial accumulator**, and a two-argument callback. It invokes the callback with the **element first, accumulator second**, then uses the returned value as the next accumulator. When traversal ends, it returns the last accumulator. There is no hidden sum, implicit count, or automatic tuple update.

| Element being visited | Accumulator before the call | Returned next accumulator |
| --- | --- | --- |
| `2` | `{0, 0}` | `{2, 1}` |
| `4` | `{2, 1}` | `{6, 2}` |
| `6` | `{6, 2}` | `{12, 3}` |

Thus the state trace is **`{0, 0} → {2, 1} → {6, 2} → {12, 3}`**. Returning `{12, 3}` does not change the caller's `initial`, which still refers to `{0, 0}`. This is the same explicit-state model as the previous chapter's recursive helper, with `Enum` supplying traversal.

### Empty means zero visits

On `[]`, `reduce/3` never calls `step`. It returns the supplied initial accumulator directly. `{0, 0}` is therefore both the starting summary and the finished summary of an empty input. It is an **identity** for this accumulation: starting from it introduces neither a spurious sum nor a spurious element.

Empty input is not a special failure requiring recovery. It follows from the invariant and zero callback visits. We do not compute a mean here: dividing the sum by the count would introduce a separate zero-denominator question that this summary does not need to answer.

Run from the repository root:

```sh
elixir examples/019-aggregation.exs
```

The opening four lines are the state trace. The next two show the returned `{12, 3}` and unchanged `{0, 0}`. The remaining checks compare the summary's sum with a library sum, count drinks, and exercise empty input:

```text
{0, 0}
{2, 1}
{6, 2}
{12, 3}
{12, 3}
{0, 0}
{12, 3}
12
true
2
1
true
{0, 0}
0
%{}
true
true
true
```

### Use the narrower operation when it already says what you mean

If only the total is needed, prefer `Enum.sum(numbers)`. It states summation directly; maintaining a count would add irrelevant state. Both this script's callback and `Enum.sum/1` support numeric elements, including floats. Neither is an input validator or numeric-string parser: nonnumeric elements cause `ArithmeticError`, not a returned error tuple.

For `[:tea, :tea, :coffee]`, the question is different: how often does each distinct value occur? `Enum.frequencies/1` already returns a map from elements to occurrence counts. Its elements need not be numbers. The script checks the tea count `2`, coffee count `1`, and equality with `%{tea: 2, coffee: 1}`. Map equality matters, not printed key order. Empty frequencies are `%{}`; the empty numeric sum is `0`.

Reduce is useful here because one callback expresses a combined sum/count summary in one traversal. Its generality is not a reason to manually implement every narrower library operation.

## Make composition read in transformation order

The previous chapter established what filtering and mapping do; [refer back to its Enum walkthrough](05-recursion-and-enum.md#let-enum-traverse-let-callbacks-decide-and-transform) for their element-level contracts. [The pipeline script](../examples/020-pipelines.exs) adds a final sum to that even-number selection and squaring recipe.

Its first form uses named intermediate values:

```elixir
numbers = [1, 2, 3, 4]
evens = Enum.filter(numbers, fn number -> rem(number, 2) == 0 end)
squares = Enum.map(evens, fn number -> number * number end)
intermediate_total = Enum.sum(squares)
```

The names expose meaningful stages: `[1, 2, 3, 4] → [2, 4] → [4, 16] → 20`. The remainder predicate requires integers, so this recipe's domain is narrower than general numeric summation.

The second form nests the calls:

```elixir
nested_total = Enum.sum(
  Enum.map(
    Enum.filter(numbers, fn number -> rem(number, 2) == 0 end),
    fn number -> number * number end
  )
)
```

Read it from the innermost call outward: filter first, map the result, sum that result. It avoids intermediate bindings but makes the reader move inward before following execution outward.

The third form presents the same dependency chain top to bottom:

```elixir
pipeline_total =
  numbers
  |> Enum.filter(fn number -> rem(number, 2) == 0 end)
  |> Enum.map(fn number -> number * number end)
  |> Enum.sum()
```

The **pipe operator**, `|>`, inserts the expression on its left as the **first argument** of the call on its right. The first stage is still `Enum.filter(numbers, callback)`. The second is `Enum.map(filtered_result, callback)`. The final `Enum.sum()` receives the preceding result as its only argument; the empty parentheses do not mean the rewritten call has zero arguments.

Piping does not change these functions' execution model. All three forms remain **eager and sequential**: filtering finishes its list before mapping begins, and mapping finishes its list before summation begins. The pipe does not fuse the separate traversals, eliminate their intermediate lists, defer computation, or create concurrent work. For large finite inputs those intermediate lists still matter; this small example establishes semantics, not a speed or memory advantage.

### Argument position is part of meaning

Addition would hide an argument-order mistake. Subtraction exposes it. The script defines `PipelineArithmetic.subtract(amount, deduction)` to return `amount - deduction`, then compares these exact calls:

```elixir
IO.inspect(10 |> PipelineArithmetic.subtract(3)) # 7
IO.inspect(PipelineArithmetic.subtract(10, 3))   # 7
IO.inspect(PipelineArithmetic.subtract(3, 10))   # -7
```

The pipe inserts `10` first, not last. It means `subtract(10, 3)`, which returns `7`, not `subtract(3, 10)`, which returns `-7`. Choose a pipe when the next function naturally accepts the incoming value first. Keep intermediate bindings when naming, inspecting, or reusing a stage makes the code clearer; an ordinary explicit call is also fine when the desired argument position is awkward.

Run from the repository root:

```sh
elixir examples/020-pipelines.exs
```

The complete output groups the baseline, changed all-odd input, and subtraction comparison:

```text
[2, 4]
[4, 16]
20
20
20
true
[]
[]
0
0
0
true
7
7
-7
```

For changed input `[1, 3]`, filtering keeps nothing, mapping `[]` returns `[]`, and summing it returns `0`. All three forms agree on both inputs. This boundary case follows the operations' empty identities; no branch had to invent a replacement result.

## Preserve worthwhile behavior in the shared project

We now have behavior worth reusing and checking: a list summary with an explicit empty identity. Rather than print results and manually compare them forever, [the reusable module](../lab/lib/lesson_021.ex) exposes `Lesson021.summarize/1`. Its contract deliberately narrows the earlier numeric domain to **proper lists of integers**. Numeric strings and even whole-valued floats are unsupported elements.

The existing `lab/` directory is the shared **Mix project**, the unit in which Mix manages compilation and repeatable commands. [Its configuration](../lab/mix.exs) contains:

```elixir
  use Mix.Project

  def project do
    [app: :elixir_lab, version: "0.1.0", deps: []]
  end
```

`use Mix.Project` supplies module setup that registers the project with Mix. `project/0` returns configuration as a **keyword list**: a list of two-element tuples with atom keys. For example, `[app: :elixir_lab]` is shorthand for `[{:app, :elixir_lab}]`. Here `app:`, `version:`, and `deps:` are keys, while the values have their own types. `deps: []` declares no external dependencies; ExUnit comes with Elixir. The next chapter will examine keyword lists more fully, including duplicate-key semantics. This small primer is enough to read the configuration now.

Files under `lib/` use `.ex` for reusable library source that Mix compiles into BEAM modules and recompiles when needed. `.exs` files are evaluated scripts: project configuration, examples, test setup, and tests use that convention here. Scripts and tests can still define modules; the distinction is their role, not a prohibition on module definitions.

`mix run` loads the existing project, compiles its library as needed, and evaluates the requested example in that context. Running this example with plain `elixir` alone would not automatically load the project library. Earlier standalone examples remain independent. [The ignore rules](../lab/.gitignore) cover accidental default builds and crash dumps; our replay commands instead direct builds outside the checkout.

### Make the integer boundary explicit

The reusable function begins with `def summarize(numbers) when is_list(numbers) do`. Other containers are outside this lesson's contract. The guard does not establish that every element is an integer, and `is_list/1` must not be read as validating proper list tails. The supported inputs are proper integer lists, not every term admitted by that guard.

Inside the function, this exact excerpt shows the successful callback clause:

```elixir
    Enum.reduce(numbers, {0, 0}, fn
      number, {sum, count} when is_integer(number) ->
        {sum + number, count + 1}
```

This is a new combination of familiar syntax: **one anonymous function with ordered clauses**, each taking two arguments. Patterns and an optional `when` guard precede `->`. The first matching clause whose guard succeeds supplies the result. For an integer element, it preserves the same sum/count invariant as before.

The fallback clause begins with `_noninteger, _accumulator ->` and executes:

```elixir
        raise ArgumentError, "expected an integer element"
```

Both `"4"` and `4.0` fail `is_integer/1`; neither is converted. `raise` stops normal return with an `ArgumentError` carrying that message. This differs from the earlier `{:error, reason}` convention: a tagged error is ordinary returned data; a raised exception interrupts the call unless handled. We need no general exception-handling framework to state or test this boundary.

Unlike the traced script, `summarize/1` does not print. It returns only the summary for supported inputs. [The Mix example](../lab/examples/021-repeatable-tests.exs) inspects baseline, empty, and opposite-integer results. Run from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/021-repeatable-tests.exs)
```

Its result lines are:

```text
{12, 3}
{0, 0}
{0, 2}
```

For `[-2, 2]`, cancellation changes the sum but not the count: two elements were visited even though their total is zero.

## Turn the contract into repeatable checks

[The test helper](../lab/test/test_helper.exs) calls `ExUnit.start()`. `mix test` loads that helper before loading the selected test file. In [the existing tests](../lab/test/021-repeatable-tests_test.exs), `use ExUnit.Case` prepares the test module and imports the test and assertion helpers, rather than computing a summary itself.

This is the baseline test:

```elixir
  test "summarizes the baseline integer list" do
    assert Lesson021.summarize([2, 4, 6]) == {12, 3}
  end
```

`test "description" do ... end` registers a named block to execute as a test. `assert expression` requires a truthy result. Here `==` compares the actual tuple on the left with the expectation on the right. A false comparison fails the test and reports both sides.

The omitted call parentheses in `use ExUnit.Case`, `test "description" do ... end`, `assert expression`, and `raise ArgumentError, "message"` are ordinary Elixir syntax. These setup and assertion constructs are macros, which can work with source expressions to register blocks or provide diagnostics. We only need their stated behavior here, not macro implementation details.

The other successful-result tests assert `{0, 0}` for `[]` and `{0, 2}` for `[-2, 2]`. The rejection tests use a different helper:

```elixir
  test "rejects a numeric string element" do
    assert_raise ArgumentError, fn -> Lesson021.summarize([2, "4"]) end
  end

  test "rejects even a whole-valued float element" do
    assert_raise ArgumentError, fn -> Lesson021.summarize([2, 4.0]) end
  end
```

`fn -> ... end` has **zero arguments**. Creating this function defers the summary call until `assert_raise` invokes it. That lets the helper observe the exception. It requires the stated exception class; returning normally or raising a different class fails the test. These assertions check `ArgumentError`, not its exact message or an incidental stack trace.

Run the focused tests from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/021-repeatable-tests_test.exs)
```

Expected summary: **`5 tests, 0 failures`**, exit status `0`. Compilation messages may appear when rebuilding, and seeds, timing, and test order are not fixed output. The existing full project suite has also been verified at **174 tests, 0 failures**. That wider result does not replace understanding these five assertions.

### Verification variation: a wrong expectation must fail

Starting from [the original baseline test](../lab/test/021-repeatable-tests_test.exs), an independent verification used a **private copied mini-project outside the checkout**. It changed only the expected `{12, 3}` to `{13, 3}`, then restored it. This is a verification variation, **not committed source and not an instruction to edit your authoritative checkout**.

| Expectation in the private copy | Reported comparison | Focused result |
| --- | --- | --- |
| Wrong `{13, 3}` | Left `{12, 3}`, right `{13, 3}` | `5 tests, 1 failure`; exit status `2` |
| Restored `{12, 3}` | Comparison succeeds | `5 tests, 0 failures`; exit status `0` |

The failed variation shows that the assertion rejects an incorrect expected sum instead of merely executing the function. The restored run confirms that no broken test is being carried forward. No learner mutation is needed to advance.

Passing tests support precisely the cases and properties asserted. These tests do not exhaust every integer list, validate every container, check the exception message, or prove that a reader has learned the model. The invariant supplies reasoning across supported traversals; the tests supply repeatable checks at selected observable boundaries. They complement rather than replace each other.

## Carry the meaning forward

The versioned contracts for [reduce](https://hexdocs.pm/elixir/1.19.5/Enum.html#reduce/3), [sum](https://hexdocs.pm/elixir/1.19.5/Enum.html#sum/1), [frequencies](https://hexdocs.pm/elixir/1.19.5/Enum.html#frequencies/1), [the pipe operator](https://hexdocs.pm/elixir/1.19.5/Kernel.html#%7C%3E/2), and [ExUnit assertions](https://hexdocs.pm/ex_unit/1.19.5/ExUnit.Assertions.html) expand the library rules used here.

The connected model is simple: give the accumulator a meaning, start with a state that satisfies it, and return a new state that preserves it on every visit. Prefer specialized operations when they already express the desired summary. Choose intermediates, nesting, or pipes to make ordinary call dependencies readable—not to change their execution model. Then use the shared project and explicit assertions to preserve the supported results and failure boundary repeatedly.

The next chapter, **Choosing collections and structs**, asks which data representation makes the intended operations and constraints clear.

---

[Previous: 05](05-recursion-and-enum.md) · [Course](README.md) · [Next: 07](07-collection-choices.md)
