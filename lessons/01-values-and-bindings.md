# 01 · Values, names, and decisions

What changes when an expression is evaluated or a name is rebound? This chapter separates three things that can look like one action on a terminal: **producing a value**, **displaying a representation of it**, and **associating a name with it**. We then use those distinctions to choose arithmetic operations and understand a small decision.

No prior Elixir is required. Run the chapter commands from the repository root—the directory containing the top-level `README.md`, `examples/`, and `lessons/` directories. The [operators guide](../OPERATORS-GUIDE.md) walks you through setting up Elixir and checking your first run. Elixir is an expression-oriented functional language that runs on the BEAM virtual machine. Here, “expression-oriented” means that calculations and even decisions produce values that other expressions can use.

## A result is not the same thing as output

An **expression** is a piece of code that Elixir evaluates to produce a value. Writing a whole number such as `3` directly in the code gives you an **integer literal**. In arithmetic, `+` adds the numbers on either side of it and `*` multiplies them. Multiplication has higher **precedence** than addition, so the multiplication is grouped first. Parentheses let you choose a different grouping. If you enclose the addition in parentheses, its sum becomes one of the numbers to multiply.

A **function call** supplies values, called arguments, to a function. Here the function is `inspect`, and it belongs to `IO`, Elixir’s standard-library module for input and output. The dot in `IO.inspect(...)` joins the module name to the function name. Writing both names makes this a **qualified call**, so you can use it without importing `IO`. The outer parentheses enclose one argument. Elixir evaluates the expression inside and passes the resulting value to the function.

`IO.inspect` prints a representation of its argument and returns the argument itself. Printing sends characters to standard output, usually your terminal. Returning supplies a value that the rest of the program can use.

This excerpt from the [complete baseline script](../examples/001-values.exs) shows both executable lines.

```elixir
IO.inspect(2 + 3 * 4)
IO.inspect((2 + 3) * 4)
```

Predict each line in turn. Which operation happens first? Which number will the call print? What value will it return?

Run the baseline from the repository root and compare the output with your prediction.

```sh
elixir examples/001-values.exs
```

```text
14
20
```

On the first line, `3 * 4` gives `12`, then adding `2` gives the integer `14`. The call prints the digits `14` on their own line and returns the integer `14`. On the second line, the inner parentheses group `2 + 3`. Multiplying that sum by `4` gives `20`. The call prints the digits `20` and returns the integer `20`.

For more detail, see the [operator precedence table](https://hexdocs.pm/elixir/1.19.5/operators.html#operator-precedence-and-associativity), the [description of inspect](https://hexdocs.pm/elixir/1.19.5/IO.html#inspect/1), and the [guide to imports](https://hexdocs.pm/elixir/1.19.5/alias-require-and-import.html#import).

The [changed-input companion](../examples/001-values-changed.exs) replaces the operand `3` with `5` in both lines. Here are its two calls.

```elixir
IO.inspect(2 + 5 * 4)
IO.inspect((2 + 5) * 4)
```

Which operation happens first on each line now? Predict the two numbers, then run the companion on its own from the repository root.

```sh
elixir examples/001-values-changed.exs
```

```text
22
28
```

The input changed and the precedence rule stayed the same. The first line multiplies `5` by `4` before adding `2`. The second adds `2` and `5` before multiplying by `4`.

**Optional IEx comparison.** Start Elixir’s interactive shell by running `iex` from the repository root. Enter these bare expressions at its prompt, one at a time.

```elixir
2 + 3 * 4
(2 + 3) * 4
```

IEx automatically displays the value of each expression, first `14`, then `20`. A script evaluates the same expressions but needs an explicit output call to display them. If you enter `IO.inspect(2 + 3 * 4)` in IEx, the arithmetic runs once. The function prints `14`, then IEx displays the returned integer `14`. Press Ctrl-C twice to exit IEx.

## A name can change its binding without changing a value

A lowercase name such as `count` can stand for a value. Elixir calls this association a **binding**. The `=` sign means **match**. Here the left side is one variable, so Elixir evaluates the right side and binds the name on the left to that value.

Values are immutable. When you bind a second name to the current value of the first, each name refers to that value independently. You can later **rebind** the first name. The second name still refers to the value it received earlier. Follow the two names in the [baseline bindings script](../examples/002-bindings.exs).

```elixir
count = 3
# Keep the value from before the increment.
saved = count

count = count + 1

IO.inspect(saved)
IO.inspect(count)
```

When the addition runs, which binding of `count` does it read? Predict the two printed lines in order, first `saved` and then `count`. Run the baseline to check.

```sh
elixir examples/002-bindings.exs
```

```text
3
4
```

| After this expression | Value of `count` | Value of `saved` |
| --- | --- | --- |
| `count = 3` | `3` | Still unbound |
| `saved = count` | `3` | `3` |
| `count = count + 1` | `4` | `3` |

The addition reads the earlier `3` and produces a new integer. Only `count` receives that result.

The [tracked companion](../examples/002-bindings-changed.exs) changes the starting count. Here is its complete sequence of expressions.

```elixir
count = 10
saved = count
count = count + 1
IO.inspect(saved)
IO.inspect(count)
```

Predict what each name will print this time. Run the companion in a fresh process, just as you ran the baseline.

```sh
elixir examples/002-bindings-changed.exs
```

```text
10
11
```

Each script supplies its own starting count. In both, `saved` keeps that starting value while `count` names the result of the addition.

## Choose an operation, not just a familiar symbol

Suppose you want to divide two integers. Do you need the fractional answer, the number of whole groups, or the amount left over? An **integer** represents an exact whole number. A **float** can represent a fractional number. A decimal point in a literal, as in `1.0`, gives you a float even when the number is whole.

The `/` operator divides its two **operands** (the numbers on either side) and returns a float. The function call `div(numerator, denominator)` takes two integer arguments separated by a comma. It gives the integer quotient by truncating toward zero. With the same arguments, `rem` gives the integer remainder. A nonzero remainder has the same sign as the numerator. These functions and the arithmetic operators come from Elixir’s standard `Kernel` module, so you can use them without a module prefix.

Follow the first calculation in the [numbers script](../examples/003-numbers.exs).

```elixir
numerator = 7
denominator = 2
fraction = numerator / denominator
quotient = div(numerator, denominator)
remainder = rem(numerator, denominator)
IO.inspect(fraction)
IO.inspect(quotient)
IO.inspect(remainder)
```

How many pairs fit into seven, and how much is left? Predict all three printed values, including the fractional answer. The first three lines of output are

```text
3.5
3
1
```

Three pairs account for six units, with one unit left. Ordinary division counts that last unit as half a pair. All three operations require a nonzero divisor. Using zero as the divisor, or giving `div` or `rem` a noninteger argument, raises an `ArithmeticError` and interrupts the calculation. The script uses valid inputs throughout.

### Check the type of each result

A **predicate** answers a yes-or-no question with a boolean value, `true` or `false`. The Kernel functions `is_integer` and `is_float` accept any value and check its type without converting it. In these nested calls the inner function checks the value and the outer call prints the answer.

```elixir
IO.inspect(is_integer(fraction))
IO.inspect(is_float(fraction))
IO.inspect(is_integer(quotient))
IO.inspect(is_float(quotient))
IO.inspect(is_integer(remainder))
IO.inspect(is_float(remainder))
```

Predict the pair of answers for each value you just calculated. Read each row of the table from left to right to follow the six printed lines.

| Value tested | `is_integer` | `is_float` |
| --- | --- | --- |
| `fraction` | `false` | `true` |
| `quotient` | `true` | `false` |
| `remainder` | `true` | `false` |

Next, the **same script** changes the numerator. The denominator already has a binding, so the second calculation can use it again.

```elixir
numerator = 8
fraction = numerator / denominator
quotient = div(numerator, denominator)
remainder = rem(numerator, denominator)
IO.inspect(fraction)
IO.inspect(quotient)
IO.inspect(remainder)
```

Predict the three results when the division comes out evenly. The script then repeats the same six predicate calls in the same order. Which of their answers, if any, will change?

| Inputs | Printed `fraction` | Printed `quotient` | Printed `remainder` |
| --- | --- | --- | --- |
| 7 and 2 | `3.5` | `3` | `1` |
| 8 and 2 | `4.0` | `4` | `0` |

For the second case the six answers are again `false`, `true`, `true`, `false`, `true`, `false`. Nothing is left over, yet `/` still produces a float. That gives us two ways to represent four. How should we compare them?

### Equality is a separate choice

Between numbers, `==` asks whether their numeric values are equal. `===` also requires their types to agree. A third operator, `<`, asks whether the left number is smaller. Each comparison produces a boolean.

```elixir
IO.inspect(1 == 1.0)
IO.inspect(1 === 1.0)
IO.inspect(1 < 1.5)
```

Predict the boolean each comparison will print. Where does the decimal point make a difference?

```text
true
false
true
```

`1` and `1.0` represent the same number. Strict equality distinguishes the integer from the float. The third line places one below one and a half regardless of the different types.

Floats store numbers using a finite number of binary digits. Many decimal fractions have to be approximated, and arithmetic on those approximations can round again. With that in mind, consider the last line of the script.

```elixir
IO.inspect(0.1 + 0.2 == 0.3)
```

Both sides are floats. Will ordinary numeric equality accept the sum? Once you have a prediction, run the entire script from the repository root.

```sh
elixir examples/003-numbers.exs
```

The final line prints `false`. The sum differs slightly from the float that represents `0.3`. Neither equality operator allows a tolerance. Rounding the display leaves the stored values alone. Use integers for exact whole-number work. For approximate measurements, choose a tolerance that fits the measurement.

For more on these number types and the operations available without a module prefix, see [Integer](https://hexdocs.pm/elixir/1.19.5/Integer.html), [Float](https://hexdocs.pm/elixir/1.19.5/Float.html), and [Kernel](https://hexdocs.pm/elixir/1.19.5/Kernel.html).

## Symbolic states and branch values

The [atoms script](../examples/004-atoms.exs) uses the label `:ready` to name a state. The leading colon makes it an **atom literal**. Double quotes give you a string literal, such as `"ready"`, for text. Three atoms have special spellings without a colon. The booleans `true` and `false` express yes and no. The value `nil` conventionally means that a value is absent.

As with numbers, you can check a value’s type. Kernel’s `is_atom` tests for an atom. The predicate `is_binary` tests for a binary, a sequence of bytes. Strings are binaries containing text. Binaries can also hold other data.

```elixir
IO.inspect(is_atom(:ready))
IO.inspect(is_atom(true))
IO.inspect(is_atom(false))
IO.inspect(is_atom(nil))
IO.inspect(is_atom("ready"))
IO.inspect(is_binary("ready"))
IO.inspect(is_binary(:ready))
IO.inspect(:ready == "ready")
```

Predict where the first `false` appears. What happens when the last line compares the state label with the text?

```text
true
true
true
true
false
true
false
false
```

All four atom literals pass the first test, including `false` itself. The quoted text passes the binary test. The comparison succeeds in answering the question and returns `false` because the operands are distinct values.

Use atoms for a fixed vocabulary of labels and strings for arbitrary incoming text. The runtime keeps atoms in a limited table and never garbage-collects them, so creating atoms from arbitrary input can exhaust the table. [Atom documentation](https://hexdocs.pm/elixir/1.19.5/Atom.html)

### Choose a branch and keep its value

An `if` expression makes a choice based on **truthiness**. Only `false` and `nil` are falsey. Every other value is truthy. The word `do` starts the branch for a truthy condition, `else` starts the alternative, and `end` closes the decision. Only the selected branch runs. Its last expression supplies the value of the whole `if`.

```elixir
condition = nil
selected =
  if condition do
    :ready
  else
    :not_ready
  end

IO.inspect(selected)
```

Follow the right side of `selected =` across the line break. Which atom reaches the print call? The script repeats the same block three more times with `false`, then `0`, then `""` (empty text). Predict all four output lines before checking the table.

| Condition | Branch taken | Value bound to `selected` and printed |
| --- | --- | --- |
| `nil` | `else` | `:not_ready` |
| `false` | `else` | `:not_ready` |
| `0` | `do` | `:ready` |
| `""` | `do` | `:ready` |

Zero and empty text both select the truthy branch. Checking whether a string is empty would require a different question. Each block here supplies an alternative. If you leave out `else`, a falsey condition gives the whole expression the value `nil`.

### Negation and short-circuit choices

Putting `!` before a value negates its truthiness and always produces a boolean. Try it on the same four conditions.

```elixir
IO.inspect(!nil)
IO.inspect(!false)
IO.inspect(!0)
IO.inspect(!"")
```

Which two inputs give `true` after negation? In source order, the results are

```text
true
true
false
false
```

The first two inputs were falsey and the last two were truthy. Sometimes you want to keep an operand’s value when making a decision. The last two lines use **short-circuit** operators, which can skip the expression to their right.

- `&&` accepts any left operand. A falsey left value becomes the result immediately. With a truthy left value, Elixir evaluates and returns the right side.
- `and` requires a boolean on the left. A left value of `false` ends the evaluation with `false`. A left value of `true` makes the right side supply the result, whatever its type. Any other left value raises a `BadBooleanError`.

```elixir
IO.inspect(nil && :ready)
# The left operand of and must be a boolean.
IO.inspect(true and false)
```

For each line, predict whether Elixir needs the right operand and which value gets printed. Run the script to check the predictions in order.

```sh
elixir examples/004-atoms.exs
```

The last two lines are

```text
nil
false
```

The first call keeps its falsey left value and skips `:ready`. The second reaches its right operand and returns that operand’s value. Both calls completed normally. Replacing `&&` with `and` in the first call would violate the boolean requirement on the left.

## Keep the model small and precise

Use `IO.inspect` to see a value while debugging. Its display format can change, so use a serialization format when storing or exchanging data.

**Optional reading check.** Explain why `saved` keeps its starting value, how to tell the two representations of four apart, and which line in the atoms script prints `nil` even though its right operand is `:ready`.

The next chapter, **Shapes, lists, and matching**, builds on these bindings. So far the left side of `=` has been a single variable. A pattern can also describe the shape you expect a value to have.

---

Previous: — · [Course](README.md) · [Next: 02](02-shapes-and-matching.md)
