# 02 · Shapes, lists, and matching

How can a value describe several facts, and how can a pattern demand them? In [Chapter 01](01-values-and-bindings.md), the left side of `=` was a name for a whole value. Here we'll build a value out of parts, then use the left side to name just the parts we need.

Read the excerpts in order for each script. The output beside an excerpt is the part of the run it produces. Run each command from the repository root. Each script supplies its own inputs.

## A tuple gives each fact a fixed position

Suppose an order has a status and a drink. A **tuple** groups values in curly braces, separated by commas. It has a fixed number of positions, numbered from zero. We can agree that the first position holds a **tag**, a label for how to read the rest, and the next holds its **payload**, the data that goes with it. That agreement gives the positions meaning. Putting an atom first doesn't check what we put beside it.

In the [tuple script](../examples/005-tuples.exs), `tuple_size` counts positions and `elem` takes a tuple and the index to read. Both come from Kernel and can be called without a module name.

```elixir
pair = {:ok, "tea"}

IO.inspect(tuple_size(pair))
IO.inspect(elem(pair, 0))
IO.inspect(elem(pair, 1))
```

What three values reach the print calls, starting with the count?

```text
2
:ok
"tea"
```

There are two positions even though the last index is one. Reading a position gives the value there. To replace a value, `put_elem` takes the tuple, an existing index, and the value to put there. It returns a tuple of the same size.

```elixir
updated_pair = put_elem(pair, 1, "coffee")
IO.inspect(pair)
IO.inspect(updated_pair)
```

Which name will give you the tea order after the replacement? Predict both lines.

```text
{:ok, "tea"}
{:ok, "coffee"}
```

`put_elem` returns a new tuple. The script binds it to `updated_pair`, and `pair` still holds the original tea order. Reading an element or the size takes constant time. Replacing an element copies the outer tuple, with work proportional to its size.

> See official docs on: [Tuples](https://hexdocs.pm/elixir/1.19.5/Tuple.html), [tuple_size](https://hexdocs.pm/elixir/1.19.5/Kernel.html#tuple_size/1), [elem](https://hexdocs.pm/elixir/1.19.5/Kernel.html#elem/2), [put_elem](https://hexdocs.pm/elixir/1.19.5/Kernel.html#put_elem/3).

The same script changes the payload to empty text.

```elixir
empty_pair = {:ok, ""}
IO.inspect(tuple_size(empty_pair))
IO.inspect(elem(empty_pair, 0))
IO.inspect(elem(empty_pair, 1))
```

Which of the first three results changes? Run the whole script and compare its last three lines with its first three.

```sh
elixir examples/005-tuples.exs
```

```text
2
:ok
""
```

The string has zero characters and still occupies one position. What happens if we ask for a position the tuple doesn't have?

### A position outside the shape is an error

The [separate tuple companion](../examples/005-tuples-failure.exs) uses the same tea order.

```elixir
pair = {:ok, "tea"}
IO.inspect(elem(pair, 2))
```

Count the valid indices. Can the inner call supply anything for the outer call to print? Run this intentional failure on its own.

```sh
elixir examples/005-tuples-failure.exs
```

The expected outcome is **ArgumentError** and a nonzero exit. On Elixir 1.19.5 this run exited 1, printed nothing to standard output, and reported an out-of-range argument. Index 2 would be a third position. Evaluation stops inside `elem`, before inspection receives a value. An index must be at least zero and smaller than the tuple size.

## Build a list from the front

A **list** keeps elements in order. Square brackets enclose its elements, and `[]` is the empty list. A nonempty list starts with a **cons cell**, which holds a first element (the **head**) and the rest (the **tail**). In a **proper list**, following successive tails eventually reaches `[]`. A chain ending in some other value is called improper. The [list script](../examples/006-lists.exs) works with proper lists.

Inside brackets, a vertical bar lets you construct one cell by putting a head before an existing tail. On a nonempty list, `hd` reads the head and `tl` returns the tail. Use `length` to count the elements.

```elixir
tail = [20, 30]
list = [10 | tail]

IO.inspect(list)
IO.inspect(hd(list))
IO.inspect(tl(list))
IO.inspect(length(list))
```

Trace the construction from the two-element tail. What order will the full list print in? What will be left after taking its first cell's tail?

```text
[10, 20, 30]
10
[20, 30]
3
```

The four lines above are the script’s output. The diagram and table below illustrate how to follow the same list. Follow the arrows from one cell to its tail. They show conceptual links without measuring where the cells sit in memory.

```text
list --> [head: 10 | tail] --> [head: 20 | tail] --> [head: 30 | tail] --> []
                               ^
                               tail refers to this remaining list
```

Start at `list`. In each row, follow the tail to find the remaining list in the next row.

| Remaining list | Head | Tail |
| --- | --- | --- |
| `[10, 20, 30]` | `10` | `[20, 30]` |
| `[20, 30]` | `20` | `[30]` |
| `[30]` | `30` | `[]` |
| `[]` | No head | No tail |

The last cell holds 30. Its tail is `[]`, where the chain ends. Reading the first head or tail takes constant time. Counting the elements walks the chain, as does reaching a later position.

> See official docs on: [Lists](https://hexdocs.pm/elixir/1.19.5/List.html), [hd](https://hexdocs.pm/elixir/1.19.5/Kernel.html#hd/1), [tl](https://hexdocs.pm/elixir/1.19.5/Kernel.html#tl/1), [length](https://hexdocs.pm/elixir/1.19.5/Kernel.html#length/1).

The bar adds one element at the front. The `++` operator concatenates two lists in left-to-right order. The last inspection below constructs a fresh list whose elements have different types.

```elixir
prepended = [5 | list]
appended = list ++ [40]
IO.inspect(prepended)
IO.inspect(appended)
IO.inspect(list)

IO.inspect([10, :ok, "tea", nil])
```

Where will 5 and 40 appear? Which elements will the third inspection find in the earlier list?

```text
[5, 10, 20, 30]
[10, 20, 30, 40]
[10, 20, 30]
[10, :ok, "tea", nil]
```

Prepending 5 takes constant time because it builds one cell with the earlier list as its tail. To attach `[40]`, concatenation walks and copies the cells of the left list. Its work is proportional to the length of that list. The old list remains available in both cases.

> See official docs on: [List concatenation](https://hexdocs.pm/elixir/1.19.5/Kernel.html#++/2).

The mixed list includes the atom `nil` as an element. If a first-element lookup gives us `nil`, how can we tell an empty list from one whose first element is `nil`?

### What can a first value tell us?

`List.first` reads the first element if there is one and uses a default of `nil` for an empty list. Compare the two inputs at the end of the same script.

```elixir
empty = []
IO.inspect(empty)
IO.inspect(length(empty))
IO.inspect(List.first(empty))
IO.inspect(List.first([nil]))
IO.inspect(length([nil]))
```

Predict the two lengths and the two first values. Which operation lets you tell the inputs apart? Run the script and check its last five lines.

```sh
elixir examples/006-lists.exs
```

```text
[]
0
nil
nil
1
```

The brackets in `[nil]` enclose one element, and that element happens to be the default that `List.first` uses for an empty list. A result of `nil` alone leaves both possibilities open.

> See official docs on: [List.first](https://hexdocs.pm/elixir/1.19.5/List.html#first/1).

The [list companion](../examples/006-lists-failure.exs) asks for a head directly.

```elixir
IO.inspect(hd([]))
```

Which cell could supply that head? Run this intentional failure separately and compare it with the successful empty-list lookup.

```sh
elixir examples/006-lists-failure.exs
```

Expect **ArgumentError** and a nonzero exit. The recorded run exited 1 and reported that the argument must be a nonempty list. There was no first cell, so `hd` could supply no value to print. The same nonempty-list requirement applies to `tl`. This companion calls only `hd`.

## Turn construction into a requirement

Read a match from the right. An **expression** there produces a value. A **pattern** on the left describes the shape it must fit. Matching can bind names inside that shape, a way of extracting parts called **destructuring**. A literal in a pattern requires that exact value. In the [matching script](../examples/007-matching.exs), compare the braces with the brackets.

```elixir
{:ok, value} = {:ok, 12}
IO.inspect(value)

[head | tail] = [10, 20, 30]
IO.inspect(head)
IO.inspect(tail)
```

Which tuple position can bind `value`? Does `tail` receive one number or a list? Predict the three inspections.

```text
12
10
[20, 30]
```

The tuple must have two positions and the first must contain the atom `:ok`. The second supplies `value`. The list pattern requires a first cell and names its two parts. It doesn't require exactly two elements or test that the remaining tail is proper. The actual tail here is a proper list.

### Choose which parts must agree

The wildcard `_` accepts one part without binding a readable name. Repeating a name within one pattern adds a different requirement. Both occurrences must match the same value.

```elixir
{tag, _} = {:ok, 12}
IO.inspect(tag)

# Both positions must agree within this one pattern.
{same, same} = {4, 4}
IO.inspect(same)
```

Which part of the first tuple gets a name? In the second, what single value can satisfy both positions?

```text
:ok
4
```

The first match binds the tag and ignores the payload while still requiring its position. In the second, both fours agree, so one binding suffices. What if the value we need to agree with already has a name from an earlier line?

### Compare a pin with an equality question

A **pin**, written `^` before a bound name, requires its existing value in a pattern. On success `=` returns the entire right-hand value. The equality operator `==` asks a question and returns a boolean. Compare them while `value` still holds the extracted payload.

```elixir
expected = 12
IO.inspect(^expected = value)

IO.inspect(value == 12)
IO.inspect(value == 13)
```

Predict all three lines. What kind of value does the successful match return? What does each equality question return?

```text
12
true
false
```

The pin requires the earlier binding of `expected`, and the match returns the integer. Both equality questions complete normally, including the one answered with `false`. For numbers, `==` also allows equality across integer and float types. A pinned pattern requires an exact match.

> See official docs on: [Match](https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#=/2), [Pin](https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#%5E/1), [Equality](https://hexdocs.pm/elixir/1.19.5/Kernel.html#==/2).

The last match in this script has an ordinary, unpinned name on the left.

```elixir
saved = value
value = value + 1
IO.inspect(saved)
IO.inspect(value)
```

Which binding does the addition read? Predict the last two lines, then replay the successful matches in order.

```sh
elixir examples/007-matching.exs
```

```text
12
13
```

The addition uses the earlier 12. The unpinned name receives the sum, while `saved` keeps the value it already held.

## Two different requirements, two isolated failed matches

The [pin companion](../examples/007-matching-pin-failure.exs) changes the incoming number.

```elixir
value = 12
^value = 13
```

Can the left side take a new binding here? Run this intentional failure in its own process.

```sh
elixir examples/007-matching-pin-failure.exs
```

Expect **MatchError** and a nonzero exit. The recorded run exited 1 and showed the unmatched right-hand value `13`. The pin requires the previously bound 12. Removing the pin would permit rebinding, as in the successful script.

Now examine the [shape companion](../examples/007-matching-shape-failure.exs).

```elixir
{:ok, _} = {:ok, 12, 13}
```

The tag agrees. How many positions does each side require or supply? Run this intentional failure separately.

```sh
elixir examples/007-matching-shape-failure.exs
```

Again, expect **MatchError** and a nonzero exit. This run exited 1 and displayed the whole right-hand tuple, `{:ok, 12, 13}`. The wildcard accepts any one payload, but the pattern has only two positions. The pin failed on a particular value. This match fails on the number of positions.

Choose a tuple for a fixed set of facts whose positions have agreed meanings, like the tag and payload. Choose a list for an ordered collection, especially when adding elements at the front. Use `elem` to read a known position. Use a pattern to require a shape and name its parts together. Use `==` to ask whether two values are equal and get a boolean answer.

Recall that `List.first` gave the same result for `[]` and `[nil]`. In Chapter 03, we'll give facts names and choose a lookup that remembers whether a named field was present.

---

[Previous: 01](01-values-and-bindings.md) · [Course](README.md) · [Next: 03](03-keys-and-case.md)
