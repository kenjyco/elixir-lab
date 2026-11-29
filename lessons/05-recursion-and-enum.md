# 05 · Repetition as smaller problems

How does repetition work without a mutable loop counter, and when can `Enum` handle it? In [Functions carry contracts and behavior](04-functions-and-closures.md), a call selected the first clause whose patterns matched and whose guard was true. That same selection rule can choose between doing another step and stopping. No new looping mechanism is needed: a function can call itself with a smaller problem.

Take two questions from [Chapter 02](02-shapes-and-matching.md) into the examples. What remains after taking the head of a list? If each new head goes onto the front of a second list, which end will hold the first element we visited?

Run each standalone script from the repository root. The tables below are hand traces. The output blocks next to the commands show what the scripts actually print.

## Clause selection makes repetition stop—or continue

**Recursion** means solving a problem using another call to the same function. A **base case** supplies an answer without making another recursive call. A recursive clause handles a larger case by calling the function on a smaller one.

Before reading the first definition, notice a compact body syntax. After a function's parameters and optional guard, `, do: expression` is shorthand for a `do`/`end` body containing that expression. It still returns the body's result. It does not change clause selection or make a different kind of function.

These are the consecutive function definitions in [the sum script](../examples/016-recursion.exs), inside its module:

```elixir
  def sum(0), do: 0

  def sum(n) when is_integer(n) and n > 0 do
    n + sum(n - 1)
  end

  def sum(n) when is_integer(n) and n < 0, do: {:error, :negative}
  def sum(_n), do: {:error, :not_integer}
```

Try `RecursiveSum.sum(3)` and `RecursiveSum.sum(-1)` on paper. Which one calls itself again? For the other, identify the value that goes straight back to the caller.

They belong to `RecursiveSum`. The calculation is intended for small nonnegative integers: sum from the supplied integer down to 1, with zero returning zero. Clause selection enforces the boundary:

| Input | Selected clause | Result or next action |
| --- | --- | --- |
| `0` | Literal base pattern | Return `0` immediately |
| Positive integer | Integer guard and `n > 0` | Add `n` to `sum(n - 1)` |
| Negative integer | Integer guard and `n < 0` | Return `{:error, :negative}` |
| Any remaining value | Fallback variable pattern | Return `{:error, :not_integer}` |

The fallback includes `3.0`: numeric equality with an integer is not an integer-type check, and the literal `0` pattern does not match `0.0`. The negative clause rejects `-1` **before recursion**, rather than trying to subtract toward zero from below it. The returned tuples are ordinary values, not exceptions.

Inside this module, `sum(n - 1)` calls the same named function again. Each new call goes through clause selection afresh. The current `n` is not decremented in place. Evaluating `n - 1` computes a new integer to pass as the next call's argument; the caller retains its own immutable argument value.

For `sum(3)`, the downward half of the reasoning is:

| Call | Selected behavior | Work waiting for its result |
| --- | --- | --- |
| `sum(3)` | Call `sum(2)` | Add `3` |
| `sum(2)` | Call `sum(1)` | Add `2` |
| `sum(1)` | Call `sum(0)` | Add `1` |
| `sum(0)` | Return `0` | No recursive work |

At zero the downward calls stop. Before following the return trace, work back to the first caller. Does reaching zero make the whole expression worth zero?

Reaching zero is only half the trace. The returned value then travels back through the waiting additions:

```text
sum(0) returns 0
sum(1) returns 1 + 0 = 1
sum(2) returns 2 + 1 = 3
sum(3) returns 3 + 3 = 6
```

Each caller needs the recursive result before its own addition can finish. This is why tracing only `3 → 2 → 1 → 0` does not explain the final answer. That sequence explains progress; the returning values explain how the result is assembled.

A base case alone does not establish termination. We also need a **decreasing measure**: a nonnegative quantity that becomes smaller on every recursive step. Here it is the positive integer `n`, reduced by exactly one until it reaches zero. The guard admits only the values for which that argument applies. A recursive call with the same argument would not make progress, even with a zero clause present elsewhere. This reasoning establishes a finite call chain for the supported integers, not a practical promise of sufficient resources for arbitrarily large inputs. The example deliberately stays small.

Run from the repository root:

```sh
elixir examples/016-recursion.exs
```

The complete output is:

```text
6
3
0
10
{:error, :negative}
{:error, :not_integer}
{:error, :not_integer}
{6, 6}
{10, 10}
```

The first two lines are the result for `n = 3` and the still-unchanged caller's `n`. Zero stops immediately. Changing the input to `4` adds one step and returns `10`. The next three calls use `-1`, `3.0`, and `"3"`, respectively; none enters the recursive chain.

> See official docs on: [Function clauses](https://hexdocs.pm/elixir/1.19.5/Kernel.html#def/2), [Integer guards](https://hexdocs.pm/elixir/1.19.5/Kernel.html#is_integer/1), [Recursion](https://hexdocs.pm/elixir/1.19.5/recursion.html).

### Sum with the library, without losing the zero boundary

An **enumerable** is a collection `Enum` knows how to traverse. Lists and integer ranges both qualify. A range describes an integer sequence rather than constructing a list literal. The syntax `first..last` includes both endpoints: `1..3` visits `1`, `2`, and `3`, and `1..1` contains one value.

`Enum.sum(1..3)` adds `1`, `2` and `3` to give `6`. Summing a collection containing a nonnumeric element raises `ArithmeticError`. Compare the recursive and library results in the script:

```elixir
IO.inspect({RecursiveSum.sum(3), Enum.sum(1..3)})
IO.inspect({RecursiveSum.sum(4), Enum.sum(1..4)})
```

These comparisons are for **positive** inputs. Do not extend the notation mechanically to zero: `1..0` is descending, not empty, and visits `1` then `0`. Implicit descending ranges are deprecated; intentional descent uses an explicit negative step. Our zero sum instead has an explicit answer, `0`. Inclusive endpoints and direction are part of the range contract, not guesses based on how many repetitions we wanted.

For ordinary summing, use `Enum.sum`. Tracing the recursive version lets you see which clause runs, how the input shrinks and which additions still have to finish.

> See official docs on: [Summing an enumerable](https://hexdocs.pm/elixir/1.19.5/Enum.html#sum/1), [Inclusive ranges](https://hexdocs.pm/elixir/1.19.5/Range.html).

## Make list progress and state explicit

A proper list ends in `[]`. The pattern `[head | tail]` exposes one head and the remaining tail, so a traversal can remove exactly one head from its remaining problem on each call. The domain of [the doubling script](../examples/017-list-traversal.exs) is **short proper numeric lists**, including the empty list; elements may be integers or floats.

An **accumulator** is an extra argument carrying the result built so far. Read the public entry point and the private `defp` clauses together. In a call to `accumulate`, the first argument is what remains to visit and the second is what we carry.

```elixir
  def double(list) do
    accumulate(list, [])
  end
```

Here are the two clauses that receive those arguments. In a body, `[value | acc]` builds a list by putting one new value at the front.

```elixir
  defp accumulate([], acc) do
    Enum.reverse(acc)
  end

  defp accumulate([head | tail], acc) do
    accumulate(tail, [head * 2 | acc])
  end
```

The `defp` helper is private to the module. The empty-list pattern is its base case. The other pattern supplies `head` for the multiplication and `tail` for the smaller problem. As Chapter 02 showed, a head/tail pattern alone does not validate a proper list. These functions are not validators: a nonnumeric head raises `ArithmeticError` at multiplication, while a non-list or an improper final tail eventually has no matching clause and raises `FunctionClauseError`.

Start with `[10, 20, 30]` and `[]`. After two calls that consume a head, which element is at the front of the accumulator? If the empty clause returned that accumulator directly, what would the caller see?

We can describe every supported intermediate state with an **invariant**, a statement that remains true from one call to the next: **the accumulator is the doubled already-visited prefix, in reverse order**. Initially no elements have been visited, so `[]` satisfies it. Each step doubles the next head and prepends that result, placing the newest visited value first.

Here is the exact state sequence for the actual baseline input `[10, 20, 30]`:

| Remaining input argument | Accumulator argument |
| --- | --- |
| `[10, 20, 30]` | `[]` |
| `[20, 30]` | `[20]` |
| `[30]` | `[40, 20]` |
| `[]` | `[60, 40, 20]` |

At the base clause, `Enum.reverse([60, 40, 20])` returns `[20, 40, 60]`. Each new value went onto the front of the accumulator, so reversing once restores the input order.

Neither prepending nor reversing mutates the original input. Each helper invocation receives new immutable argument values. Removing a head from the *remaining problem* means passing its tail, not deleting a cell from the caller's list. Prepending is the cheap front construction already explained in Chapter 02; it also explains why an order-restoring step is needed.

### Tail position versus a waiting cons

A call is in **tail position** when its result is the caller's result with no further work waiting afterward. The call back into `accumulate` is in tail position because multiplication and prepend construction happen before the next invocation, and the caller has nothing to do with the returned value. The reverse happens in the base clause, not once for every returning recursive call.

The same script supplies a body-recursive comparison. This exact excerpt includes its preceding comment:

```elixir
  # Readable body recursion builds the result in input order directly.
  def body_double([]), do: []

  def body_double([head | tail]) do
    [head * 2 | body_double(tail)]
  end
```

In `body_double([head | tail])`, what must the caller still construct after `body_double(tail)` returns?

Here each caller waits to construct its result's cons cell after obtaining the transformed tail. For the baseline, the pending constructions are `[20 | ...]`, `[40 | ...]`, and `[60 | ...]`. Returns build `[] → [60] → [40, 60] → [20, 40, 60]`. This recursive call is not in tail position, just as the earlier sum had pending additions.

> See official docs on: [Reversing a list](https://hexdocs.pm/elixir/1.19.5/Enum.html#reverse/1), [Mapping an enumerable](https://hexdocs.pm/elixir/1.19.5/Enum.html#map/2).

Tail recursion is a technique, not a rule that the function is always faster or always uses less memory than body recursion or `Enum`. The accumulator version still constructs result cells and performs a reverse. Neither this tiny fixture nor the tail-position observation is a benchmark or a universal physical-memory guarantee.

The script compares the accumulator version, the body-recursive version and `Enum.map`, which walks the list and calls a function once per element. The comparison helper uses this ordinary library transformation:

```elixir
    mapped = Enum.map(input, fn number -> number * 2 end)
```

For the changed input `[10, 20, 10]`, predict whether the three results still agree and how many doubled tens each contains.

Run from the repository root:

```sh
elixir examples/017-list-traversal.exs
```

The complete output is:

```text
{[20, 40, 60], [20, 40, 60], [20, 40, 60], true}
[10, 20, 30]
{[], [], [], true}
{[20], [20], [20], true}
{[20, 40, 20], [20, 40, 20], [20, 40, 20], true}
```

Each tuple contains `{accumulated, body, mapped, all_three_equivalent?}`. `Enum.map` walks `input` and calls `fn number -> number * 2 end` for each element. This callback—the function called by the traversal—accepts one element and returns its doubled value. Mapping produces one output element per input element in enumeration order. The helper checks exact equality with `===`, including order.

The unchanged original is printed separately. Empty input reaches the base clauses immediately and maps to `[]`; a singleton takes one recursive step and returns `[20]`. Duplicates give `[20, 40, 20]`, not a sorted or deduplicated list. Two occurrences of `10` each get an output occurrence. For this task, `Enum.map` expresses the transformation without making us maintain recursive progress and accumulator ordering ourselves.

## Let Enum traverse; let callbacks decide and transform

[The Enum script](../examples/018-enum-transform.exs) selects even integers and then squares only the selected values. A **filter** decides which original values remain; a **map** decides the output value corresponding to each input value. They are different contracts, even though both accept callbacks.

The selection callback uses `rem(number, 2)` to get the remainder after integer division by two. Read the comparison with zero as a yes-or-no question about each element.

```elixir
original = [1, 2, 3, 4]
evens = Enum.filter(original, fn number -> rem(number, 2) == 0 end)
```

`rem(dividend, divisor)` computes the remainder of integer division. Both arguments must be integers and the divisor must be nonzero; otherwise it raises `ArithmeticError`. The supported inputs here contain integers, and the fixed divisor is `2`. Comparing the remainder with `0` returns a boolean: `true` for an even integer, `false` for an odd one. These callbacks do not validate arbitrary input values.

When the callback returns `true` for `2`, which value goes into the result list? Use your answer to predict what the following map will receive.

The filter tests each number in `original` and keeps that number whenever the callback returns a truthy value. Only `false` and `nil` are falsey; even `0` is truthy. Our callback returns booleans, but filtering does not replace the element with that boolean. Thus the result is `[2, 4]`, not `[true, true]`. Nor would returning a different number transform the stored value: a truthy number would merely keep the original.

The subsequent mapping call is:

```elixir
squares = Enum.map(evens, fn number -> number * number end)
```

This time the callback's return value *is* the output element. Visiting `2` produces `4`; visiting `4` produces `16`. Mapping has no rule to drop an element because its result equals another result, or because its result is falsey. It produces one result for every input occurrence.

These are **eager**, separate phases: each call completes its work before returning. Filtering visits `1`, `2`, `3`, `4` and finishes `[2, 4]` before the map call begins. Mapping then visits `2`, `4` and constructs `[4, 16]`. The callbacks do not interleave between phases, and `IO.inspect` does not trigger deferred traversal. There is no caching of callback results: duplicate occurrences each get their own callback application.

Try the two changed lists, `[1, 3, 5]` and `[2, 2]`. Count the calls to the squaring function in each case. Then look for that many elements in the second line of each three-line output group.

Run from the repository root:

```sh
elixir examples/018-enum-transform.exs
```

The complete output is:

```text
[2, 4]
[4, 16]
[1, 2, 3, 4]
[]
[]
[1, 3, 5]
[2, 2]
[4, 4]
[2, 2]
[2, 4]
[4, 16]
1..4
```

Each three-line group shows the filtered result, mapped result, and retained original. For all-odd `[1, 3, 5]`, filtering returns `[]`; mapping that empty result makes no callback calls and returns `[]`. For `[2, 2]`, both original occurrences survive, and each maps to `4`, producing `[4, 4]`. Neither operation sorts, deduplicates, or mutates its input.

The last group uses `1..4`, a finite inclusive ascending range. It visits the same four integers as the baseline list, so the results agree. The range itself remains `1..4`; filtering it and mapping the selected values both produce lists. We need no knowledge of traversal internals to use either kind of enumerable.

Ordinary `Enum` is the practical solution here. No custom stopping or traversal rule is required. These eager calls construct intermediate and final lists, so the small finite examples are not a bounded-memory recipe for arbitrarily large collections. We have established semantics, not a speed advantage.

> See official docs on: [Filtering](https://hexdocs.pm/elixir/1.19.5/Enum.html#filter/2), [Mapping](https://hexdocs.pm/elixir/1.19.5/Enum.html#map/2), [Integer remainder](https://hexdocs.pm/elixir/1.19.5/Kernel.html#rem/2), [Ranges](https://hexdocs.pm/elixir/1.19.5/Range.html).

## Carry the model forward

Keep three questions separate: **Which clause runs? What gets smaller? What work remains after the recursive call?** For sums, an integer decreases and additions wait. For proper-list traversal, one head disappears from the remaining argument per call. The accumulator holds a reversed doubled prefix, then one reverse restores order. For ordinary transformations, `Enum` handles traversal while callbacks express selection or one-output-per-element behavior, preserving ordered-list multiplicity.

What if the result we carry needs only two numbers, regardless of how many elements we visit? In [Chapter 06](06-summaries-and-tests.md) the callback will update a running sum and count, and the caller will receive a single tuple.

---

[Previous: 04](04-functions-and-closures.md) · [Course](README.md) · [Next: 06](06-summaries-and-tests.md)
