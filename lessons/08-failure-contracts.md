# 08 · Failures as values and interrupted evaluation

How can fallible steps preserve enough information for the caller to respond? In [Chapter 07](07-collection-choices.md), the reading constructor could return a record or a reason for rejection. Consider a caller receiving a quantity as text. Does it need the number at the start, a number that occupies the whole field, or just an answer about whether the quantity is usable?

We’ll follow the same text through three contracts. Use [Chapter 03’s presence-aware lookup](03-keys-and-case.md) to distinguish a missing field from a present one, [Chapter 04’s function clauses](04-functions-and-closures.md) to locate the input boundary, and [Chapter 06’s exception assertions](06-summaries-and-tests.md) to read the tests.

**Every shell command below runs from the `elixir-lab` repository root.** Each enters the existing Mix project in a subshell and puts build output outside the checkout. All three examples and all three focused test commands exit successfully, including the contained demonstrations of exceptions. No edits or new tests are needed.

## A parser reports what it recognized, not necessarily what you accept

Suppose a quantity field contains `"42kg"`. Recognizing the integer prefix `42` is useful if the caller intends to interpret a unit next. It is insufficient if the caller requires the entire field to be an integer. These are two policies using the same evidence, not one correct parser and one broken parser.

`Integer.parse("42kg")` reads the base-ten integer at the start and returns `{42, "kg"}`. The second item is exactly the text left unread. For `"42"` the remainder is `""`. If the text has no integer prefix, the call returns the bare atom `:error`. The wrapper below uses that remainder to decide whether to accept the whole input.

[The whole-integer parser](../lab/lib/lesson_025.ex) places an application policy around that library result:

```elixir
  def parse_integer(text) when is_binary(text) do
    case Integer.parse(text) do
      {integer, ""} -> {:ok, integer}
      {_integer, _remainder} -> {:error, :trailing_input}
      :error -> {:error, :no_number}
    end
  end
```

Try a space on either side of the digits. For `"42 "`, which branch can still see evidence that a number began? For `" 42"`, can the same branch run? Predict both public reasons before consulting the table.

The first branch requires the empty string `""` in the remainder position. The next accepts any two-element tuple; it must follow the empty-remainder branch or it would also reject complete integers. The final branch handles failure to recognize a numeric prefix. These are ordinary `case` decisions from Chapter 03, now used to define a public failure vocabulary.

The wrapper preserves the integer on success. On failure it retains the distinction between *no number* and *leftover input*, but discards the numeric prefix and the actual remainder. That is already a choice about information: `{:error, :trailing_input}` explains the category without saying which characters remain.

These results come from the [parse-result example](../lab/examples/025-parse-results.exs), regrouped by input. The [focused tests](../lab/test/025-parse-results_test.exs) assert the native and public results separately.

| Input text | `Integer.parse(text)` | `ElixirLab.WholeIntegerParser.parse_integer(text)` | Meaning retained by the wrapper |
| --- | --- | --- | --- |
| `"42"` | `{42, ""}` | `{:ok, 42}` | Complete integer and its value |
| `"42kg"` | `{42, "kg"}` | `{:error, :trailing_input}` | A number began, but more input remains |
| `"42 "` | `{42, " "}` | `{:error, :trailing_input}` | Even trailing whitespace remains input |
| `" 42"` | `:error` | `{:error, :no_number}` | No numeric prefix at the start |
| `""` | `:error` | `{:error, :no_number}` | Empty text supplies no number |
| `"tea"` | `:error` | `{:error, :no_number}` | Text supplies no number |

There is no automatic whitespace trimming. Trimming would be another policy, changing what inputs are accepted; it is not a hidden courtesy provided by this wrapper. In particular, leading and trailing spaces fail at different stages of prefix recognition.

The `is_binary(text)` guard restricts representation. The public contract here covers strings, which are valid UTF-8 binaries. A nonbinary argument has no matching clause. Any binary passes this guard, even one containing invalid UTF-8. We will examine that distinction next chapter. A function that returns tags for malformed strings need not return tags for every possible argument.

Run from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/025-parse-results.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/025-parse-results_test.exs)
```

Mix may print compilation messages first. Each of the example’s first six result lines shows a pair, `{underlying_result, public_result}`. In `{:error, {:error, :no_number}}`, the first item comes from the integer parser and the second from ElixirLab.WholeIntegerParser. The final line shows `Float.parse("3.5kg")` returning `{3.5, "kg"}`. The float parser can return `:error` even for well-formed text if its value is out of range.

The focused tests report **`6 tests, 0 failures`**. Keep the standard prefix parser when suffixes matter. Use the wrapper when whole-input acceptance and its two failure reasons are the intended interface.

> See official docs on: [Integer prefix and remainder](https://hexdocs.pm/elixir/1.19.5/Integer.html#parse/2), [Floating-point prefix and range limits](https://hexdocs.pm/elixir/1.19.5/Float.html#parse/1).

## A returned rejection and a raised exception take different paths

A tagged error remains an ordinary value. Calling `ElixirLab.WholeIntegerParser.parse_integer("42kg")` returns a tuple, after which the caller can keep evaluating, inspect it, or select a branch. Nothing about the atom `:error` makes it interrupt execution.

`String.to_integer("42")` returns `42`. Passing `"42kg"` raises `ArgumentError` because the whole string must represent an integer. A raised **exception** interrupts normal evaluation and propagates through callers until handled.

A trailing `!` often marks a raising variant. Here the name has no bang, yet malformed input still raises.

[The exception conversion function](../lab/lib/lesson_026.ex) converts an anticipated exception into a deliberately coarser result. Its one-argument entry calls `convert_integer(text, &String.to_integer/1)`, supplying a named function capture as taught in Chapter 04. In its two-argument entry, `try do` encloses the operation and `rescue` introduces a handler. On the handler line, read the name before the arrow as the exception class it handles. This excerpt is the whole protected expression.

```elixir
    try do
      {:ok, converter.(text)}
    rescue
      ArgumentError -> {:error, :invalid_integer}
    end
```

Predict what the caller receives for `"42kg"`. Does the success tuple ever finish construction? Could the caller reconstruct the suffix from the handler’s return?

`try do` starts the protected body; `rescue` introduces exception handlers; `end` closes the expression. The named class `ArgumentError` before `->` selects that exception class without binding the exception itself. If conversion returns normally, the body constructs `{:ok, integer}`. If conversion raises `ArgumentError`, construction of that success tuple is interrupted and the handler returns `{:error, :invalid_integer}` instead. That tuple becomes the value of the whole `try`.

This is not a parser recovering all the original reasons. The handler deliberately replaces the anticipated exception with one shared tag:

| Input | Detailed parser policy | Raw `String.to_integer(text)` | ElixirLab.IntegerConversion boundary |
| --- | --- | --- | --- |
| `"42"` | `{:ok, 42}` | Returns `42` | `{:ok, 42}` |
| `"42kg"` | `{:error, :trailing_input}` | Raises `ArgumentError` | `{:error, :invalid_integer}` |
| `"tea"` | `{:error, :no_number}` | Raises `ArgumentError` | `{:error, :invalid_integer}` |
| `""` | `{:error, :no_number}` | Raises `ArgumentError` | `{:error, :invalid_integer}` |

After recovery, the caller cannot distinguish trailing text from no number using the result alone. Choose the detailed parser if that distinction is useful. Choose direct whole-string conversion when its raising contract is appropriate. A narrow boundary can be useful when integrating an operation that raises with callers that want expected invalid text represented as values—but the information loss must be acceptable.

> See official docs on: [Whole-string integer conversion](https://hexdocs.pm/elixir/1.19.5/String.html#to_integer/1).

### Put the handler around the operation it understands

ElixirLab.IntegerConversion's guarded entry requires both a binary and a one-argument function, using `is_function(converter, 1)`. That predicate checks callability and arity, not what the function will return or raise. The supplied converter is required to obey the conversion contract. The extra argument is a **test seam**: a small opening that lets tests substitute behavior inside the real boundary, not a new validation framework.

The [unexpected-exception test](../lab/test/026-exceptions_test.exs), named `"RuntimeError raised INSIDE the actual conversion boundary propagates"`, supplies this callback:

```elixir
    converter = fn text ->
      assert text == "42"
      raise RuntimeError, "conversion defect"
    end
```

Here `flunk` would fail a test immediately, and this form of `assert_raise` checks both class and message. Trace the zero-argument function below. What would reaching `flunk` tell you about the conversion call?

It then tests the actual ElixirLab.IntegerConversion call:

```elixir
    assert_raise RuntimeError, "conversion defect", fn ->
      ElixirLab.IntegerConversion.convert_integer("42", converter)
      flunk("evaluation must stop at the exception")
    end
```

`raise RuntimeError, "conversion defect"` names an exception class and supplies a message. The `ArgumentError` handler does not match it, so it propagates. `assert_raise` expects that class and message; the test passes because the exception occurs. Reaching the `flunk` call would fail the test. Here it also ensures that ordinary evaluation after the call must not resume. A broad rescue would turn the defect into an error tuple and break this assertion, concealing the difference between malformed input and an unexpected conversion failure.

Programmer-contract violations are deliberately outside the protected conversion. The module's fallback clause is:

```elixir
  def convert_integer(_text, _converter) do
    raise ArgumentError, "expected a string and a one-argument conversion function"
  end
```

Now compare that fallback with `ArgumentError` from malformed text inside `try`. Would a handler in one clause be reached while evaluating the other clause?

Consequently, `convert_integer(42)` raises instead of tagging the number as invalid user text. A wrong-arity callback raises the same contract exception, and the tests check both. Even though its class is `ArgumentError`, it is not inside the conversion `try`. Class **and scope** define what is rescued. Do not expand this supported string-conversion boundary into a claim that every invalid argument is tagged.

Run the [exception conversion example](../lab/examples/026-exceptions.exs) and focused tests from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/026-exceptions.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/026-exceptions_test.exs)
```

These lines from the changed case show what the script prints after evaluating the same text.

```text
String.to_integer: {:raised, ArgumentError}
lossy conversion boundary: {:error, :invalid_integer}
```

The example compares the four contracts on `"42"`, then changes to `"42kg"`. Its displayed `String.to_integer: {:raised, ArgumentError}` comes from the example's own narrow rescue; the conversion raised before it could return a value. It finishes with `"tea"` producing `{:error, :invalid_integer}` through the wrapper. The tests report **`7 tests, 0 failures`**, including expected exceptions and an explicit check that a returned error allows subsequent evaluation.

## Compose dependent successes without hiding the first failure

A quantity field introduces three dependent steps: find the string, parse the whole integer, require a positive value. [The quantity parser](../lab/lib/lesson_027.ex) first expresses them as nested `case` decisions in `quantity_case(params)`. Read that function before its shorter counterpart. Each success branch contains the next decision; each failure branch returns the rejection appropriate to that step.

Trace just the inner decision in the nested function. In a pattern, `{:error, :nonpositive} = error` both requires that tuple and gives the whole tuple the name `error`. Which return keeps the reason available to the caller?

```elixir
            case require_positive(integer) do
              :ok -> {:ok, integer}
              {:error, :nonpositive} = error -> error
            end
```

The shared private helpers normalize library results into the quantity contract. **Normalization** here means translating different result vocabularies into a consistent interface:

| Stage | Accepted success | Rejection policy |
| --- | --- | --- |
| `fetch_quantity_text(params)` | Present binary becomes `{:ok, text}` | Absent string key becomes `{:error, :missing}`; present nonbinary value becomes `{:error, :invalid_text}` |
| `parse_quantity(text)` | ElixirLab.WholeIntegerParser success stays `{:ok, integer}` | Both `:no_number` and `:trailing_input` become `{:error, :invalid_text}` |
| `require_positive(integer)` | Integer greater than zero returns `:ok` | Zero or negative becomes `{:error, :nonpositive}` |

This keeps Chapter 03's presence evidence: a present `nil` is invalid text, not missing. The atom key `:quantity` is not the string key `"quantity"`. It deliberately collapses ElixirLab.WholeIntegerParser's parser-detail distinction and groups present nonbinary values with malformed numeric text under `:invalid_text`, while retaining the application categories `:missing`, `:invalid_text`, and `:nonpositive`. Normalizing before composition lets `with` return those categories directly; the result does not necessarily identify which helper rejected the input.

In `with`, read each `pattern <- expression` from the right. Evaluate the expression and try its result against the pattern. A match supplies bindings for the following lines. A nonmatch ends this chain and, here, returns the value that failed to match. Read the linear counterpart alongside the nested decision.

```elixir
  def quantity_with(params) when is_map(params) do
    with {:ok, text} <- fetch_quantity_text(params),
         {:ok, integer} <- parse_quantity(text),
         :ok <- require_positive(integer) do
      {:ok, integer}
    end
  end
```

`with` combines sequential matching clauses. In `PATTERN <- EXPRESSION`, evaluate the expression on the right and match its value against the pattern on the left. A match makes its bindings available to later clauses and continues. Commas separate the clauses. If all match, execute `do` and return its final value. **At the first nonmatch, skip the remaining clauses and `do`; without `else`, return the actual nonmatching value unchanged.** There is no automatic error wrapping and no exception implied by `<-` failing to match.

Follow two maps, one containing `"3x"` and one containing `"0"`. Both contain the key. Which reaches the positivity check, and what result does the other return in its place?

For `%{"quantity" => "3"}`, the first step binds `text` to `"3"`, the second binds `integer` to `3`, the third produces `:ok`, and `do` returns `{:ok, 3}`. For `%{"quantity" => "3x"}`, fetching succeeds but parsing returns `{:error, :invalid_text}`. That tuple does not match `{:ok, integer}`; it becomes the result immediately. Positivity is never checked for `"3x"`. For `"0"`, parsing succeeds and the positivity check returns `{:error, :nonpositive}`.

`with` recognizes patterns, not privileged success tags: one clause expects an `:ok` atom, the others expect `:ok` tuples. Ordinary `=` remains an ordinary required match even inside `with`; a mismatch still raises `MatchError`. Nor does `with` rescue exceptions from expressions it evaluates.

> See official docs on: [Dependent matches and else](https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#with/1), [Presence-aware lookup](https://hexdocs.pm/elixir/1.19.5/Map.html#fetch/2).

### Skipping later work is not rolling back earlier work

The [existing tests](../lab/test/027-with_test.exs) put `flunk` in two places. If the first step receives `{:error, :missing}`, which expressions will run, and what value will reach the assertion?

```elixir
    result =
      with {:ok, _text} <- {:error, :missing},
           :ok <- flunk("must not evaluate a later step") do
        flunk("must not evaluate do")
      end

    assert result == {:error, :missing}
```

Both `flunk` calls would fail the test if evaluated. The passing test proves the later clause and `do` are skipped after this first nonmatch. It does **not** prove rollback: `with` is not a transaction. Effects already performed by earlier expressions would not be undone by a later failed match.

Bindings have a similarly precise limit. Successful bindings feed later clauses and `do`, but do not escape `with` or become available in `else`. A test starts with `integer = :outer`, binds an inner `integer` to `3`, returns `{:ok, 4}` from `do`, and confirms that the outer binding remains `:outer`. Return the information you need rather than relying on inner names to leak outward.

### An else handles nonmatches, not successful results

An optional `else` is a case-like set of clauses applied to the first nonmatching value. It does not receive the name of the failed step, and it does not process a successful `do` result. ElixirLab.QuantityValidation isolates that rule in this deliberately incomplete demonstration:

```elixir
  def incomplete_else_demo(result) do
    with {:ok, integer} <- result do
      {:ok, integer}
    else
      {:error, :missing} -> {:error, :missing}
    end
  end
```

Try `{:error, :invalid_text}` against the left of the arrow, then against the single `else` pattern. Is there a path through either body?

Success `{:ok, 3}` goes directly through `do`. Failure `{:error, :missing}` matches the only `else` clause. Failure `{:error, :invalid_text}` reaches `else` but matches nothing, so **`WithClauseError` is raised**. That differs from a `with` with no `else`, which would simply return that tuple.

The tests isolate both this `WithClauseError` and the earlier `MatchError` rule with `assert_raise`. These are passing tests of expected exceptions, not failing shell commands. Adding a blanket `else` fallback would hide unhandled result shapes; adding a broad rescue would confuse matching policy with exception handling. Prefer nested `case` when steps need different local recovery. Prefer this `with` when intermediate successes feed later work and the helpers already supply meaningful failures.

Run the [quantity validation example using `with`](../lab/examples/027-with.exs) and focused tests from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/027-with.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/027-with_test.exs)
```

Here are three consecutive result lines from the changed cases. Identify the last helper that ran in each.

```text
missing -> :missing: {{:error, :missing}, {:error, :missing}}
3x -> :invalid_text: {{:error, :invalid_text}, {:error, :invalid_text}}
0 -> :nonpositive: {{:error, :nonpositive}, {:error, :nonpositive}}
```

Each printed pair is `{nested_case_result, with_result}`. Both yield `{:ok, 3}` for the baseline. Changed cases yield `:missing` for absence, `:invalid_text` for `"3x"`, `"tea"`, empty text, present `nil`, and a present integer, and `:nonpositive` for `"0"` and `"-2"`—each inside an `{:error, reason}` tuple. Seeds, timing, and test order can vary. The focused tests report **`7 tests, 0 failures`**. They additionally check whitespace, exact key identity, positive boundaries, nonbinary payloads, and non-map programmer inputs. Non-map arguments raise `FunctionClauseError`; they are outside the public map contract.

## Carry the failure information deliberately

The connected model is now three-way: success supplies useful data; an expected rejection can remain ordinary data; an exception interrupts normal evaluation unless an appropriate handler applies. Parsing supplies evidence, while wrappers decide acceptance and which reasons to retain. Narrow rescue can translate an anticipated exception, but cannot restore discarded parser detail. `with` arranges dependent matches without rescuing exceptions or undoing effects, and returns the first nonmatch unless an explicit `else` changes that policy.

The next chapter shifts from interpreting numeric text to **bytes, codepoints, graphemes, and binary layout**. We have relied on strings being binaries; next we will ask what units those representations actually preserve.

---

[Previous: 07](07-collection-choices.md) · [Course](README.md) · [Next: 09](09-text-and-binaries.md)
