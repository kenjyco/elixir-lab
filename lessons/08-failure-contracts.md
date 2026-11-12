# 08 · Failures as values and interrupted evaluation

How can fallible steps preserve enough information for the caller to respond? A **fallible step** is an operation that may not produce the success its caller wants. Missing input, malformed text, and an unexpected defect are all ways forward progress can stop—but they need not have the same representation or demand the same response.

In [Choose the information a collection preserves](07-collection-choices.md), converting a list to a set deliberately discarded repetition. The reading constructor preserved a different distinction: a successful record versus a tagged rejection. This chapter carries that information question into **failure contracts**: which failures are ordinary returned values, which interrupt evaluation, and which details survive conversion between the two?

We will reuse [presence and case](03-keys-and-case.md), [function boundaries and callbacks](04-functions-and-closures.md), and [exception assertions](06-summaries-and-tests.md), rather than rebuild those ideas. The original specifications are [025: parse results](../goals/025-parse-results.md), [026: exceptions](../goals/026-exceptions.md), and [027: with](../goals/027-with.md).

**Every shell command below runs from the `elixir-lab` repository root.** Each enters the existing Mix project in a subshell and puts build output outside the checkout. All three examples and all three focused test commands exit successfully, including the contained demonstrations of exceptions. No edits or new tests are needed.

## A parser reports what it recognized, not necessarily what you accept

Suppose a quantity field contains `"42kg"`. Recognizing the integer prefix `42` is useful if the caller intends to interpret a unit next. It is insufficient if the caller requires the entire field to be an integer. These are two policies using the same evidence, not one correct parser and one broken parser.

`Integer.parse/1` uses base 10 and returns either `{integer, remainder}` or the bare atom `:error`. Its success tuple is **not** `{:ok, integer}`. The remainder is the exact unconsumed suffix. A successful prefix parse therefore does not imply whole-input acceptance.

[Lesson025](../lab/lib/lesson_025.ex) places an application policy around that library result:

```elixir
  def parse_integer(text) when is_binary(text) do
    # case returns the first matching branch's value. The exact empty
    # remainder must precede the general tuple pattern. Underscore-prefixed
    # bindings name values we deliberately do not use.
    case Integer.parse(text) do
      {integer, ""} -> {:ok, integer}
      {_integer, _remainder} -> {:error, :trailing_input}
      :error -> {:error, :no_number}
    end
  end
```

The first branch requires the empty string `""` in the remainder position. The next accepts any two-element tuple; it must follow the empty-remainder branch or it would also reject complete integers. The final branch handles failure to recognize a numeric prefix. These are ordinary `case` decisions from Chapter 03, now used to define a public failure vocabulary.

The wrapper preserves the integer on success. On failure it retains the distinction between *no number* and *leftover input*, but discards the numeric prefix and the actual remainder. That is already a choice about information: `{:error, :trailing_input}` explains the category without saying which characters remain.

The existing [example](../lab/examples/025-parse-results.exs) and [tests](../lab/test/025-parse-results_test.exs) expose the boundary:

| Input text | `Integer.parse/1` | `Lesson025.parse_integer/1` | Meaning retained by the wrapper |
| --- | --- | --- | --- |
| `"42"` | `{42, ""}` | `{:ok, 42}` | Complete integer and its value |
| `"42kg"` | `{42, "kg"}` | `{:error, :trailing_input}` | A number began, but more input remains |
| `"42 "` | `{42, " "}` | `{:error, :trailing_input}` | Even trailing whitespace remains input |
| `" 42"` | `:error` | `{:error, :no_number}` | No numeric prefix at the start |
| `""` | `:error` | `{:error, :no_number}` | Empty text supplies no number |
| `"tea"` | `:error` | `{:error, :no_number}` | Text supplies no number |

There is no automatic whitespace trimming. Trimming would be another policy, changing what inputs are accepted; it is not a hidden courtesy provided by this wrapper. In particular, leading and trailing spaces fail at different stages of prefix recognition.

The `is_binary/1` guard restricts representation. The public contract here is a string input; nonstring terms are not converted or assigned one of these error tags. Nor does a binary check itself validate UTF-8 text. We will examine that distinction next chapter. A function that returns tags for malformed strings need not return tags for every possible argument.

Run from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/025-parse-results.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/025-parse-results_test.exs)
```

Each of the example's first six lines is `{underlying_result, public_result}`. Thus `{:error, {:error, :no_number}}` is an outer comparison pair, not a new nested-error contract from Lesson025. The final line is `{3.5, "kg"}`, from `Float.parse("3.5kg")`. The installed float parser similarly reports a float and remainder or `:error`; it can also return `:error` for an out-of-range float even when the text is well formed. This one decimal observation does not establish a universal numeric parser or add a float wrapper.

The focused tests report **`6 tests, 0 failures`**. Keep the standard prefix parser when suffixes matter. Use the wrapper when whole-input acceptance and its two failure reasons are the intended interface.

## A returned rejection and a raised exception take different paths

A tagged error remains an ordinary value. Calling `Lesson025.parse_integer("42kg")` returns a tuple, after which the caller can keep evaluating, inspect it, or select a branch. Nothing about the atom `:error` makes it interrupt execution.

`String.to_integer/1` chooses another contract: it returns an integer for a complete integer string and raises `ArgumentError` for malformed integer text. A raised **exception** interrupts normal evaluation; the call does not return an error tuple. Unless handled, the exception propagates through callers instead of allowing their next ordinary expressions to run.

Do not infer safety from spelling. A trailing `!` often marks a raising variant, but `String.to_integer/1` has no bang and still raises. Read the operation's actual contract.

[Lesson026](../lab/lib/lesson_026.ex) converts an anticipated exception into a deliberately coarser result. Its one-argument entry calls `convert_integer(text, &String.to_integer/1)`, supplying a named function capture as taught in Chapter 04. The guarded two-argument entry contains this exact block:

```elixir
    try do
      {:ok, converter.(text)}
    rescue
      ArgumentError -> {:error, :invalid_integer}
    end
```

`try do` starts the protected body; `rescue` introduces exception handlers; `end` closes the expression. The named class `ArgumentError` before `->` selects that exception class without binding the exception itself. If conversion returns normally, the body constructs `{:ok, integer}`. If conversion raises `ArgumentError`, construction of that success tuple is interrupted and the handler returns `{:error, :invalid_integer}` instead. That tuple becomes the value of the whole `try`.

This is not a parser recovering all the original reasons. The handler deliberately replaces the anticipated exception with one shared tag:

| Input | Detailed parser policy | Raw `String.to_integer/1` | Lesson026 boundary |
| --- | --- | --- | --- |
| `"42"` | `{:ok, 42}` | Returns `42` | `{:ok, 42}` |
| `"42kg"` | `{:error, :trailing_input}` | Raises `ArgumentError` | `{:error, :invalid_integer}` |
| `"tea"` | `{:error, :no_number}` | Raises `ArgumentError` | `{:error, :invalid_integer}` |
| `""` | `{:error, :no_number}` | Raises `ArgumentError` | `{:error, :invalid_integer}` |

After recovery, the caller cannot distinguish trailing text from no number using the result alone. Choose the detailed parser if that distinction is useful. Choose direct whole-string conversion when its raising contract is appropriate. A narrow boundary can be useful when integrating an operation that raises with callers that want expected invalid text represented as values—but the information loss must be acceptable.

### Put the handler around the operation it understands

Lesson026's guarded entry requires both a binary and a one-argument function, using `is_function(converter, 1)`. That predicate checks callability and arity, not what the function will return or raise. The supplied converter is required to obey the conversion contract. The extra argument is a **test seam**: a small opening that lets tests substitute behavior inside the real boundary, not a new validation framework.

The [unexpected-exception test](../lab/test/026-exceptions_test.exs), named `"RuntimeError raised INSIDE the actual conversion boundary propagates"`, supplies this callback:

```elixir
    converter = fn text ->
      assert text == "42"
      raise RuntimeError, "conversion defect"
    end
```

It then tests the actual Lesson026 call:

```elixir
    assert_raise RuntimeError, "conversion defect", fn ->
      Lesson026.convert_integer("42", converter)
      flunk("evaluation must stop at the exception")
    end
```

`raise RuntimeError, "conversion defect"` names an exception class and supplies a message. The `ArgumentError` handler does not match it, so it propagates. `assert_raise` expects that class and message; the test passes because the exception occurs. `flunk/1` explicitly fails a test if reached. Here it also ensures that ordinary evaluation after the call must not resume. A broad rescue would turn the defect into an error tuple and break this assertion, concealing the difference between malformed input and an unexpected conversion failure.

Programmer-contract violations are deliberately outside the protected conversion. The module's fallback clause is:

```elixir
  def convert_integer(_text, _converter) do
    raise ArgumentError, "expected a string and a one-argument conversion function"
  end
```

Consequently, `convert_integer(42)` raises instead of tagging the number as invalid user text. A wrong-arity callback raises the same contract exception, and the tests check both. Even though its class is `ArgumentError`, it is not inside the conversion `try`. Class **and scope** define what is rescued. Do not expand this supported string-conversion boundary into a claim that every invalid argument is tagged.

Run the [example](../lab/examples/026-exceptions.exs) and focused tests from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/026-exceptions.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/026-exceptions_test.exs)
```

The example compares the four contracts on `"42"`, then changes to `"42kg"`. Its displayed `String.to_integer: {:raised, ArgumentError}` comes from the example's own narrow rescue; it is not a value returned by `String.to_integer/1`. It finishes with `"tea"` producing `{:error, :invalid_integer}` through the wrapper. The tests report **`7 tests, 0 failures`**, including expected exceptions and an explicit check that a returned error allows subsequent evaluation.

## Compose dependent successes without hiding the first failure

A quantity field introduces three dependent steps: find the string, parse the whole integer, require a positive value. [Lesson027](../lab/lib/lesson_027.ex) first expresses them as nested `case` decisions in `quantity_case/1`. Read that function before its shorter counterpart. Each success branch contains the next decision; each failure branch returns the rejection appropriate to that step.

The shared private helpers normalize library results into the quantity contract. **Normalization** here means translating different result vocabularies into a consistent interface:

| Stage | Accepted success | Rejection policy |
| --- | --- | --- |
| `fetch_quantity_text/1` | Present binary becomes `{:ok, text}` | Absent string key becomes `{:error, :missing}`; present nonstring becomes `{:error, :invalid_text}` |
| `parse_quantity/1` | Lesson025 success stays `{:ok, integer}` | Both `:no_number` and `:trailing_input` become `{:error, :invalid_text}` |
| `require_positive/1` | Integer greater than zero returns `:ok` | Zero or negative becomes `{:error, :nonpositive}` |

This keeps Chapter 03's presence evidence: a present `nil` is invalid text, not missing. The atom key `:quantity` is not the string key `"quantity"`. It deliberately collapses Lesson025's parser-detail distinction and groups present nonstrings with malformed numeric text under `:invalid_text`, while retaining the application categories `:missing`, `:invalid_text`, and `:nonpositive`. Normalizing before composition lets `with` return those categories directly; the result does not necessarily identify which helper rejected the input.

The linear counterpart is:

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

For `%{"quantity" => "3"}`, the first step binds `text` to `"3"`, the second binds `integer` to `3`, the third produces `:ok`, and `do` returns `{:ok, 3}`. For `%{"quantity" => "3x"}`, fetching succeeds but parsing returns `{:error, :invalid_text}`. That tuple does not match `{:ok, integer}`; it becomes the result immediately. Positivity is never checked.

`with` recognizes patterns, not privileged success tags: one clause expects an `:ok` atom, the others expect `:ok` tuples. Ordinary `=` remains an ordinary required match even inside `with`; a mismatch still raises `MatchError`. Nor does `with` rescue exceptions from expressions it evaluates.

### Skipping later work is not rolling back earlier work

The [existing tests](../lab/test/027-with_test.exs) make short-circuiting observable:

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

An optional `else` is a case-like set of clauses applied to the first nonmatching value. It does not receive the name of the failed step, and it does not process a successful `do` result. Lesson027 isolates that rule in this deliberately incomplete demonstration:

```elixir
  def incomplete_else_demo(result) do
    with {:ok, integer} <- result do
      {:ok, integer}
    else
      {:error, :missing} -> {:error, :missing}
    end
  end
```

Success `{:ok, 3}` goes directly through `do`. Failure `{:error, :missing}` matches the only `else` clause. Failure `{:error, :invalid_text}` reaches `else` but matches nothing, so **`WithClauseError` is raised**. That differs from a `with` with no `else`, which would simply return that tuple.

The tests isolate both this `WithClauseError` and the earlier `MatchError` rule with `assert_raise`. These are passing tests of expected exceptions, not failing shell commands. Adding a blanket `else` fallback would hide unhandled result shapes; adding a broad rescue would confuse matching policy with exception handling. Prefer nested `case` when steps need different local recovery. Prefer this `with` when intermediate successes feed later work and the helpers already supply meaningful failures.

Run the [quantity example](../lab/examples/027-with.exs) and focused tests from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/027-with.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/027-with_test.exs)
```

Each printed pair is `{nested_case_result, with_result}`. Both yield `{:ok, 3}` for the baseline. Changed cases yield `:missing` for absence, `:invalid_text` for `"3x"`, `"tea"`, empty text, present `nil`, and a present integer, and `:nonpositive` for `"0"` and `"-2"`—each inside an `{:error, reason}` tuple. The focused tests report **`7 tests, 0 failures`**. They additionally check whitespace, exact key identity, positive boundaries, nonstring payloads, and non-map programmer inputs. Non-map arguments raise `FunctionClauseError`; they are outside the public map contract.

## Carry the failure information deliberately

The installed Elixir 1.19.5 contracts for [Integer.parse](https://hexdocs.pm/elixir/1.19.5/Integer.html#parse/2), [Float.parse](https://hexdocs.pm/elixir/1.19.5/Float.html#parse/1), [String.to_integer](https://hexdocs.pm/elixir/1.19.5/String.html#to_integer/1), [raise](https://hexdocs.pm/elixir/1.19.5/Kernel.html#raise/2), [try](https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#try/1), and [with](https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#with/1) support these boundaries. The replayed fixtures establish the concrete observations; timing, test order, and seeds are not fixed output.

The connected model is now three-way: success supplies useful data; an expected rejection can remain ordinary data; an exception interrupts normal evaluation unless an appropriate handler applies. Parsing supplies evidence, while wrappers decide acceptance and which reasons to retain. Narrow rescue can translate an anticipated exception, but cannot restore discarded parser detail. `with` arranges dependent matches without rescuing exceptions or undoing effects, and returns the first nonmatch unless an explicit `else` changes that policy.

The next chapter shifts from interpreting numeric text to **bytes, codepoints, graphemes, and binary layout**. We have relied on strings being binaries; next we will ask what units those representations actually preserve.

---

[Previous: 07](07-collection-choices.md) · [Course](README.md) · [Next: 09](09-text-and-binaries.md)
