# 03 · Keys, presence, and case

How can a program preserve the difference between a missing field and a present empty value? In [Chapter 02](02-shapes-and-matching.md), reading the first value from either `[]` or `[nil]` gave us `nil`. Let's see what a lookup can tell us when we ask for a field by name.

Read the excerpts for each script in order. Run the commands from the repository root, each in a fresh process.

## Give facts keys rather than positions

A **map** associates keys with values. The spelling `%{}` constructs an empty map. Inside the braces, `=>` associates the key on the left with the value on the right, and commas separate entries. Each exact key has one associated value. You can request that key regardless of the order in which entries happen to print.

The [maps script](../examples/008-maps.exs) starts with string keys. `map_size` counts the entries. `Map.get` takes a map and a key and returns the stored value if the key exists. For an absent key it uses a fallback. The fallback defaults to `nil`, or you can choose one with a third argument.

```elixir
order = %{"drink" => "tea", "size" => 2}

IO.inspect(map_size(order))
IO.inspect(Map.get(order, "drink"))
IO.inspect(Map.get(order, "drink", :missing))
IO.inspect(Map.get(order, "topping", :missing))
```

How many entries are there? At which call, if any, will you first see the chosen fallback?

```text
2
"tea"
"tea"
:missing
```

Both drink lookups find the stored tea. Only the topping lookup needs its fallback.

> See official docs on: [Maps](https://hexdocs.pm/elixir/1.19.5/Map.html), [map_size](https://hexdocs.pm/elixir/1.19.5/Kernel.html#map_size/1), [Map.get](https://hexdocs.pm/elixir/1.19.5/Map.html#get/3).

On the left of `=`, map notation becomes a **subset pattern**. Each named key must exist, and its value must fit the corresponding pattern. Compare that way of extracting a field with two ways of reading it directly.

```elixir
%{"size" => size} = order
IO.inspect(size)

positional_order = {"tea", 2}
IO.inspect(elem(positional_order, 1))
IO.inspect(Map.get(order, "size"))
```

Will the extra drink entry prevent the match? What will each of the three inspections print?

```text
2
2
2
```

The pattern requires only the size entry. The extra drink entry is allowed, and the match binds `size` from the required entry. If the key were absent, the direct match would raise `MatchError`. The tuple read works because we know what position 1 means. The map read gets the same fact by its name.

### Which key did you ask for?

An atom and a string are different values, even if they have the same letters. Map keys are compared exactly. The integer `2` and the float `2.0` can name separate entries, even though `==` considers those numbers equal. For atom keys, `drink:` inside a map is shorthand for `:drink =>`. The next calls change the requested key first, then construct two atom-key maps.

```elixir
IO.inspect(Map.get(order, :drink, :missing))

# Compare the two spellings of atom keys.
atom_order = %{:drink => "tea", :size => 2}
shorthand_order = %{drink: "tea", size: 2}
IO.inspect(Map.get(atom_order, :drink))
IO.inspect(atom_order == shorthand_order)
IO.inspect(Map.get(shorthand_order, "drink", :missing))
```

For each lookup, compare the key's type with the one in the map being read. Which calls will need the fallback? Will the two atom-key spellings compare equal?

```text
:missing
"tea"
true
:missing
```

The first lookup asks the string-key map for an atom. The middle two lines show that the atom key works in the new map and that the shorthand describes the same map. The last lookup asks that shorthand map for a string.

Now change just the drink payload. The same script checks two keys twice, first with the default fallback and then with an explicit one.

```elixir
nil_order = %{"drink" => nil, "size" => 2}
IO.inspect(map_size(nil_order))
IO.inspect(Map.get(nil_order, "drink"))
IO.inspect(Map.get(nil_order, "topping"))

IO.inspect(Map.get(nil_order, "drink", :missing))
IO.inspect(Map.get(nil_order, "topping", :missing))
```

Does the map still have a drink entry? Predict the count and both pairs of lookups, then check the last five lines of the run.

```sh
elixir examples/008-maps.exs
```

```text
2
nil
nil
nil
:missing
```

The first pair collapses two facts into the same value. The second pair distinguishes these particular inputs because the fallback differs from the stored `nil`. If `:missing` itself could be stored, receiving it from `get` would leave the same question open.

## Keep presence outside the payload

`Map.fetch` keeps evidence of presence in the **shape** of its result. A present key produces the tuple `{:ok, value}`, with the stored value in the second position. An absent key produces the atom `:error`. Both are ordinary return values. Follow the four requests in the [fetch script](../examples/009-map-fetch.exs).

```elixir
values = %{"full" => "tea", "empty" => "", "unset" => nil}

IO.inspect(Map.fetch(values, "full"))
IO.inspect(Map.fetch(values, "empty"))
IO.inspect(Map.fetch(values, "unset"))
IO.inspect(Map.fetch(values, "missing"))
```

For each key, decide first whether it exists, then what belongs inside the tuple if there is one. Which call can return a bare atom?

```text
{:ok, "tea"}
{:ok, ""}
{:ok, nil}
:error
```

Empty text and `nil` each arrive inside a success tuple. The tag tells us the lookup found the key. Whether the payload is an acceptable drink name is a separate question. The script continues after printing `:error`.

> See official docs on: [Map.fetch](https://hexdocs.pm/elixir/1.19.5/Map.html#fetch/2).

Keep the key fixed and vary the map. Then read the same two maps with an empty-string fallback.

```elixir
IO.inspect(Map.fetch(%{}, "empty"))
IO.inspect(Map.fetch(values, "empty"))

# Use a fallback that could itself be stored.
IO.inspect(Map.get(values, "empty", ""))
IO.inspect(Map.get(%{}, "empty", ""))
```

Which pair of results lets you reconstruct which map contained the key?

```text
:error
{:ok, ""}
""
""
```

The first call searched an empty map. The second found a key holding an empty string. With `get`, the fallback and the stored string print alike. The script closes by changing which payload can coincide with the default.

```elixir
IO.inspect(Map.get(values, "unset"))
IO.inspect(Map.get(values, "missing"))
```

Which of these requests is a miss? Can you identify it from its printed line alone? Run the script and check the last pair.

```sh
elixir examples/009-map-fetch.exs
```

```text
nil
nil
```

Only the second key is missing. Choose `get` when you want the same value to serve both situations. Choose `fetch` when the next decision needs the difference.

> See official docs on: [Map.get](https://hexdocs.pm/elixir/1.19.5/Map.html#get/3).

## Compare a map before and after an update

`Map.put` takes a map, a key and a value. It returns a map with that association, replacing an existing entry or inserting a new one. The [put script](../examples/010-map-put.exs) keeps the returned map under a second name. Each group prints two fetch results followed by two entry counts.

```elixir
original = %{"drink" => "tea"}
replacement = Map.put(original, "drink", "coffee")

IO.inspect(Map.fetch(original, "drink"))
IO.inspect(Map.fetch(replacement, "drink"))
IO.inspect(map_size(original))
IO.inspect(map_size(replacement))
```

What will each map report for the drink? Will either contain two entries?

```text
{:ok, "tea"}
{:ok, "coffee"}
1
1
```

The exact key already existed, so the replacement changes its payload and preserves the count. The first fetch still finds tea in the input map.

> See official docs on: [Map.put](https://hexdocs.pm/elixir/1.19.5/Map.html#put/3), [Map.fetch](https://hexdocs.pm/elixir/1.19.5/Map.html#fetch/2).

For the next comparison, start again from the original tea order. Then try the same insertion into an empty map.

```elixir
inserted = Map.put(original, "size", 2)

IO.inspect(Map.fetch(original, "size"))
IO.inspect(Map.fetch(inserted, "size"))
IO.inspect(map_size(original))
IO.inspect(map_size(inserted))

empty = %{}
one_entry = Map.put(empty, "size", 2)

IO.inspect(Map.fetch(empty, "size"))
IO.inspect(Map.fetch(one_entry, "size"))
IO.inspect(map_size(empty))
IO.inspect(map_size(one_entry))
```

In each group, predict both lookups of the size field and the two counts. Which results depend on how many entries were there to begin with?

| Starting map | Fetch before | Fetch after | Count before | Count after |
| --- | --- | --- | --- | --- |
| Tea order | `:error` | `{:ok, 2}` | `1` | `2` |
| Empty map | `:error` | `{:ok, 2}` | `0` | `1` |

Read each row from left to right after the starting map to follow the output. Both insertions add one previously absent key. The first result also keeps the drink entry.

What happens if we reuse the original name? Follow the right side of the second binding before following the left.

```elixir
saved = original
original = Map.put(original, "drink", "coffee")

IO.inspect(Map.fetch(saved, "drink"))
IO.inspect(Map.fetch(original, "drink"))
IO.inspect(map_size(saved))
IO.inspect(map_size(original))
```

Predict the two fetches and counts. Run the script and compare the first group with the last.

```sh
elixir examples/010-map-put.exs
```

```text
{:ok, "tea"}
{:ok, "coffee"}
1
1
```

In the first group the earlier map was named `original`. Now `saved` names it, while `original` names the replacement. `Map.put` leaves its input map unchanged. Rebinding `original` changes which map that name refers to. The map held by `saved` still contains tea. Use `put` when either insertion or replacement is acceptable. Its result is the updated map. Use `fetch` when you need to know whether the key already exists.

## Patterns become control flow

Suppose we want a message for a drink lookup. A `case` evaluates one expression and tries its result against **clauses** in order. Each clause pairs a pattern with a body. The arrow `->` separates the two, `do` starts the clauses, and `end` closes the decision. Elixir runs the first matching body. Its final expression supplies the value of the entire `case`.

The [case script](../examples/011-case.exs) sets up the three payloads again. Watch the name `value`. An unpinned variable in a clause pattern can bind the payload for use inside that branch.

```elixir
values = %{"full" => "tea", "empty" => "", "unset" => nil}

# Compare this binding with the name used inside the clause.
value = "outside"
message =
  case Map.fetch(values, "full") do
    {:ok, ""} -> "empty"
    {:ok, value} ->
      IO.inspect(value)
      "found"
    :error -> "missing"
  end

IO.inspect(value)
IO.inspect(value == "outside")
IO.inspect(message)
```

Trace the fetch result past the patterns in order. Which inspection runs inside the chosen body? Which expression supplies `message`? Predict the four printed lines in order.

```text
"tea"
"outside"
true
"found"
```

The empty-string pattern was skipped. Skipping a clause is an ordinary step in selection. The next pattern bound the payload to the branch's `value`. The branch printed the tea and then evaluated its last expression, the string `"found"`. Outside, the first two inspections read the earlier binding. Binding the same name inside the branch has local scope and leaves the outer binding intact. The last one reads the returned message.

> See official docs on: [Case expressions](https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#case/2), [Fetch results](https://hexdocs.pm/elixir/1.19.5/Map.html#fetch/2).

### Follow the first matching clause

The next decision requests the empty payload. The name `_value` is an ordinary variable marked as intentionally unused by its leading underscore. The surrounding tuple pattern still requires the tag and a payload.

```elixir
message =
  case Map.fetch(values, "empty") do
    {:ok, ""} -> "empty"
    {:ok, _value} -> "found"
    :error -> "missing"
  end
IO.inspect(message)
```

How many patterns could accept this result? Which one's body will actually run?

```text
"empty"
```

Both tuple patterns fit. The specific empty string comes first and gets to choose the message. Putting the general success pattern first would hide the empty-string branch. Only the order shown above runs in this example.

The next two decisions use those same clauses with different keys. The second also prints the fetch result before testing it.

```elixir
message =
  case Map.fetch(values, "missing") do
    {:ok, ""} -> "empty"
    {:ok, _value} -> "found"
    :error -> "missing"
  end
IO.inspect(message)

# Inspect the fetch result before choosing a message.
IO.inspect(Map.fetch(values, "unset"))
message =
  case Map.fetch(values, "unset") do
    {:ok, ""} -> "empty"
    {:ok, _value} -> "found"
    :error -> "missing"
  end
IO.inspect(message)
```

For the missing key and the present `nil`, predict which pattern will match. What extra line will you see between the messages? Compare the last three lines of the run.

```sh
elixir examples/011-case.exs
```

```text
"missing"
{:ok, nil}
"found"
```

The absent key returns a bare atom and reaches the third clause. The present key returns a tuple whose payload fits the general success pattern. These messages distinguish absence and empty text without requiring every found payload to be a nonempty string.

## What if the clauses run out?

The [separate case companion](../examples/011-case-failure.exs) has only the two tuple patterns.

```elixir
case Map.fetch(%{"full" => "tea"}, "missing") do
  {:ok, ""} -> "empty"
  {:ok, _value} -> "found"
end
```

Predict the value the fetch hands to `case`. Which clause, if any, can return a message for it? Run this intentional failure separately.

```sh
elixir examples/011-case-failure.exs
```

Expect **CaseClauseError** and a nonzero exit. On Elixir 1.19.5 the process exited 1 and the diagnostic displayed the unmatched value `:error`. The fetch completed normally. The exception arose afterward, when selection ran out of clauses.

A failed direct `=` raises `MatchError` because it demands one pattern. A `case` can skip a pattern and still return the value of a later body. In the successful script the bare atom selected `"missing"`. In the companion there was no body for it to select.

The case script repeats three clauses each time it turns a fetch result into a message. In Chapter 04, a named function will give callers a way to reuse a decision like this.

---

[Previous: 02](02-shapes-and-matching.md) · [Course](README.md) · [Next: 04](04-functions-and-closures.md)
