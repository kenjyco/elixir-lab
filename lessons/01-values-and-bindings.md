# 01 · Values, names, and decisions

What changes when an expression is evaluated or a name is rebound? This chapter separates three things that can look like one action on a terminal: **producing a value**, **displaying a representation of it**, and **associating a name with it**. We then use those distinctions to choose arithmetic operations and understand a small decision.

No prior Elixir is required. Run the chapter commands from the repository root—the directory containing the top-level `README.md`, `examples/`, and `lessons/` directories. The [operators guide](../OPERATORS-GUIDE.md) walks you through setting up Elixir and checking your first run. Elixir is an expression-oriented functional language that runs on the BEAM virtual machine. Here, “expression-oriented” means that calculations and even decisions produce values that other expressions can use.

## A result is not the same thing as output

Open the [complete arithmetic script](../examples/001-values.exs) for the baseline. This excerpt shows both executable lines with the source comments omitted.

```elixir
IO.inspect(2 + 3 * 4)
IO.inspect((2 + 3) * 4)
```

Read the first line from the inside out. `2`, `3`, and `4` are integer literals: notation for particular whole-number values. `*` multiplies and `+` adds. Multiplication takes precedence over addition, so `3 * 4` produces `12`, and adding `2` produces `14`.

Now account for the surrounding punctuation:

- `IO` is a module name. A module groups related operations; this one provides input/output operations.
- The dot connects the module name to `inspect`, the function being called.
- The outer parentheses delimit the call's arguments. Here there is **one argument**, the value produced by `2 + 3 * 4`—not three arguments just because three numbers appear.
- `IO.inspect/1`, the spelling used in documentation, identifies the function by name and **arity**, meaning number of arguments. The `/1` means one argument; it is not arithmetic division.

`IO.inspect/1` writes a representation of its argument to standard output, normally your terminal, and returns that argument unchanged. The arithmetic produces `14`; inspection makes it visible. The returned value is still the integer `14`, not the printed characters considered as text.

In the second line, the inner parentheses have a different job: **grouping**. They require `2 + 3` to be evaluated before multiplication. The result is `5 * 4`, or `20`. The outer parentheses still delimit one function-call argument.

Run this from the repository root in a fresh process:

```sh
elixir examples/001-values.exs
```

The output is exactly:

```text
14
20
```

A script evaluates expressions in source order, but it does not automatically display every result. These lines print because they explicitly call `IO.inspect`.

The interactive shell, IEx, behaves differently. Optionally start it with `iex`, then enter these **bare expressions**, one at a time:

```elixir
2 + 3 * 4
(2 + 3) * 4
```

IEx displays their returned values, `14` and `20`, automatically. Exit by pressing Ctrl-C twice. If you instead enter `IO.inspect(2 + 3 * 4)` there, inspection prints `14` and IEx also displays the returned `14`. That is two observations, not two evaluations of the arithmetic.

The [changed arithmetic script](../examples/001-values-changed.exs) is included alongside the baseline. It replaces `3` with `5` in both expressions. Which operation happens first on each line, and what two numbers will you see? Run the companion to check.

```sh
elixir examples/001-values-changed.exs
```

It prints `22`, then `28`, on separate lines. Without grouping, multiplication produces `20` before adding `2`; with grouping, addition produces `7` before multiplying by `4`. Changing an input changes the result, not the precedence rule.

## A name can change its binding without changing a value

Here are all the executable lines from [the complete baseline bindings script](../examples/002-bindings.exs), with comments omitted:

```elixir
count = 3
saved = count

count = count + 1

IO.inspect(saved)
IO.inspect(count)
```

Lowercase names such as `count` and `saved` are variables here. A **binding** associates a name with a value. Elixir's `=` is the match operator; in these lines its left side is a variable pattern that binds a name. We only need this simple binding use for now, not the more general matching rules.

The crucial ordering is: evaluate the right side first, then bind the name on the left. Thus `saved = count` evaluates `count` to its current value, `3`, and binds `saved` to that value. It does not establish an ongoing instruction to consult `count` whenever `saved` is used.

Likewise, in `count = count + 1`, the right-hand `count` still means `3`. Adding `1` produces `4`; only then is the left-hand `count` rebound to `4`.

| Point in this script | `count` refers to | `saved` refers to |
| --- | --- | --- |
| After `count = 3` | `3` | Not yet bound |
| After `saved = count` | `3` | `3` |
| After `count = count + 1` | `4` | `3` |

Values are immutable. Rebinding changes what a name refers to at that point in the program; it does not mutate the earlier value. The integer `3` remains `3`, and `saved` retains it. This explanation does not require a claim about copying or runtime memory layout.

The [changed bindings script](../examples/002-bindings-changed.exs) is included alongside the baseline and starts `count` at `10`. Which value will `saved` display after `count` is rebound? Predict both output lines, then run each script in a fresh process.

```sh
elixir examples/002-bindings.exs
elixir examples/002-bindings-changed.exs
```

The baseline prints `3` then `4`. The companion prints `10` then `11`. Neither process needs a previous script or an existing IEx binding.

## Choose an operation, not just a familiar symbol

[The numbers script](../examples/003-numbers.exs) starts with this excerpt; comments are omitted:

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

`/` is arithmetic division here. Unlike the slash in a documentation name such as `div/2`, it acts on the expressions on either side. Division with `/` always returns a float, even when both inputs are integers and the mathematical quotient is a whole number.

`div(numerator, denominator)` is a function call with two arguments, separated by a comma. It returns an integer quotient truncated toward zero. `rem` returns the remainder of that truncated integer division. Both require integer arguments and a nonzero divisor. `/` accepts numbers but likewise requires a nonzero divisor. This script uses valid inputs throughout.

Where did `div` come from without a module prefix? The standard `Kernel` operations are available automatically. Here `div(a, b)` means `Kernel.div(a, b)`; `rem`, the arithmetic operators, and the type predicates below also come from Kernel. You do not need to define or import them yourself.

Run:

```sh
elixir examples/003-numbers.exs
```

Read its output in sections, following the source order. First come the three results for numerator `7`. After their type checks, the script rebinds `numerator` to `8`. Before reading the second row, predict what `/`, `div`, and `rem` return for `8` and `2`.

| Numerator, denominator | `/` result | `div` result | `rem` result |
| --- | --- | --- | --- |
| `7`, `2` | `3.5` | `3` | `1` |
| `8`, `2` | `4.0` | `4` | `0` |

The second row matters: a whole-number quotient does not make `/` return an integer. `4.0` is a float; `4` is an integer. A literal containing a decimal point, such as `1.0`, also denotes a float.

A displayed number alone is a poor substitute for checking the operation's contract and the value's type. After each group of results, the script calls `is_integer` and `is_float`, in that order, on each result. These **predicates** accept a value and return the boolean `true` or `false`; they check, rather than convert, the value.

| Result name | `is_integer(...)` | `is_float(...)` |
| --- | --- | --- |
| `fraction` | `false` | `true` |
| `quotient` | `true` | `false` |
| `remainder` | `true` | `false` |

Thus each six-line predicate section prints `false`, `true`, `true`, `false`, `true`, `false`, even after the numerator changes.

### Equality is a separate choice

The final four executable lines of the numbers script are shown here with intervening comments omitted:

```elixir
IO.inspect(1 == 1.0)
IO.inspect(1 === 1.0)
IO.inspect(1 < 1.5)
IO.inspect(0.1 + 0.2 == 0.3)
```

They print `true`, `false`, `true`, `false`, in that order. `==` allows numeric equality across integer and float types. `===` requires both equal value and the same type, so the first two comparisons answer different questions. Neither changes an operand's type. `<` asks whether the left number is smaller.

The last comparison is not a contradiction of addition. Floats use finite binary floating-point representation, so most decimal fractions are approximations. Arithmetic on the representations of `0.1` and `0.2` does not produce exactly the float represented by `0.3`. Neither equality operator supplies a tolerance.

Distinguish **approximation in a value** from **rounding its display**. Making printed digits look alike would not establish equality of the underlying values. Choose integer arithmetic for exact whole-number work, `/` when a fractional result is wanted, and an explicitly chosen tolerance when approximate measurements require one. These are different requirements, not interchangeable formatting choices.

## Symbolic states and branch values

[The atoms script](../examples/004-atoms.exs) introduces `:ready`. The leading colon marks an **atom literal**, a symbolic name suitable for a fixed vocabulary of states. By contrast, `"ready"` is a double-quoted string literal: text. They are different values, and `:ready == "ready"` returns `false`.

`true`, `false`, and `nil` are special atom literals written without a colon. `true` and `false` are booleans; `nil` conventionally represents an absent value. Absence is not the same value as `false`, even though both select the same side of a truthiness-based decision.

Run:

```sh
elixir examples/004-atoms.exs
```

The first eight output lines follow the source's predicates and comparison:

| Source expression | Result |
| --- | --- |
| `is_atom(:ready)` | `true` |
| `is_atom(true)` | `true` |
| `is_atom(false)` | `true` |
| `is_atom(nil)` | `true` |
| `is_atom("ready")` | `false` |
| `is_binary("ready")` | `true` |
| `is_binary(:ready)` | `false` |
| `:ready == "ready"` | `false` |

These Kernel predicates do not convert text to atoms or atoms to text. Strings are binary text values, though not every binary is text; binary details can wait.

The next section makes a decision. This exact excerpt omits the preceding source comments:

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

`if` examines the value of `condition`. `do` starts the branch used for a truthy condition, `else` starts the branch used for a falsey condition, and `end` closes the block. Only the selected branch runs. The `if` expression returns that branch's last expression value, so here the right side of `selected =` produces `:not_ready`, which is then bound and inspected. The line break after `=` does not change that relationship.

The script repeats the decision with `false`, `0`, and `""`. Which of these values selects the same branch as `nil`? Compare your prediction with the four results.

| Condition | Truthiness | Returned and printed value |
| --- | --- | --- |
| `nil` | Falsey | `:not_ready` |
| `false` | Falsey | `:not_ready` |
| `0` | Truthy | `:ready` |
| `""` | Truthy | `:ready` |

**Only `false` and `nil` are falsey.** Zero is not falsey, and empty text is not falsey. An `if` condition is therefore not an emptiness test or a type test. Without an `else` branch, an `if` whose condition is falsey returns `nil`.

### Negation and short-circuit choices

Next, the script inspects `!nil`, `!false`, `!0`, and `!""`. These print `true`, `true`, `false`, and `false`. `!` negates truthiness and always returns a boolean; it does not ask whether text is empty.

The script ends with:

```elixir
IO.inspect(nil && :ready)
IO.inspect(true and false)
```

These print `nil` and `false`. The similar-looking operators have different left-operand contracts:

| Operator | Left operand | When the right expression is evaluated | Result |
| --- | --- | --- | --- |
| `&&` | Any value | Only when the left is truthy | The falsey left value, otherwise the right value |
| `and` | Must be boolean | Only when the left is `true` | `false` when the left is `false`, otherwise the right value |

This is **short-circuiting**: the skipped right expression is not evaluated. `nil && :ready` returns `nil`, not a coerced boolean. `and` requires a boolean **left** operand, not necessarily a boolean right operand or result. Neither operator necessarily returns a boolean. Choose `&&` for truthiness-based chaining and `and` when the left operand is required to be boolean.

## Keep the model small and precise

Use `IO.inspect/1` to observe or debug values, not as a stable data-serialization format. Use predicates to answer type questions, not as conversions. Keep atoms to fixed, literal vocabularies; use strings for arbitrary text. Atoms are not garbage-collected and their table is limited, so do not create atoms from arbitrary incoming strings.

For reference, the versioned [Kernel contracts](https://hexdocs.pm/elixir/1.19.5/Kernel.html), [IO inspection documentation](https://hexdocs.pm/elixir/1.19.5/IO.html#inspect/1), and [Integer](https://hexdocs.pm/elixir/1.19.5/Integer.html), [Float](https://hexdocs.pm/elixir/1.19.5/Float.html), and [Atom](https://hexdocs.pm/elixir/1.19.5/Atom.html) guides expand these standard-library choices. The six local scripts provide the concrete observations for this chapter.

**Optional reading check.** Explain why `saved` stays unchanged, why `8 / 2` is a float, and why an empty string selects the `do` branch. Each answer should distinguish the value from its displayed representation and, where relevant, from its current name binding.

The next chapter, **Shapes, lists, and matching**, builds on that distinction. We have used `=` only with a single variable on its left; learning how values have shapes will make the broader idea of matching meaningful rather than mysterious.

---

Previous: — · [Course](README.md) · [Next: 02](02-shapes-and-matching.md)
