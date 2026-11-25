# 04 · Functions carry contracts and behavior

How do functions state supported inputs and carry behavior as data? In [Chapter 03](03-keys-and-case.md), the same three `case` clauses appeared each time we turned a lookup into a message. What if each caller could supply just its input and get the selected result back? A named function lets us put that decision in one place.

A function’s **contract** tells its caller which inputs it supports, which values it can return, and how a call can fail. We’ll read one contract from a pair of definitions, another from argument patterns, and finally one that takes an operation as its input.

**Every shell command below runs from the `elixir-lab` repository root**, with each script in a fresh process. Run the three intentional failures separately; no source edits or earlier script executions are needed.

## Give an operation a name and explicit inputs

Read this excerpt from the [functions script](../examples/012-functions.exs) from the outside in. `defmodule` names a group of functions. Inside it, `def` names a public function that callers can use. The names in parentheses stand for the arguments a caller supplies. Each `do` opens a body and its matching `end` closes it.

```elixir
defmodule Goal012Math do
  def add(first, second) do
    first + second
  end

  def add(first, second, third) do
    first + second + third
  end
end
```

In `Goal012Math.add(2, 3)`, the dot selects a function from the module. Its two parameters get local bindings to `2` and `3`. Just as a selected `case` body returns its last expression, this call returns the value of `first + second`.

The module dot in `Goal012Math.add(...)` selects a named public function. Its full identity includes **module, name, and arity**, where arity is the argument count:

| Function identity | Arguments | Body's result |
| --- | --- | --- |
| `Goal012Math.add/2` | Two numbers | Their sum |
| `Goal012Math.add/3` | Three numbers | Their sum |

These are two distinct functions, not two clauses of one function. The `/2` and `/3` notation identifies arity; it is not division. Neither definition creates `add/1`.

Named function bodies have their own lexical scope—the region of source in which a binding is available. They do not read arbitrary local bindings from their callers. Pass needed values explicitly. A caller's variable need not have the same name as the corresponding parameter, and binding a parameter does not mutate the caller's value.

A `.exs` file can both define a module and call its functions during one execution. There is no need to compile a separate file manually for these scripts. The expressions after the module definition make the calls and inspect the results.

The same file makes these calls. Predict the two sums and the values the caller can still inspect. When only `first` is rebound to `-2`, which printed lines will change?

```elixir
first = 2
second = 3
third = 4
IO.inspect(Goal012Math.add(first, second))
IO.inspect(Goal012Math.add(first, second, third))
IO.inspect({first, second, third})
```

Run from the repository root:

```sh
elixir examples/012-functions.exs
```

The complete output is:

```text
5
9
{2, 3, 4}
1
5
{-2, 3, 4}
```

The first group calls both functions with starting inputs `2`, `3`, and `4`, then displays those retained inputs. The second group rebinds only the caller's `first` to `-2`: the sums become `1` and `5`, and the caller retains `{-2, 3, 4}`. Computing a result did not change any input.

These addition bodies support numbers; they do not check other types before using `+`. Supplying an unsuitable value can raise `ArithmeticError` in the body. A function's presence is not proof that every possible argument is valid.

`defp` instead defines a **private function**, accessible only within its defining module. Use it for a meaningful internal step that callers should not invoke directly; this small sum needs no extra helper. An external call to a private function raises `UndefinedFunctionError`, just as an unavailable public function does.

> See official docs on: [Defining a module](https://hexdocs.pm/elixir/1.19.5/Kernel.html#defmodule/2), [Public functions](https://hexdocs.pm/elixir/1.19.5/Kernel.html#def/2), [Private functions](https://hexdocs.pm/elixir/1.19.5/Kernel.html#defp/2).

### A familiar name does not repair a missing arity

[The independent failure companion](../examples/012-functions-failure.exs) defines the same two functions, then attempts:

```elixir
Goal012Math.add(2)
```

Trace where this call stops. Which part of its function identity rules out both definitions before execution reaches `+`?

Run this **separately**, from the repository root, as an intentional nonzero run:

```sh
elixir examples/012-functions-failure.exs
```

Expect a nonzero exit. On Elixir 1.19.5 the process exited 1 and reported **`UndefinedFunctionError`** on stderr. The module exists and the name `add` appears in it, but the requested public `add/1` does not exist. Elixir does not select `add/2` and invent a missing argument. This fails at function lookup, before any addition body can run.

## Move pattern decisions to the boundary

The next step is not to make callers destructure everything themselves. Parameters can be patterns, just like the left side of `=` or a `case` clause. [The clauses script](../examples/013-clauses.exs) defines:

```elixir
defmodule Goal013Shapes do
  def describe([]) do
    :empty
  end

  def describe([head | _tail]) do
    {:head, head}
  end

  def describe({:ok, value}) do
    {:value, value}
  end
end
```

Here all three definitions have the same name **and arity**. They are three **clauses of one function**, `Goal013Shapes.describe/1`. On a call, argument patterns are tried in source order. The first matching clause runs, with the pattern's variables bound for its body. Skipping a nonmatching pattern is normal dispatch, not a failed direct `=` match.

Read the supported shapes precisely:

- `[]` accepts the empty list and returns `:empty`.
- `[head | _tail]` requires a first cons cell, binds its first element, and returns `{:head, head}`. `_tail` marks the remaining part as intentionally unused.
- `{:ok, value}` requires exactly two tuple positions and the literal tag `:ok`, then returns the payload under the new tag `:value`.

As [Chapter 02](02-shapes-and-matching.md) established, head/tail matching does **not** validate a proper tail. This clause accepts a first cons cell even if the final tail is not `[]`. Nothing in this body traverses that tail. Nor do the variable patterns require numeric payloads: the tuple clause accepts `nil` as readily as an integer. Shape checking and payload-type validation are separate requirements.

The three patterns here do not overlap, so their relative order does not change these results. With overlapping patterns, order matters: a plain variable parameter would accept every argument and, if placed first, hide all later clauses. There is deliberately no blanket fallback in this example.

The script compares this reusable boundary with the same decision written as a `case`. One exact comparison is:

```elixir
input = [20]
case_result =
  case input do
    [] -> :empty
    [head | _tail] -> {:head, head}
    {:ok, value} -> {:value, value}
  end
IO.inspect({Goal013Shapes.describe(input), case_result})
```

For `[20]`, what values bind to `head` and `_tail`, and what will each half of the printed pair contain? Compare that with the earlier two-element list in the same file.

Run from the repository root:

```sh
elixir examples/013-clauses.exs
```

Each line contains `{function_result, case_result}`:

```text
{:empty, :empty}
{{:head, 10}, {:head, 10}}
{{:value, 12}, {:value, 12}}
{{:head, 20}, {:head, 20}}
```

A one-element list still has a head; its tail is `[]`. Both forms return `{:head, 20}`. Use `case` for a decision inside an expression, and function clauses to expose supported argument shapes at a reusable boundary.

> See official docs on: [Function clauses](https://hexdocs.pm/elixir/1.19.5/Kernel.html#def/2), [Case expressions](https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#case/2).

### An existing function can still reject an argument

[The unsupported-shape companion](../examples/013-clauses-failure.exs) defines the same function and calls `Goal013Shapes.describe(:unexpected)`. Count the argument and then try each pattern. At which of those two steps does the call run out of choices? Run the companion separately.

```sh
elixir examples/013-clauses-failure.exs
```

Expect a nonzero exit. Here stderr reported **`FunctionClauseError`** and the process exited 1. Unlike the wrong-arity probe, `describe/1` exists. Its clauses simply accept none of this argument's shape. This is the function-boundary counterpart of exhausting a `case`, whose exception was `CaseClauseError`; it is not an `UndefinedFunctionError`.

## Refine a matching shape with a guard

A variable parameter accepts any term. To accept only nonnegative integer quantities, [the guards script](../examples/014-guards.exs) uses `when` to attach a condition to a pattern. Read `is_integer(quantity)` as a yes-or-no question about type. Both it and the lower-bound check must succeed to enter the first body.

```elixir
  def classify(quantity) when is_integer(quantity) and quantity >= 0 do
    {:ok, quantity}
  end

  def classify(_quantity) do
    {:error, :invalid_quantity}
  end
```

`when` introduces a **guard**, an extra condition on a pattern match. The full selection rule is now: **choose the first clause whose patterns match and whose guard evaluates to `true`**. If its pattern matches but its guard fails, continue trying later clauses. The second clause deliberately accepts anything the first rejects and returns an ordinary error tuple.

`is_integer(quantity)` checks type. `quantity >= 0` checks the lower bound. `and` short-circuits: when the left result is `false`, the right expression is not evaluated. Here the predicate supplies a boolean left operand and the comparison supplies a boolean right result. As Chapter 01 explained, ordinary `and` requires a boolean left operand; a nonboolean left operand in a body raises `BadBooleanError`.

Guards permit a restricted set of expressions, including type checks such as `is_integer(quantity)`, comparisons, arithmetic, and boolean operations. They are not a place for arbitrary helper calls or side effects. An allowed guard expression that would raise instead makes the guard fail; dispatch can proceed to another clause. In an ordinary body, the corresponding expression can raise normally. Our quantity guard uses safe checks, so its rejection cases do not demonstrate a guard exception; they demonstrate false conditions and fallthrough.

> See official docs on: [Guard expressions](https://hexdocs.pm/elixir/1.19.5/Kernel.html#module-guards), [Integer predicate](https://hexdocs.pm/elixir/1.19.5/Kernel.html#is_integer/1), [Short-circuit and](https://hexdocs.pm/elixir/1.19.5/Kernel.html#and/2), [Term comparison](https://hexdocs.pm/elixir/1.19.5/Kernel.html#%3E=/2).

### Reuse an ordinary helper in a body, not a guard

The working module also contains this exact alternative:

```elixir
  def valid_quantity?(quantity) do
    is_integer(quantity) and quantity >= 0
  end

  def classify_in_body(quantity) do
    case valid_quantity?(quantity) do
      true -> {:ok, quantity}
      false -> {:error, :invalid_quantity}
    end
  end
```

The trailing `?` in `valid_quantity?` is a naming convention for a predicate. It does not force the function to return a boolean. This particular body returns booleans because its expressions do so, and the `case` relies on that behavior.

Calling the helper in an ordinary function body is legal. It lets the body decide what to return after validation. This is useful when validation needs reusable ordinary code or operations unavailable in guards. It does not extend the guard expression set, nor does it suppress exceptions from arbitrary body operations.

Predict the two results for `3.0`. What does the comparison `3.0 >= 0` return on its own, and which body will the guarded function select?

Run from the repository root:

```sh
elixir examples/014-guards.exs
```

The first five lines compare `{guarded_result, body_result}`; the final two expose the inadequate comparisons alone:

```text
{{:ok, 0}, {:ok, 0}}
{{:ok, 3}, {:ok, 3}}
{{:error, :invalid_quantity}, {:error, :invalid_quantity}}
{{:error, :invalid_quantity}, {:error, :invalid_quantity}}
{{:error, :invalid_quantity}, {:error, :invalid_quantity}}
true
true
```

In order, the paired inputs are `0`, `3`, `-1`, `"3"`, and `3.0`. The zero boundary is accepted, the negative integer fails the bound, and the string and float fail the integer predicate. Both implementations preserve the same result contract.

Why not use just `quantity >= 0`? Elixir comparisons can order terms of different types. The string `"3"` orders above a number, and the float `3.0` is also greater than or equal to zero. Both comparisons return `true`, but neither value is an integer quantity. The predicate is part of the contract, not decorative caution.

[The invalid-source companion](../examples/014-guards-invalid.exs) attempts to place the ordinary helper call after `when`:

```elixir
  def classify(quantity) when valid_quantity?(quantity) do
    {:ok, quantity}
  end
```

The companion defines the helper but never calls `classify/1`. Can the process reach the point where it could accept a quantity?

Run **separately**, from the repository root, as an intentional nonzero compilation:

```sh
elixir examples/014-guards-invalid.exs
```

Expect a nonzero exit during compilation. The observed process exited 1. Its stderr named the local call and ended with **`CompileError`**. The diagnostic identifies the prohibited local `valid_quantity?/1` call inside a guard. No invocation of `classify/1` is needed: the definition itself cannot compile. This is not a guard returning `false`, nor a runtime `FunctionClauseError`.

Keep the failure stages distinct:

| Probe | What cannot proceed? | Observed category |
| --- | --- | --- |
| `add(2)` | Lookup of public `add/1` | `UndefinedFunctionError` |
| `describe(:unexpected)` | Clause selection in existing `describe/1` | `FunctionClauseError` |
| Local helper after `when` | Compilation of the definition | Guard diagnostic and `CompileError` |

## Make behavior itself an argument

So far callers have passed data to named functions. Functions can also be values: bound to names, passed as arguments, and invoked later. In [the closures script](../examples/015-closures.exs), read `fn number -> expression end` as “make a function that takes one argument called `number` and returns the expression.” Creating that value leaves the calculation for a later call.

```elixir
increment = 2
old_adder = fn number -> number + increment end
increment = 10
```

`fn` begins an **anonymous function**, a function value without a module function name. `number` is its parameter; `->` separates the parameter pattern from the body; `end` closes it. Evaluating this expression creates a function value and binds it to `old_adder`. It does not yet add anything.

The body uses both its future argument and a nearby binding, `increment`. A **closure** is a function together with access to its lexical environment: bindings available where it was created.

To invoke a function value held in a variable, use `old_adder.(3)`. The dot immediately before parentheses matters:

| Syntax | Meaning |
| --- | --- |
| `Goal015Arithmetic.double(3)` | Call a named module function |
| `old_adder.(3)` | Invoke the function value bound to `old_adder` |

The script's module defines the following two-call recipe in this excerpt:

```elixir
  def apply_twice(operation, value) do
    first_result = operation.(value)
    operation.(first_result)
  end
```

Trace `Goal015Arithmetic.apply_twice(old_adder, 3)` by hand. Which `increment` was in scope when the adder was created? Which argument reaches the second call?

`apply_twice` is **higher-order** because it accepts a function as an argument. It first invokes that operation on the initial value, then passes the intermediate result into the second invocation. It does not invoke the operation twice on the original input and discard one answer. With the old adder, the flow is `3 → 5 → 7`.

This separates the recipe—perform two successive calls—from the chosen operation—add the captured increment. The recipe need not know that the operation uses addition or a closure. Its contract does require a one-argument function that accepts both the initial value and the intermediate result. It supplies no validation or recovery for unsuitable inputs; errors propagate.

A newly created closure captures the current binding:

```elixir
new_adder = fn number -> number + increment end
```

Use the earlier result for `old_adder.(3)` as a reference. What will `new_adder.(3)` add to the same argument?

Now `new_adder.(3)` returns `13`, while another `old_adder.(3)` still returns `5`. The sequence **5, 7, 13, 5** is evidence of retained old and new bindings, not changing hidden state.

## Capture an existing named operation

A leading `&` turns a module/name/arity reference into a callable value. The script compares this **named capture** with the forwarding function on the next line.

```elixir
captured_double = &Goal015Arithmetic.double/1
explicit_double = fn number -> Goal015Arithmetic.double(number) end
```

The module's `double/1` returns its numeric argument multiplied by `2`. `&Module.function/arity` creates a function value referring to an existing function; here `/1` specifies one argument. It does not call `double/1`. The explicit `fn` beside it creates a wrapper that forwards its argument to the same named operation. Invoking either value with `3` returns `6`.

Choose `fn` when the behavior needs nearby lexical values or a small custom body. Choose a named capture when an existing function already supplies the operation. Neither constructing, capturing, passing, nor invoking these function values starts a process. They are ordinary calls in the script's execution, not background work.

Run from the repository root:

```sh
elixir examples/015-closures.exs
```

Its complete output is:

```text
5
7
13
5
10
6
6
```

The first four lines are the old closure, applying it twice, the new closure, and the old closure again. The fifth shows that calls left the outer `increment` at `10`. The final two compare named capture with explicit `fn`. These arithmetic operations still require numeric inputs. A function value also has an arity; invoking it with the wrong argument count raises `BadArityError`, a different situation from looking up an undefined module function.

> See official docs on: [Anonymous functions](https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#fn/1), [Capture operator](https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#&/1), [Function values](https://hexdocs.pm/elixir/1.19.5/Function.html).

## Carry the contract forward

The standard language tools already provide the needed boundaries: `def` and `defp` for named behavior, patterns for shapes, permitted Kernel guards for small dispatch refinements, and `fn` or named capture for behavior as data. Ordinary helper calls belong in bodies when validation exceeds guard restrictions. None of these choices automatically validates payloads or recovers from body exceptions.

The connected model is: identify the function by module, name, and arity; try its clauses in order; require both a matching pattern and a true guard; run only the selected body and return its final expression. A closure adds retained lexical bindings to a callable value without making those bindings mutable. Passing that value lets a reusable recipe choose its operation independently.

In [Chapter 05](05-recursion-and-enum.md), a function will call itself with a smaller argument. The same clause-selection rule will decide when it stops. Then a library function will take over walking a list while a callback supplies the operation.

---

[Previous: 03](03-keys-and-case.md) · [Course](README.md) · [Next: 05](05-recursion-and-enum.md)
