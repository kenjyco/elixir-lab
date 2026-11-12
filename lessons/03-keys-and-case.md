# 03 · Keys, presence, and case

How can a program preserve the difference between a missing field and a present empty value? At the end of [Shapes, lists, and matching](02-shapes-and-matching.md), `List.first([])` and `List.first([nil])` both returned `nil`. The collections were different, but that operation's result did not preserve the difference. Once information has been collapsed into a shared default, later code cannot recover it from that result alone.

This chapter carries that question into named fields. A map lets us associate keys with values; a lookup contract determines whether we retain evidence that a key was present. Patterns can then turn that evidence into a choice of behavior. These are connected decisions: how we represent data affects what we can know, and what we know affects which branch we can select.

The original specifications are [008: maps](../goals/008-maps.md), [009: fetch](../goals/009-map-fetch.md), [010: put](../goals/010-map-put.md), and [011: case](../goals/011-case.md). We will use four successful scripts and one isolated failure companion. **Every shell command below runs from the `elixir-lab` repository root**, each script in a fresh process. No bindings from earlier runs are required.

## Give facts keys rather than positions

The opening binding in [the maps script](../examples/008-maps.exs) is:

```elixir
order = %{"drink" => "tea", "size" => 2}
```

`%{` and `}` enclose a **map**, a collection of key–value associations. Inside, `=>` associates the key on its left with the value on its right; commas separate entries. Here the string key `"drink"` has the string value `"tea"`, and the string key `"size"` has the integer value `2`. `%{}` with nothing inside is an empty map.

A map has unique keys. Unlike a tuple position, a key names the fact we want: we request `"size"` rather than remembering that position 1 means size. Maps do not promise a traversal order, and the order of entries in a printed map is not an interface to rely on. We will observe individual values and entry counts instead.

Keys are compared **exactly**. Recall that atoms and strings are different kinds of values: `:drink` is not `"drink"`. A lookup does not automatically convert one to the other. More generally, exact key identity also keeps integer and float keys distinct rather than using the numeric relaxation of `==`.

The script later constructs atom-key maps in two spellings:

```elixir
atom_order = %{:drink => "tea", :size => 2}
shorthand_order = %{drink: "tea", size: 2}
```

For atom keys, `drink:` is shorthand for `:drink =>`. It is not shorthand for the string key `"drink"`. These two literals represent equal maps; neither represents the original string-key map. This is a syntax convenience, not a different type of collection.

A map can also be a pattern. The maps script includes:

```elixir
%{"size" => size} = order
IO.inspect(size)
```

On the left of `=`, the notation requires a map containing the string key `"size"`, and binds `size` to that entry's value. It prints `2`. This is a **subset pattern**: it specifies required entries, not every entry the map may contain. The extra `"drink"` entry is allowed. That differs from a tuple pattern, whose number of positions must match exactly.

A required map key must exist. If it were absent, this direct match would raise `MatchError`; it would not silently bind `size` to `nil`. Conversely, a present key whose value is `nil` can match a variable payload. Requiring presence and requiring a particular payload are separate demands.

## A convenient default can erase evidence

Now that the map syntax is established, read these consecutive calls from the maps script:

```elixir
IO.inspect(map_size(order))
IO.inspect(Map.get(order, "drink"))
IO.inspect(Map.get(order, "drink", :missing))
IO.inspect(Map.get(order, "topping", :missing))
```

`map_size/1` is a Kernel operation that returns the number of entries. It returns `2` here. `Map.get/2` takes a map and a key, returning the stored value when present or `nil` when absent. `Map.get/3` adds a third argument: the fallback to return **only if the key is absent**. These three lookups print `"tea"`, `"tea"`, and `:missing`.

The same script changes the key type, looking up `:drink` in the string-key map with fallback `:missing`. That prints `:missing`: similar spelling is not key identity. It also reads `"drink"` from the atom-key shorthand map and gets `:missing` again. Choose the key representation deliberately and use it consistently.

The more subtle changed input is:

```elixir
nil_order = %{"drink" => nil, "size" => 2}
IO.inspect(map_size(nil_order))
IO.inspect(Map.get(nil_order, "drink"))
IO.inspect(Map.get(nil_order, "topping"))
```

This prints `2`, `nil`, `nil`. The `"drink"` entry exists, even though its payload is `nil`. The `"topping"` entry does not exist. As with `List.first/1`, the defaulted result alone loses the distinction.

An explicit default does not mean “replace empty or falsey values.” The next two calls are:

```elixir
IO.inspect(Map.get(nil_order, "drink", :missing))
IO.inspect(Map.get(nil_order, "topping", :missing))
```

They print `nil`, then `:missing`. A stored `nil` is returned as stored. But choosing a special-looking atom as a default still does not make `get` an unconditional presence test: if that same atom can be stored as a payload, its returned value could mean either presence or absence.

Run the script from the repository root:

```sh
elixir examples/008-maps.exs
```

Read its output in source order. It first shows the four baseline results above, then the subset extraction and tuple-versus-map size reads, all `2`. Next come the key-type comparisons, and finally the `nil` cases. The observations concern exact keys and returned values, not map display order.

## Keep presence outside the payload

[The fetch script](../examples/009-map-fetch.exs) starts with three deliberately different payloads:

```elixir
values = %{"full" => "tea", "empty" => "", "unset" => nil}
```

`""` is a string with no characters. `nil` is an atom value. Neither removes an entry. This map has three keys, including both `"empty"` and `"unset"`.

`Map.fetch/2` takes a map and a key, but returns a different contract from `get`: **presence is wrapped around the payload**. If the key exists, it returns the two-element tuple `{:ok, payload}`. If not, it returns the bare atom `:error`—not an error tuple, not `nil`, and not an exception.

The script's first four inspections establish the distinction:

```elixir
IO.inspect(Map.fetch(values, "full"))
IO.inspect(Map.fetch(values, "empty"))
IO.inspect(Map.fetch(values, "unset"))
IO.inspect(Map.fetch(values, "missing"))
```

| Requested key | Present? | Returned term |
| --- | --- | --- |
| `"full"` | Yes | `{:ok, "tea"}` |
| `"empty"` | Yes | `{:ok, ""}` |
| `"unset"` | Yes | `{:ok, nil}` |
| `"missing"` | No | `:error` |

The outer shape distinguishes presence from absence independently of the inner value. In particular, `{:ok, nil}` is a successful report of a present key. It does not say that `nil` is useful application data. `fetch` checks presence, not whether a drink name is nonempty text or otherwise valid for the program's domain.

The existing changed-input pair holds the key constant and changes the map:

```elixir
IO.inspect(Map.fetch(%{}, "empty"))
IO.inspect(Map.fetch(values, "empty"))
```

An empty map yields `:error`; the map with the empty-string entry yields `{:ok, ""}`. Empty container, absent key, and empty payload are different facts.

The script then contrasts `Map.get/3` with `""` as the fallback: both the present empty-string lookup and the absent lookup return `""`. Its last two `Map.get/2` calls likewise return `nil` for stored `nil` and absence. Run it from the repository root:

```sh
elixir examples/009-map-fetch.exs
```

Its complete output is:

```text
{:ok, "tea"}
{:ok, ""}
{:ok, nil}
:error
:error
{:ok, ""}
""
""
nil
nil
```

Use `get` when sharing a fallback is the intended policy. Use `fetch` when the next step needs evidence of presence. The library supplies that evidence; it does not choose the policy for us.

## An update produces another map, not a changed past

Before choosing behavior from those results, consider how to retain the before-and-after facts. [The put script](../examples/010-map-put.exs) begins:

```elixir
original = %{"drink" => "tea"}
replacement = Map.put(original, "drink", "coffee")
```

`Map.put/3` takes a map, a key, and a value. It returns a map with that value under the key, replacing the old value if the key exists or inserting an entry if it does not. It does not mutate the input map. The returned map is bound to `replacement`, leaving `original` available.

The script fetches `"drink"` from each and counts their entries. It then inserts `"size"` into `original`, and separately inserts into an empty map. These existing changes distinguish replacement from insertion:

| Operation | Old lookup | New lookup | Old size → new size |
| --- | --- | --- | --- |
| Replace `"drink"` with `"coffee"` | `{:ok, "tea"}` | `{:ok, "coffee"}` | `1` → `1` |
| Insert `"size"` with `2` | `:error` | `{:ok, 2}` | `1` → `2` |
| Insert `"size"` into `%{}` | `:error` | `{:ok, 2}` | `0` → `1` |

Replacement does not create a second entry with the same key. Insertion increases the number of entries because the exact key was previously absent. Both operations leave the source available with its original facts.

The final section deliberately reuses a name:

```elixir
saved = original
original = Map.put(original, "drink", "coffee")
```

Evaluate the right side using the current `original`, then rebind the left name to the result. Afterward, fetching from `saved` still returns `{:ok, "tea"}`, while fetching from `original` returns `{:ok, "coffee"}`. Both sizes are `1`. This is the earlier binding model applied to maps, not a special mutation mechanism.

Run from the repository root:

```sh
elixir examples/010-map-put.exs
```

Its output comes in four groups of four lines: the three table rows, followed by the saved-versus-rebound comparison. Keeping an old value available does not require a claim that updates deep-copy every nested value, nor does this example establish performance or physical-memory costs.

Choose `Map.put/3` when inserting or replacing is acceptable. It returns a map, not a presence report. If absence should lead to a different decision, fetch first and use the returned evidence to choose behavior.

## Patterns become control flow

A direct `=` requires a successful match to continue. A `case` instead tries alternative patterns. A **clause** is a pattern paired with the code to run when it matches. [The case script](../examples/011-case.exs) starts its decision with this exact excerpt:

```elixir
value = "outside"
message =
  case Map.fetch(values, "full") do
    {:ok, ""} -> "empty"
    {:ok, value} ->
      IO.inspect(value)
      "found"
    :error -> "missing"
  end
```

Here `values` is the same three-entry literal used in the fetch example. Read the punctuation and evaluation order:

1. `case` evaluates the expression after it, here the fetch call, and tests that result against the clauses in source order.
2. `do` begins the clause block and `end` closes it.
3. `->` separates a clause's pattern from its body. A body may contain one expression or several, as the second clause does.
4. The **first matching clause wins**. Only its body runs; the body's last expression becomes the value of the whole `case`.
5. The outer `message =` binds that returned value. A line break after `=` does not change this relationship.

For `"full"`, fetch returns `{:ok, "tea"}`. The pattern `{:ok, ""}` does not match because the payload is not empty text. This failed attempt is normal selection, not a `MatchError`. The next pattern accepts any payload in a two-element tuple tagged `:ok`, so it binds its branch-local `value` to `"tea"`. The body inspects it, then returns `"found"`. Inspection is not the final expression here; the message string is.

The outer `value` remains `"outside"`. Names introduced or rebound inside a clause do not leak into the surrounding context or overwrite an outer binding. The inner `value` and outer `value` are separate bindings. As in earlier patterns, an unpinned variable is not a requirement to equal an older binding. To carry the decision outward, return a value from the branch and bind the whole `case` result outside, as `message` does.

### Specific cases must precede general ones

The next decision requests `"empty"` and omits the general-success branch's inspection, marking its now-unused payload `_value`:

```elixir
message =
  case Map.fetch(values, "empty") do
    {:ok, ""} -> "empty"
    {:ok, _value} -> "found"
    :error -> "missing"
  end
IO.inspect(message)
```

`_value` is an ordinary variable binding marked by its leading underscore as intentionally unused. Unlike the wildcard `_`, it has a name; here the body deliberately does not read it. Neither notation removes the tuple's shape requirements.

Both success patterns could match `{:ok, ""}`. Putting the specific empty-string clause first preserves the distinction. If the general presence clause came first, it would consume that input and return `"found"`; `case` does not search for the “most specific” match after finding a match.

The remaining existing inputs complete the policy:

| Fetch result | Selected pattern | Case result |
| --- | --- | --- |
| `{:ok, "tea"}` | General presence | `"found"` |
| `{:ok, ""}` | Specific empty string | `"empty"` |
| `:error` | Bare `:error` | `"missing"` |
| `{:ok, nil}` | General presence | `"found"` |

Present `nil` is found, not missing and not empty text. These messages classify presence and one particular payload; they do not validate that every found payload is a nonempty string. No truthiness test is involved.

Run the successful script from the repository root:

```sh
elixir examples/011-case.exs
```

Its complete output is:

```text
"tea"
"outside"
true
"found"
"empty"
"missing"
{:ok, nil}
"found"
```

The first line is printed inside the selected branch. The next two demonstrate that the outer binding survived unchanged. The remaining lines expose the returned messages and the present-`nil` fetch result.

## Exhausting the choices is different from skipping one

[The isolated failure companion](../examples/011-case-failure.exs) omits the absence clause:

```elixir
case Map.fetch(%{"full" => "tea"}, "missing") do
  {:ok, ""} -> "empty"
  {:ok, _value} -> "found"
end
```

Run this **separately**, from the repository root, as an intentional nonzero run:

```sh
elixir examples/011-case-failure.exs
```

Expected outcome: **`CaseClauseError` and nonzero exit status**. Fetch itself successfully returns the ordinary atom `:error`. Neither tuple pattern accepts that atom, so clause selection is exhausted. There is no selected body whose value the `case` can return. The unhandled exception stops normal script evaluation; incidental stack-trace details are not the contract.

Keep four events distinct:

- `Map.fetch/2` returning `:error` is an ordinary absence result.
- A nonmatching `case` clause is a normal step toward trying the next clause.
- A failed direct `=` match raises `MatchError`, as in the previous chapter.
- A `case` with no matching clause raises `CaseClauseError`.

The successful script explicitly covers both shapes that fetch promises: a tagged presence tuple and the bare absence atom. It further splits the presence tuple into empty text and everything else. We do not need a blanket catch-all to hide unexpected shapes.

## Keep the contract through the decision

The versioned [Map documentation](https://hexdocs.pm/elixir/1.19.5/Map.html), especially [get](https://hexdocs.pm/elixir/1.19.5/Map.html#get/3), [fetch](https://hexdocs.pm/elixir/1.19.5/Map.html#fetch/2), and [put](https://hexdocs.pm/elixir/1.19.5/Map.html#put/3), gives the standard-library contracts. The [case special form](https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#case/2) documents first-match selection and clause-local scope. Our five scripts supply concrete observations, not promises about map print order.

The connected model is now small enough to carry forward: keys identify facts exactly; map patterns require a subset of entries; `get` supplies a fallback when absence may share a value; `fetch` preserves presence separately from any payload; `put` returns a map without changing the old one. Finally, `case` uses those preserved shapes to select the first matching branch and return its result.

The next chapter, **Functions carry contracts and behavior**, will give reusable behavior a named boundary. The repeated decisions here already show why that boundary will matter, but their meaning must remain grounded in the data contract: a found value, an empty string, and a missing key are not interchangeable facts.

---

[Previous: 02](02-shapes-and-matching.md) · [Course](README.md) · [Next: 04](04-functions-and-closures.md)
