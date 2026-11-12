# 02 · Shapes, lists, and matching

How can a value describe several facts, and how can a pattern demand them? A single number can describe a count; a composite value can carry a status alongside some data, or an ordered collection of items. Its **shape**—the kind of container, its positions, and how its parts fit together—gives us something more useful than a bag of unrelated names.

In [Values, names, and decisions](01-values-and-bindings.md), a binding associated a name with a value without changing that value. That model still applies when the value contains other values. Here we will construct tuples and lists, then turn the same notation around to extract their parts while requiring a particular shape. This is **destructuring**, not mutation or taking the container apart in memory.

The original specifications are [005: tuples](../goals/005-tuples.md), [006: lists](../goals/006-lists.md), and [007: matching](../goals/007-matching.md). Their seven existing scripts are our replay set. **Every shell command below runs from the `elixir-lab` repository root**, each script in a fresh Elixir process. Four commands deliberately fail and are marked separately from successful runs.

## A tuple gives each fact a fixed position

Curly braces construct a **tuple**, a fixed-size group of values. The first binding in [the tuple script](../examples/005-tuples.exs) is:

```elixir
pair = {:ok, "tea"}
```

There are two elements, separated by a comma. Position 0 contains the atom `:ok`; position 1 contains the string `"tea"`. Positions start at zero, so a two-element tuple has indices 0 and 1, not 1 and 2. Its elements need not have the same type.

We call `:ok` a **tag** because we have chosen to interpret it as a label for the payload beside it. Nothing executes merely because that atom is first. This tuple is manually constructed data, not the result of a library operation, and the tag does not validate the payload's type, run a protocol, or handle an error. Meaning comes from the convention shared by the code that constructs the value and the code that reads it.

The script observes the size and positions with these consecutive lines:

```elixir
IO.inspect(tuple_size(pair))
IO.inspect(elem(pair, 0))
IO.inspect(elem(pair, 1))
```

These functions come from `Kernel`, so no module prefix is needed. `tuple_size/1` returns the number of elements, while `elem/2` returns the element at its zero-based index. They produce `2`, `:ok`, and `"tea"`, respectively.

Updating a position is another operation, not an assignment into a mutable slot:

```elixir
updated_pair = put_elem(pair, 1, "coffee")
IO.inspect(pair)
IO.inspect(updated_pair)
```

`put_elem/3` takes the old tuple, an index, and a replacement value. It returns a new tuple of the same size. It does not insert a new position or change what `pair` refers to. This is the composite-value version of saving an integer before rebinding a name: the old value remains available.

Run the successful script from the repository root:

```sh
elixir examples/005-tuples.exs
```

Its complete output is:

```text
2
:ok
"tea"
{:ok, "tea"}
{:ok, "coffee"}
2
:ok
""
```

The last three lines come from the existing changed input `empty_pair = {:ok, ""}`. An empty string is still one element. Its lack of characters does not remove a tuple position; this remains a two-element tuple with a tag and a payload.

The installed tuple contracts describe size lookup and positional access as constant-time operations: their work does not grow with the number of tuple elements. Updating takes linear time in tuple size and produces a **shallow copy** of the tuple. Shallow means copying the outer container, not recursively duplicating everything an element might contain. These are library/runtime contracts, not benchmark results from this tiny script, and they do not support a general claim that immutable updates deep-copy all data.

### A position outside the shape is an error

[The tuple failure companion](../examples/005-tuples-failure.exs) changes the requested position, not the tuple:

```elixir
pair = {:ok, "tea"}
IO.inspect(elem(pair, 2))
```

Run this command **on its own**, from the repository root. It is an intentional nonzero run:

```sh
elixir examples/005-tuples-failure.exs
```

Expected outcome: **`ArgumentError` and nonzero exit status**. Index 2 is outside the two-element tuple. Negative indices are invalid too; `elem/2` does not interpret them as counting backward.

An exception means the operation cannot continue normally. Here it happens while evaluating the argument to `IO.inspect`, so inspection does not receive a value to print. With no handling in this script, normal script evaluation stops and the process exits nonzero. The diagnostic is not an ordinary returned value, and its incidental stack-trace details are not the contract. We will learn detailed exception handling later.

## A list is a chain, not an indexed array

Square brackets construct a **list**, an ordered collection that can have zero or more elements. Before using a list as a pattern, understand how it is built. The opening bindings in [the list script](../examples/006-lists.exs) are:

```elixir
tail = [20, 30]
list = [10 | tail]
```

Inside brackets, the vertical bar separates a first element from the rest of the list. In this expression, `[10 | tail]` constructs one **cons cell**: a pair containing a head value and a connection to a tail. A **proper list** is a chain of these cells ending in the empty list, `[]`. The compact literal `[10, 20, 30]` describes this same structure:

```text
list --> [head: 10 | tail] --> [head: 20 | tail] --> [head: 30 | tail] --> []
                              ^
                              tail refers to this remaining list
```

The arrows describe links, not a measured physical memory layout. Follow the cells one at a time:

| Remaining list | Head | Tail |
| --- | --- | --- |
| `[10, 20, 30]` | `10` | `[20, 30]` |
| `[20, 30]` | `20` | `[30]` |
| `[30]` | `30` | `[]` |
| `[]` | No head | No tail |

`[]` is the terminator, not a final element whose value is an empty list. `[30]` has one element and an empty tail. `[]` has no cons cell at all. This distinction will explain both a failed head operation and the requirements of a head/tail pattern.

The script calls `hd(list)` to obtain the head, `tl(list)` to obtain the remaining list, and `length(list)` to count elements. On these proper lists, the tail is a list, not the second element: `tl([10, 20, 30])` returns `[20, 30]`, not `20`.

The next construction contrasts adding at the front with adding at the end:

```elixir
prepended = [5 | list]
appended = list ++ [40]
IO.inspect(prepended)
IO.inspect(appended)
IO.inspect(list)
```

Prepending creates a new first cell whose tail is the existing list. The original chain can be shared because its values cannot be mutated. `++` is list concatenation: here it joins the elements of the left list to the right list. To append `[40]`, it traverses and copies the left-hand chain of cells—the **left spine**—and connects that new chain to the right list. It does not rewrite the old final tail.

This representation explains the installed cost contracts. Prepending, obtaining the head, and obtaining the tail take constant time. Counting a proper list takes linear time, because it requires walking its cells. Reaching a position also requires walking toward it; a list is not an array with constant-time indexed access. The cost of `left ++ right` is proportional to the length of `left`, not the total length of both operands. Repeatedly appending individual elements to a growing left list therefore repeatedly walks longer chains. Prefer front construction when order permits; a later traversal can reverse the result when necessary. We are reasoning from the representation and contracts, not timing these examples.

Run the successful list script from the repository root:

```sh
elixir examples/006-lists.exs
```

The first eight output lines are:

```text
[10, 20, 30]
10
[20, 30]
3
[5, 10, 20, 30]
[10, 20, 30, 40]
[10, 20, 30]
[10, :ok, "tea", nil]
```

The preserved original appears after the prepend and append results. Neither construction changes `list`. The mixed list on the last line also shows that list elements need not share a type.

The proper-list boundary matters. A non-list final tail makes an **improper list**, rather than a chain ending in `[]`. Such values have specialized uses, but this chapter's construction and collection reasoning use proper lists. Do not read `[head | tail]` as a promise that any arbitrary right operand will make a proper list.

### An empty list and a first element of `nil` are different

The existing changed-input section is:

```elixir
empty = []
IO.inspect(empty)
IO.inspect(length(empty))
IO.inspect(List.first(empty))
IO.inspect(List.first([nil]))
IO.inspect(length([nil]))
```

It supplies the final five output lines:

```text
[]
0
nil
nil
1
```

`List.first/1` returns the first element when there is one, or `nil` when the list is empty. It is a standard-library choice for obtaining a first value without raising on emptiness, and takes constant time. But its result alone cannot distinguish `[]` from `[nil]`: both calls return `nil`, even though their lengths are 0 and 1. A default value is useful only if that ambiguity is acceptable. Later we will distinguish contracts for presence from contracts that simply return a value or a default.

By contrast, `hd/1` requires a nonempty list. [The list failure companion](../examples/006-lists-failure.exs) contains the actual failing operation:

```elixir
IO.inspect(hd([]))
```

Run it **separately**, from the repository root, as an intentional nonzero run:

```sh
elixir examples/006-lists-failure.exs
```

Expected outcome: **`ArgumentError` and nonzero exit status**. There is no head to return. `tl([])` likewise raises `ArgumentError`; the terminator has no tail either. Choosing `List.first/1` instead of `hd/1` changes the operation's empty-input contract, not the underlying structure of the list.

## Turn construction into a requirement

So far braces and brackets have appeared on the right of `=`, in **expression position**: they construct values. On the left of `=`, they appear in **pattern position**: they describe what a value must look like. The right expression is evaluated first, and its result is matched against the left pattern.

[The matching script](../examples/007-matching.exs) begins:

```elixir
{:ok, value} = {:ok, 12}
IO.inspect(value)
```

Read the pattern as three requirements: the value must be a tuple; it must have exactly two elements; its first element must be the literal atom `:ok`. The variable at the second position can bind to the payload, so `value` becomes `12`. Instead of remembering that index 1 means payload, the program gives that position a useful name while checking the surrounding shape.

The list example follows:

```elixir
[head | tail] = [10, 20, 30]
IO.inspect(head)
IO.inspect(tail)
```

This is the construction rule viewed in reverse. The pattern requires a first cons cell, binds `head` to its first element, and binds `tail` to the remainder. The results are `10` and `[20, 30]`. It does not require exactly two elements: the bar separates one element from a tail, not two individual positions. An exact literal pattern such as `[]` demands the empty list; `[head | tail]` cannot match `[]`, but does not itself validate that the remaining tail is proper. Our observed input is a proper list, consistent with the earlier proper-list boundary.

### Ignoring a position does not remove the shape requirement

The next excerpt uses the **wildcard**, `_`:

```elixir
{tag, _} = {:ok, 12}
IO.inspect(tag)
```

`_` accepts any value at that position and introduces no readable binding. It means “this part need not be named,” not “this part need not exist.” The pattern still requires a two-element tuple. Here `tag` binds to `:ok`; unlike the earlier literal `:ok` pattern, this variable would accept any first element.

The next pattern repeats a variable:

```elixir
{same, same} = {4, 4}
IO.inspect(same)
```

Within a single pattern, repeated occurrences of a variable must agree. Both positions contain `4`, so this binds `same` to `4`. The pattern would reject a tuple with `4` and `5`; it does not bind once and then silently overwrite the binding at the next position. Repetition within one pattern is a consistency requirement, distinct from rebinding a name in a later expression.

### Pin an old binding when it is a requirement

A variable already bound before a match is not automatically a comparison. As in Chapter 01, an unpinned variable on the left can be rebound. To require the value of a prior binding, prefix its name with `^`, the **pin operator**:

```elixir
expected = 12
IO.inspect(^expected = value)
```

Here `value` is still `12`. `^expected` uses the already-bound `12` as a requirement, so the match succeeds. On success, `=` returns the right-hand value itself; inspection prints `12`, not `true`.

The distinction from equality is visible immediately afterward:

```elixir
IO.inspect(value == 12)
IO.inspect(value == 13)
```

These print `true` and `false`. Equality asks a question without binding or destructuring. Matching demands a shape or value and can introduce bindings; a failed direct match raises rather than returning `false`. Recall also that `==` allows numeric equality across integer and float types. Matching does not use that numeric relaxation.

The final changed-input section reconnects this to the earlier binding model:

```elixir
saved = value
value = value + 1
IO.inspect(saved)
IO.inspect(value)
```

The right side calculates from the current `12`; then the unpinned left name is rebound to `13`. `saved` still refers to `12`. Nothing has mutated, and the existence of a prior binding did not turn `value = ...` into an equality test.

Run the successful matching script from the repository root:

```sh
elixir examples/007-matching.exs
```

Its complete output, in the order just explained, is:

```text
12
10
[20, 30]
:ok
4
12
true
false
12
13
```

## Two different requirements, two isolated failed matches

[The pin failure companion](../examples/007-matching-pin-failure.exs) contains:

```elixir
value = 12
^value = 13
```

Run it **on its own**, from the repository root, as an intentional nonzero run:

```sh
elixir examples/007-matching-pin-failure.exs
```

Expected outcome: **`MatchError` and nonzero exit status**. Pinning requires the already-bound `12`, but the right side is `13`. Without `^`, `value = 13` would simply rebind the name. With the pin, there is no permitted new binding that can satisfy the requirement.

[The shape failure companion](../examples/007-matching-shape-failure.exs) instead contains:

```elixir
{:ok, _} = {:ok, 12, 13}
```

Run this as another **separate intentional nonzero run**, from the repository root:

```sh
elixir examples/007-matching-shape-failure.exs
```

Expected outcome: **`MatchError` and nonzero exit status**. The tag agrees, but the tuple sizes do not. `_` can ignore one element's value; it cannot absorb extra tuple positions. As with the earlier exceptions, the unhandled mismatch stops normal script evaluation. Keeping these probes in separate processes lets each failure be observed without preventing the other one from running.

## Choose a shape and an operation together

Tuples suit small fixed-position facts, especially when the positions have a shared meaning. Lists suit ordered collections and cheap front insertion. Use `elem/2` when a tuple index is the natural input; use a pattern when naming several parts and checking their arrangement is clearer. Use `hd/1` when a head is required, and `List.first/1` when an empty-list default is acceptable. Use `==` for a boolean equality question, and direct `=` when the program requires a successful match to continue.

The versioned [Tuple](https://hexdocs.pm/elixir/1.19.5/Tuple.html), [List](https://hexdocs.pm/elixir/1.19.5/List.html), [Kernel](https://hexdocs.pm/elixir/1.19.5/Kernel.html), and [match and pin special forms](https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html) document these contracts. The observed outputs establish what these fixtures do; the installed contracts establish the broader access, update, and failure rules.

Keep the bridge in mind: expressions construct values, patterns describe acceptable values, and bindings name either whole values or selected parts without mutating them. Tuple positions are exact; a list's head/tail pattern follows its first cons cell; `_` discards a binding, repeated variables require consistency, and `^` makes a prior binding a requirement.

The next chapter, **Keys, presence, and case**, will give facts names rather than only positions and let different expected shapes select different paths. The two `nil` results from `List.first/1` are a reason to care about presence explicitly, not evidence that an empty list and a present `nil` are the same thing.

---

[Previous: 01](01-values-and-bindings.md) · [Course](README.md) · [Next: 03](03-keys-and-case.md)
