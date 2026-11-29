# 07 · Choose the information a collection preserves

Which facts must a collection retain: order, duplicates, keyed values, or a named shape? The choice is not merely about finding a container with a convenient function. It decides which distinctions remain available to the rest of the program.

In [Summaries, pipelines, and executable contracts](06-summaries-and-tests.md), a frequency map retained how often each drink occurred. In [Keys, presence, and case](03-keys-and-case.md), a defaulted lookup could erase the distinction between absence and a stored `nil`. Here we apply the same question to entire representations: what can we still know after converting the data?

**Every shell command below runs from the `elixir-lab` repository root.** Each Mix command enters `lab/` in a subshell and directs build output outside the checkout. The three examples and three focused test files already exist; no source changes are needed.

## Decide which differences matter

Consider `[:tea, :tea, :coffee]`. As a drink order, it records three selections in sequence. As a list of labels currently offered, the second `:tea` may add no useful information. As a sales summary, two teas and one coffee matter, but their sequence may not.

Compare that order with `[:coffee, :tea]`. Which differences matter to a server delivering the drinks, to someone stocking the menu, and to someone counting sales? Later we will change two options with the same key, then change a temperature field. The closing table summarizes what each representation preserves.

## Membership is not quantity

In the [set example](../lab/examples/022-sets.exs), `MapSet.new` collects distinct members and `MapSet.size` counts them. Here are the two bindings that feed the first comparison.

```elixir
selected = [:tea, :tea, :coffee]
selection_set = MapSet.new(selected)
```

If the second order were `[:coffee, :tea]`, could set membership distinguish the two orders? Could the frequency map from Chapter 06?

The script reports list length `3` and set size `2`. The size counts distinct members, also called the **cardinality**. The frequency map can still distinguish one tea from two. Neither the set nor the frequency map records which drink came first.

`MapSet.member?(selection_set, :tea)` returns `true`. Asking about `:water` returns `false`. Once the two selections of tea share one entry, the set can tell us only that tea was selected.

[The reusable function](../lab/lib/lesson_022.ex) asks which labels occur in both selections. This excerpt contains its definition:

```elixir
  def common_labels(selected, available) when is_list(selected) and is_list(available) do
    selected_set = MapSet.new(selected)
    available_set = MapSet.new(available)
    MapSet.intersection(selected_set, available_set)
  end
```

The guards and argument patterns build on [Functions carry contracts and behavior](04-functions-and-closures.md). For the supported proper-list inputs, each conversion removes repetition, and `MapSet.intersection(selected_set, available_set)` returns only members shared by both sets. With the selected drinks and `[:coffee, :water]`, the result equals `MapSet.new([:coffee])`. With `[:juice]`, the intersection is empty. Empty is a valid set result, not an error.

Do not infer order from a printed set. MapSet is a built-in struct, but its fields are private; public operations such as `member?`, `intersection`, and `size` are the interface. There is no need to inspect its representation or build a custom set implementation to solve this problem.

### A unique list preserves a different fact

The set throws away sequence information. Suppose a menu should list each drink once in the order someone first selected it. Which sequence would you expect from `[:coffee, :tea, :coffee]`?

The same example uses `Enum.uniq(selected)` to produce `[:tea, :coffee]`. This operation returns a **list**, keeping first occurrences in their original order. It removes multiplicity without discarding all sequence information.

The [existing tests](../lab/test/022-sets_test.exs) make the distinction explicit:

```elixir
    assert Enum.uniq(selected) == [:tea, :coffee]
    assert Enum.uniq(reordered) == [:coffee, :tea]
    assert length(Enum.uniq(selected)) == MapSet.size(MapSet.new(selected))
    assert length(Enum.uniq(reordered)) == MapSet.size(MapSet.new(reordered))
    assert MapSet.new(selected) == MapSet.new(reordered)
```

Here `reordered` is `[:coffee, :tea, :coffee]`. Its first-occurrence order differs, but its membership does not. Equal cardinalities do not make a unique list and a set interchangeable. Applying `Enum.uniq` after converting to a set cannot recover the source list's first-occurrence order: that order is already gone.

If repetition means quantity, use `Enum.frequencies(selected)`. It returns a map equal to `%{tea: 2, coffee: 1}`. Read the counts, not the printed map order.

> See official docs on: [Set intersection](https://hexdocs.pm/elixir/1.19.5/MapSet.html#intersection/2), [Unique elements in enumeration order](https://hexdocs.pm/elixir/1.19.5/Enum.html#uniq/1).

### Changed insertion, unchanged past

In the changed case, the script inserts `:tea` into the original set and then separately inserts `:water` into that same original. Predict the size of each returned set and whether the original will answer yes for water.

Run from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/022-sets.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/022-sets_test.exs)
```

The baseline prints list length `3`, set size `2`, membership results `true` and `false`, two successful intersection checks, `[:tea, :coffee]`, a successful cardinality comparison, and the frequency map.

The following sizes and membership results come from the recorded run. Each insertion starts from `selection_set`.

| Set inspected | Size printed | Water membership printed |
| --- | --- | --- |
| After inserting `:tea` again | `2` | — |
| After inserting `:water` | `3` | `true` |
| Original after both calls | `2` | `false` |

The dash marks a lookup the example skips. The repeated insertion compares equal to the original. The disjoint intersection compares equal to an empty set and has size `0`.

The focused result is **`5 tests, 0 failures`**, exit status `0`. These checks use set equality, membership, and size—not enumeration order. They also cover empty selections and preserved originals. Set insertion follows the same immutable-value model as map insertion; it does not turn earlier bindings into updated views.

## Repeated keys can be intentional data

Maps give one current value per key. But an option sequence may intentionally contain the same key twice. A **keyword list** is an ordinary list consisting exclusively of two-element tuples whose first elements are atoms. Its values can be any terms.

These consecutive lines from [the keyword example](../lab/examples/023-keywords.exs) construct exactly equal values:

```elixir
options = [mode: :fast, mode: :safe, limit: 2]
expanded = [{:mode, :fast}, {:mode, :safe}, {:limit, 2}]
```

Inside this list, `mode: :fast` abbreviates `{:mode, :fast}`. The colon notation identifies the atom key `:mode`, not the string `"mode"`. Both spellings may inspect as keyword shorthand; equality, not their printed spelling, demonstrates equivalence.

Read `Keyword.get` as asking for the first value for a key and `Keyword.get_values` as asking for every such value. Swap the two modes on paper. Predict how both lookups change, and what the unchanged `:limit` lookup can tell you about the swap.

Unlike a map, this list retains two `:mode` entries. Their sequence matters to a lookup that selects the first:

- `Keyword.get(options, :mode, :missing)` returns `:fast`.
- `Keyword.get_values(options, :mode)` returns `[:fast, :safe]` in input order.
- For absent `:timeout`, `get` returns its explicit fallback, while `get_values` returns `[]`.

The [keyword tests](../lab/test/023-keywords_test.exs) reverse the modes and verify that first lookup changes to `:safe` and all-values lookup changes to `[:safe, :fast]`. The representation retained the distinction; the consumer decides whether to read one entry or all of them. As in the map lookups in Chapter 03, only an absent key uses the fallback. A stored `nil` comes back as `nil`.

### Replacement is not another duplicate

The changed input calls `Keyword.put(options, :mode, :steady)`. It returns a new keyword list with exactly one `:mode` entry, whose value is `:steady`; **all old entries for that key are removed**. The `:limit` value survives, and `options` still contains its original two modes.

Although lists retain the order they have, Keyword operations do not generally promise entry placement. Do not build a rule around where `put` prints the replacement. The tests check one matching key, its value, the preserved limit, and the original list, without asserting placement of unrelated entries.

Now follow `Map.put(map, :mode, :safe)` and then `Map.put(map_safe, :mode, :steady)`. A map starting at `%{mode: :fast, limit: 2}` can produce a new map with mode `:safe`, then another with mode `:steady`. Each has one current mode, not a retained sequence of mode entries. The old maps remain available, but that is preservation of old values, not duplicate keys inside one map.

> See official docs on: [Keyword operations and ordering](https://hexdocs.pm/elixir/1.19.5/Keyword.html), [Maps and exact keys](https://hexdocs.pm/elixir/1.19.5/Map.html).

### Options are an argument, not magic parameters

[The option consumer](../lab/lib/lesson_023.ex) defines:

```elixir
  def within_limit?(count, options) do
    count <= Keyword.get(options, :limit, 2)
  end
```

For the intended nonnegative integer counts and limits, it reports whether count fits the chosen limit. Its fallback `2` is supplied by the lookup in the body; this is not a default-argument declaration.

A keyword list in final argument position may omit its square brackets. Follow the closing parentheses to see which call owns each list. The inner `within_limit?/2` receives the count and the limit options. The outer `IO.inspect/2` receives that result and a separate list containing the display label. Compare the two spellings in the example.

```elixir
IO.inspect(ElixirLab.KeywordLimit.within_limit?(3, [limit: 2]), label: "bracketed")
IO.inspect(ElixirLab.KeywordLimit.within_limit?(3, limit: 2), label: "same arguments")
```

In `ElixirLab.KeywordLimit.within_limit?(3, limit: 2)`, the first argument is `3` and the second is the keyword list `[limit: 2]`. Elixir lets you omit its brackets in the final argument position. The function still receives two positional arguments. The closing parenthesis ends that call. The `label:` option after it belongs to the surrounding `IO.inspect` call and controls what appears beside the result.

If the options contained two limits, one permitting three and one rejecting it, which one would control the result?

Both calls return `false`. Changing the limit to `4` returns `true`; passing `[]` uses fallback `2` and returns `false`. Repeated limits obey the body's first-lookup policy: the tests show `limit: 2, limit: 4` rejects count `3`, while reversing them accepts it.

Nothing here validates option values or rejects unknown keys automatically. The body simply looks up and compares. Keyword lists suit small option sequences, especially when repetition matters; maps suit unique keyed associations. Keyword operations scan lists, but these fixtures establish no blanket speed benchmark. Choose semantics first, and check the consumer's duplicate policy rather than assuming all option-taking functions behave alike.

Run from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/023-keywords.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/023-keywords_test.exs)
```

The labeled output shows `identical values: true`, `first mode: :fast`, and `all modes: [:fast, :safe]`; the changed modes are `[:steady]`, while the original keeps both modes. Missing lookup prints `:not_supplied` and missing values print `[]`. The last four result lines identify which limit each call used.

```text
bracketed: false
same arguments: false
changed limit: true
fallback limit 2: false
```

Treat the displayed replacement placement and map entry order as observations, not contracts. The focused tests report **`5 tests, 0 failures`**, exit status `0`.

## Give a record a name, then choose its validation boundary

A map can hold `value` and `unit`, but it does not say that these fields form a particular kind of record. A **struct** adds a module identity and declared fields with defaults. [The reading module](../lab/lib/lesson_024.ex) is named `ElixirLab.TemperatureReading`. The dotted name is one module name, not a field access through a wrapper value.

Inside that module, `defstruct` takes a keyword list of field names and defaults. Read this declaration as describing the fields a freshly constructed reading can contain.

```elixir
  defstruct value: 0, unit: :celsius
```

`defstruct` defines the struct tied to this module. The declaration passes the keyword list `[value: 0, unit: :celsius]` with its final-argument brackets omitted. Its keyword defaults declare the fields `:value` and `:unit`. `%ElixirLab.TemperatureReading{}` constructs a reading using `0` and `:celsius`; specifying known fields overrides their defaults. These defaults do not declare field types.

Struct literals and patterns need the struct definition available at compile time. Our Mix command compiles `lib/` before evaluating the example. Defining a struct and using its literal at the same top level of one script does not provide that ordering. No extra macro machinery or module attributes are needed for this record.

[The struct example](../lab/examples/024-structs.exs) obtains a reading through an explicit function. On the left of `=`, the struct syntax is a pattern. It checks the struct identity and matches just the listed fields. Omitted fields impose no default-value requirement.

```elixir
%ElixirLab.TemperatureReading{value: value, unit: :celsius} = original
```

Here `original` came from `new(20, :celsius)`. Which part of the pattern requires a particular value, and which part gives you a local binding?

In pattern position, `%Module{...}` requires that named struct and the selected field patterns. Here it extracts the value while requiring the unit. Fields omitted from a struct pattern need not be listed. `%ElixirLab.TemperatureReading{}` as a pattern checks the struct identity; it does not require default payloads.

A struct is a map tagged with its module identity, so the plain subset pattern `%{value: 20}` also matches the validated reading. But the ordinary map `%{value: 20, unit: :celsius}` does not match `%ElixirLab.TemperatureReading{}`. The two `match?` expressions report their answers as `true` and `false`, without introducing bindings for later use. The [struct tests](../lab/test/024-structs_test.exs) also use `Map.from_struct(reading)` to obtain an ordinary field map without the identity tag.

### An update checks keys, not meaning

The vertical bar inside a struct literal separates an existing reading from its field replacements. A dot after a reading, as in `original.value`, reads the field named by the atom `:value`. Follow this update and predict which reading a later `original.value` will inspect.

```elixir
changed = %ElixirLab.TemperatureReading{original | value: 21}
```

This struct-specific form checks the struct name and known fields. More generally, `%{existing | field: value}` updates an existing map or struct field: the key must already exist, and the expression returns a new value rather than inserting a missing key or mutating the old one. This differs from the earlier `Map.put(map, :mode, :safe)`, which permits insertion. The struct-specific form adds the named-struct check.

`changed.value` reads the atom-key field `:value`; a missing field raises `KeyError`. The example reads changed value `21`, original value `20`, and preserved unit `:celsius`. Neither update nor dot access adds a domain-validation step.

### The constructor is an ordinary function you must call

Read the guards before tracing these constructor clauses. `is_number(value)` accepts both integers and floats. `not` reverses that predicate’s boolean answer. The literal atom `:celsius` names the accepted unit.

```elixir
  def new(value, unit) when is_number(value) and unit == :celsius do
    {:ok, %ElixirLab.TemperatureReading{value: value, unit: unit}}
  end

  def new(value, _unit) when not is_number(value) do
    {:error, :invalid_value}
  end

  def new(_value, _unit) do
    {:error, :invalid_unit}
  end
```

Trace two calls through these clauses, `new("20", :fahrenheit)` and `new(-300, :celsius)`. Which reason wins when both arguments are invalid? Where would a physical temperature bound have to be enforced?

Recall Chapter 04's ordered clauses and guards. `is_number(value)` returns `true` for integers and floats. `not` is boolean negation: it turns the predicate's `true` into `false` and vice versa. A numeric value with exactly the atom `:celsius` reaches the first body and returns `{:ok, reading}`. A nonnumber reaches the second and returns `{:error, :invalid_value}`. A number with any other unit reaches the final clause and returns `{:error, :invalid_unit}`.

Order establishes precedence when both arguments are invalid: `new("20", :fahrenheit)` returns `{:error, :invalid_value}`. The string is not parsed. The tests also reject `nil` and `:warm` values, and reject the string `"celsius"` as a unit. They accept `0`, `20.5`, and even `-300` with `:celsius`. This is a numeric-and-unit contract, **not a physical temperature bound** or a conversion facility.

Now predict the result of supplying the string `"20"` directly as a known field in a struct literal. Which expression, if any, would call `new/2`?

The essential counterexample constructs `%ElixirLab.TemperatureReading{value: "20", unit: :celsius}` directly. It succeeds because the fields are known. Calling `new("20", :celsius)` rejects the same payload. Only the explicit call runs the constructor’s validation.

The tests extend that boundary evidence:

- `struct!(ElixirLab.TemperatureReading, value: "20")` also succeeds. The call checks that `:value` names a field. The field can still hold a string.
- `struct!(ElixirLab.TemperatureReading, unknown: 1)` raises **`KeyError`**. The test catches it with `assert_raise`; the test command itself succeeds. No invalid compile-time literal needs to be added to a passing source file.
- Updating a validated reading to value `"20"` or unit `:fahrenheit` succeeds without calling the constructor. The original retains its valid value.

A named shape therefore is neither automatic domain validation nor a statically enforced field type. The constructor verifies only calls routed through it; later ordinary updates can leave its domain contract. If a workflow needs validated readings, it must choose validating boundaries deliberately rather than trusting the struct name alone.

Run from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/024-structs.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/024-structs_test.exs)
```

The example labels the validated reading and defaults, extracts `20`, prints the pattern results `true` and `false`, and shows changed `21` beside preserved `20`. The last three result lines show where validation ran.

```text
direct construction succeeds: %ElixirLab.TemperatureReading{value: "20", unit: :celsius}
constructor rejects string: {:error, :invalid_value}
constructor rejects unit: {:error, :invalid_unit}
```

The focused result is **`7 tests, 0 failures`**, exit status `0`. Test seeds, timing, and execution order are not fixed output. The tests cover more boundary cases than the example prints; neither is proof that all possible inputs were enumerated.

> See official docs on: [Declaring a struct](https://hexdocs.pm/elixir/1.19.5/Kernel.html#defstruct/1), [Strict field construction](https://hexdocs.pm/elixir/1.19.5/Kernel.html#struct!/2), [Struct literals and patterns](https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#%25/2).

## Carry the distinctions forward

These are different questions about the same input, not competing spellings of one answer:

| Representation | Order retained? | Duplicates or repetition | Key type | Useful when… |
| --- | --- | --- | --- | --- |
| List | Yes | Repeated elements remain | No keys; elements can be any terms | Sequence and individual occurrences matter |
| `MapSet` | No promised enumeration order | Each distinct value is one member | No separate keys; members can be any terms | Presence and uniqueness matter |
| Frequency map | No promised entry order | Repetition becomes a count | Original elements become keys | Quantities matter, not original sequence |
| Keyword list | Yes in the list itself; operations may rearrange entries | Atom keys can repeat | Atoms only | An option sequence or repeated options have meaning |
| Map | No promised entry order | One current value per exact key | Any terms | Unique keyed associations matter |
| Struct | No promised field traversal order | One value per declared field | Declared atom fields | A named record with known fields matters |

This is a comparison of information and use cases, not a universal performance ranking. A frequency map retains counts but not the positions of individual occurrences. A set retains neither positions nor counts. Neither can reconstruct the original list without more information.

A set answers membership questions, a keyword list can retain repeated options, a map holds one value per key, and a struct gives a record a name and known fields.

Keep the question ahead of the API: do individual occurrences and sequence matter, or only membership? Do repeated option keys carry information, or should each key have one current value? Is a named shape enough, or must a function verify the payload? Once a representation discards order or multiplicity, later operations cannot infer it back. Once a struct supplies known fields, that still does not establish the values' meaning.

The next chapter turns to **failures and invalid-input contracts**. The reading constructor already gives us a reason: a successful record and a tagged rejection are different ordinary results, while an unknown-field `KeyError` interrupts normal return. Clear representations help us see those outcomes; clear failure contracts will tell callers how to respond.

---

[Previous: 06](06-summaries-and-tests.md) · [Course](README.md) · [Next: 08](08-failure-contracts.md)
