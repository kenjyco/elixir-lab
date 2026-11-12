# 18 · Validate coverage, then justify representation

Does useful early output require a new collection, or better use of ordinary data? [Chapter 17](17-incremental-decoding.md) earned retained state by carrying an unfinished frame across **ordered, contiguous** chunks. Now fragments may arrive out of order. Before feeding any decoder, we must ask a different question: which byte positions actually arrived?

This final chapter connects [collection choices](07-collection-choices.md), [executable contracts](06-summaries-and-tests.md), and [failure composition](08-failure-contracts.md) to that question. The original specifications are [053: known-complete assembly](../goals/053-batch-fragments.md), [054: coverage validation](../goals/054-validate-fragments.md), and [055: the structure decision](../goals/055-structure-decision.md). We will first separate ordering from validation, then use a small experiment to decide what early release actually earns.

**Every shell command below runs from the `elixir-lab` repository root.** Each enters the existing Mix project in a subshell and keeps build output outside the checkout. All six commands succeed; negative cases return ordinary error values, not intentional shell failures.

## Establish what a fragment means

A fragment is a two-element tuple `{byte_offset, nonempty_binary}`. Offset 2 means “the first byte here belongs at absolute byte position 2.” It is neither the second arrival nor the second character. A fragment at offset 2 with two bytes owns positions 2 and 3; its **exclusive end**, the position immediately afterward, is 4.

Fragment boundaries need not match frame boundaries or UTF-8 character boundaries. The [053 example](../lab/examples/053-batch-fragments.exs) splits the UTF-8 bytes `195, 169` for `é` between fragments and also splits a frame header from its body. Assembly must preserve arbitrary bytes, including 255, zeros, and repeated payloads—not decode characters or eliminate duplicates by value.

[Lesson053](../lab/lib/lesson_053.ex) deliberately starts with a strong precondition: a known-valid, complete, nonempty finite batch, with nonnegative integer offsets, nonempty binaries, and exactly contiguous coverage from 0 without gaps or overlaps. **It does not check that precondition.** Its `@moduledoc` attaches documentation to the module; triple quotes delimit a multiline string. Documentation describes the caller's obligation, not a runtime guard.

These are the function's three operations, shown with the intervening comments omitted:

```elixir
    ordered = Enum.sort_by(fragments, fn {offset, _payload} -> offset end)
    payloads = Enum.map(ordered, fn {_offset, payload} -> payload end)
    IO.iodata_to_binary(payloads)
```

`sort_by/2` computes one key per element using the callback and returns the **original tuples** in ascending key order. The callback's tuple pattern extracts the offset; `_payload` names a deliberately unused value. `map/2` then extracts one binary per tuple, retaining that sorted order and every occurrence. Only at this stage are offsets discarded.

A list of binaries is **iodata**: raw byte/binary data accepted by IO operations. More generally, iodata can contain nested lists of bytes (integers 0 through 255) and binaries, with a binary also permitted as a list tail. `IO.iodata_to_binary/1` joins those bytes without Unicode encoding conversion. An integer in iodata means a raw byte, not a Unicode codepoint to encode as UTF-8; character-data conversion is a different contract. Here the flat list of binaries is sufficient.

For `[{4, <<0>>}, {0, <<3, "c">>}, {2, "at"}]`, sorting yields offsets 0, 2, 4; joining yields `<<3, 99, 97, 116, 0>>`. [Chapter 16's decoder](16-frames-and-remainders.md) reads that as `cat` followed by an empty message. Reversing arrival order changes neither coverage nor result. No custom structure is needed merely to put a complete batch in order.

Run the example and [four tests](../lab/test/053-batch-fragments_test.exs) from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/053-batch-fragments.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/053-batch-fragments_test.exs)
```

The tests report **`4 tests, 0 failures`**, checking all six orders of the baseline, alternative fragment boundaries, and preserved repeated bytes. The example then exposes why the precondition matters.

### A plausible decoded frame can conceal missing input

The existing counterexample is `[{2, "A"}, {0, <<1>>}]`. Position 0 arrived; position 1 did not; position 2 arrived. The example does **not** pass this to the known-valid assembler. It performs the naive sort/map/join operations directly to exhibit the mistake:

| Evidence | Value |
| --- | --- |
| Actual supplied positions | 0 and 2 |
| Naively joined bytes | `<<1, 65>>` |
| Decode of those joined bytes | `{:ok, ["A"], <<>>}` |

Joining has moved the byte originally labeled 2 next to byte 0. The decoder sees only the resulting binary, not the discarded offsets. Its valid one-byte body proves framing of that binary, **not coverage of the original declared positions**. Sorting orders elements; it does not discover missing positions, reject overlaps, or authenticate the intended extent.

## Prove coverage before discarding offsets

[Lesson054](../lab/lib/lesson_054.ex) takes a proper finite fragment list and a declared nonnegative integer total byte length. Its result is `{:ok, binary}` or `{:error, reason}`, never partial joined output on failure. A **declared extent** of 5 means required positions 0 through 4. Without that declaration, a contiguous four-byte prefix could be either a complete short batch or a batch missing its suffix.

The public entry first uses `cond do`. Unlike `case`, which matches one value against patterns, `cond` evaluates conditions in order and executes the first **truthy** clause. Only `false` and `nil` are falsey in Elixir. A final `true ->` is the fallback; without a truthy clause, `cond` would raise. Here the checks reject an invalid total first, then a term failing `is_list/1`, then proceed. Thus invalid total takes precedence even when both arguments are wrong.

The list check is not a complete structural validator: `is_list/1` also accepts improper list tails. Proper list structure remains a caller precondition; an improper list may raise during enumeration. Do not generalize these tagged results into an all-terms-safe public parser.

There are then two passes:

1. **Shapes, in caller order.** Require a two-element tuple, a nonnegative integer offset, a binary payload, then a nonempty payload. Stop at the first malformed fragment. This happens before tuple-key sorting or calling `byte_size/1` on payloads.
2. **Coverage, in sorted offset order.** Begin with expected next offset 0 and no previous offset. Require every fragment to start exactly where the preceding accepted fragment ended, then require the final end to equal the declaration.

The second pass's core is an exact source excerpt:

```elixir
      Enum.reduce_while(ordered, {:next, 0, nil}, fn {offset, payload}, {:next, next, previous} ->
        cond do
          offset == previous -> {:halt, {:error, {:duplicate_offset, offset}}}
          offset < next -> {:halt, {:error, {:overlap, next, offset}}}
          offset > next -> {:halt, {:error, {:gap, next, offset}}}
          true -> {:cont, {:next, offset + byte_size(payload), offset}}
        end
      end)
```

As in Chapter 17, `reduce_while/3` receives element then accumulator. `{:cont, acc}` continues; `{:halt, acc}` immediately returns `acc`. Normal exhaustion also returns the final accumulator. Here its invariant is: all accepted ranges cover exactly positions 0 up to, but excluding, `next`, each once. A valid step extends that range by the payload's **byte count** and remembers this fragment's start.

Duplicate-start detection comes before overlap: the same start is a more specific rejection than merely starting before `next`. A different start below `next` overlaps; a start above it leaves a gap. The first violation in sorted order wins. This policy rejects even matching duplicate bytes or an overlap that could be trimmed. It does not merge, deduplicate, or repair input, and is not a claim about universal network retransmission semantics.

After traversal, `{:next, ^total, _previous}` matches success. The pin `^total` requires the already-declared value instead of rebinding it. Otherwise a contiguous batch returns `{:error, {:extent_mismatch, total, actual_end}}`.

The public `with` connects shape validation, sorting, and coverage validation. Recall Chapter 08: a failed `<-` match returns the nonmatching value unchanged and skips later steps. The clause `ordered <- Enum.sort_by(...)` uses a variable pattern, so it always matches a normally returned result and binds it; it is not an additional validation check. Only after both `:ok` checks does the body extract payloads and join. The sole assembly branch is therefore unreachable on a tagged validation failure; `with` does not rescue unexpected exceptions.

Run the [example](../lab/examples/054-validate-fragments.exs) and [tests](../lab/test/054-validate-fragments_test.exs) from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/054-validate-fragments.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/054-validate-fragments_test.exs)
```

Expect **`12 tests, 0 failures`**. Important changed cases are:

| Input and declaration | Result |
| --- | --- |
| `[{2, "A"}, {0, <<1>>}]`, total 3 | `{:error, {:gap, 1, 2}}` |
| `[{0, "cat"}, {2, "t"}]`, total 3 | `{:error, {:overlap, 3, 2}}` |
| Two `{0, "A"}` fragments, total 1 | `{:error, {:duplicate_offset, 0}}` |
| `[{0, <<3, "cat">>}]`, total 5 | `{:error, {:extent_mismatch, 5, 4}}` |
| `[]`, total 0 | `{:ok, <<>>}` |

An empty **fragment** is invalid; the nonempty fragment `<<0>>` remains valid data representing an empty **frame body**. Those different emptiness rules serve different contracts.

All six baseline permutations yield identical validated bytes. The test helper enumerates them recursively: the empty list has one ordering, `[]`; otherwise choose each distinct fragment as head and recurse after deleting that one choice. Input length decreases, and `flat_map/2` combines the resulting lists of orders. This tiny exhaustive check concerns the three-fragment fixture, not arbitrary large permutations.

Coverage and framing remain independent. `[{0, <<2, "A">>}]` with total 2 validates coverage, but decoding returns `{:incomplete, [], <<2, "A">>, 3}`. Conversely, the earlier concealed gap decodes completely despite invalid coverage. The declaration proves completeness **relative to the caller's extent**, not its authenticity or the correctness of a sender's frame lengths.

## Ask for a concrete benefit from retained state

A complete batch can wait, validate once, then release all bytes. A different requirement is falsifiable: **for arrivals at offsets 2, then 0, then 4, release the four-byte contiguous prefix at arrival 2 without losing or repeating bytes, while retaining bytes beyond gaps.** Does that require a new collection?

[Lesson055](../lab/lib/lesson_055.ex) answers with an **offline trusted partial-trace experiment**. It assumes a proper finite arrival list, nonnegative integer extent and offsets, nonempty binary payloads, no duplicate or overlapping ranges, and every range inside the extent. Coverage may be partial. It does not validate those preconditions and is not a public insertion API, an untrusted-input buffer, or a resumable service. Malformed inputs go directly to Lesson054, as the existing example demonstrates—not through the experiment to see what happens.

The incremental algorithm carries `{pending_fragments, next_byte_offset, cumulative_comparisons}`. At each arrival it prepends the fragment, sorts pending by offset, and scans only the exact contiguous prefix beginning at `next`. The actual scan is:

```elixir
  defp scan([], next, pieces, count), do: {[], next, pieces, count}

  defp scan([{offset, payload} | tail] = pending, next, pieces, count) do
    count = count + 1

    if offset == next do
      scan(tail, next + byte_size(payload), [payload | pieces], count)
    else
      {pending, next, pieces, count}
    end
  end
```

The head pattern also binds the whole nonempty list as `pending`. A matching offset consumes that fragment, advances by byte count, and prepends its payload to reversed `pieces`. A gap returns the **entire untouched remaining list**, not just the first blocked fragment. The caller reverses emitted pieces and joins them. Released fragments disappear from algorithm pending state.

Under the trusted disjoint-range preconditions, every arrived byte belongs to exactly one of two places: the emitted prefix or pending, never both and never neither. `next` advances only by released bytes. Removing consumed fragments prevents repeat release; retaining the gap tail prevents loss.

`Enum.map_reduce/3` makes both the trace and the evolving accumulator explicit. Its callback receives the arrival element first and current accumulator second, then returns `{row, new_accumulator}`; the function returns `{mapped_list, final_accumulator}`. The source's `_state` intentionally ignores that final accumulator: the returned history exposes observations, not a state accepted by a later insertion call.

The batch comparison uses `Enum.with_index/1` to pair each arrival with a zero-based **arrival index**, not a byte offset. It models waiting until the last arrival, then releasing only if the separate `Lesson054.assemble/2` result succeeds. That result is also returned as `final_validation`, the authoritative full-coverage oracle—an independent expected result against which early releases are checked. On batch failure, no bytes are released.

The linked example and tests also use **expression captures**, unlike the previously taught named capture `&Module.function/arity`. The outer `&` builds an anonymous function, and `&1` denotes its first argument: `& &1.released` is equivalent to `fn row -> row.released end`. Likewise, the example's `&IO.inspect(&1, binaries: :as_binaries, limit: :infinity)` constructs a callback that inspects each supplied row when invoked; it does not inspect a row when the callback is constructed.

For the baseline, the [tests](../lab/test/055-structure-decision_test.exs) establish this compact trace:

| Arrival | Newly released bytes | Next offset | Incremental pending | Prefix comparisons / cumulative | Batch released bytes |
| --- | --- | ---: | --- | --- | ---: |
| `{2, "at"}` | `<<>>` (0) | 0 | `[{2, "at"}]` | 1 / 1 | 0 |
| `{0, <<3, "c">>}` | `<<3, "cat">>` (4) | 4 | `[]` | 2 / 3 | 0 |
| `{4, <<0>>}` | `<<0>>` (1) | 5 | `[]` | 1 / 4 | 5 |

Arrival 2 fills positions 0 and 1, enabling release of both its own bytes and the two previously pending bytes. The list baseline meets the stated early-release requirement. Final validation returns `{:ok, <<3, "cat", 0>>}`. The example decodes the **final combined bytes** using existing decoder functions; it does not implement per-arrival resequencer/decoder composition.

Run the [example](../lab/examples/055-structure-decision.exs) and focused tests from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/055-structure-decision.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/055-structure-decision_test.exs)
```

Expect **`8 tests, 0 failures`**. The example prints full snapshots; map field display order is not a contract. Tests independently assign each byte its absolute position and compare arrived bytes against emitted-plus-pending bytes, including all six baseline arrival orders and repeated byte values.

### Change the trace before changing the collection

The existing variations distinguish progress from completeness:

- **In order, 0 → 2 → 4:** releases have lengths 2, 2, 1, with one prefix comparison per arrival and no pending afterward.
- **Tiny complete batch `[{0, <<0>>}]`:** both policies release on the only arrival. Ordinary Lesson054 validation/join is simpler; incremental state earns no earlier output.
- **Missing first fragment, 2 → 4:** emits nothing and retains 2, then 3 logical payload bytes. Final validation reports `{:gap, 0, 2}` inside an error tuple.
- **Internal gap, 4 → 0 → 2:** releases lengths 0, 2, 3. Offset 4 survives the gap after arrival 2 and leaves only when offset 2 arrives. Comparisons are 1, 2, 2, including the stop at the gap.
- **Missing suffix:** one `{0, <<3, "cat">>}` arrival with total 5 releases four bytes and leaves empty pending, yet final validation reports `{:extent_mismatch, 5, 4}`. No retained fragment is blocked, but required position 4 is absent.

Thus empty pending and `gap_blocked: false` do not establish complete extent or EOF. They describe only currently retained fragments. Early output is not permission to skip final coverage checks.

## Keep measurements narrower than conclusions

The comparison counter measures exactly one `offset == next` test per visited nonempty head, including a head that stops the scan at a gap. Empty-list termination adds zero. Batch rows record zero **prefix-scan** comparisons and `:not_scanned` gap status; they do not claim validation is free.

Sorting, snapshot traversals, reversal, joining, allocation, and byte copying are excluded. These counts are not one performance score and establish no universal speed ranking. As a scaling **inference**, not a benchmark, sorting with `p` pending fragments typically costs `O(p log p)` per arrival; scanning grows with the visited prefix, including a possible blocked head. Big-O notation describes how work grows with input size, not elapsed seconds. Repeated arrivals behind a missing prefix repeat sorting. Snapshots also traverse pending to count fragments and bytes; emitted pieces must be reversed and joined.

Logical pending payload bytes exclude collection overhead, larger backing binaries referenced by slices, transient sorting/joining, original input, and output histories. This offline demonstration retains the input for its oracle and both histories with releases and pending snapshots. Those are separate from the algorithm's current pending value, but still real retention. There is no admission limit: across growing extents, a missing prefix can retain arbitrarily many later arrivals. A fixed finite valid extent bounds only that particular trace, not general application memory.

A future pending-byte policy would need to calculate prospective contiguous release, count the **residual** pending bytes, and decide before committing. Rejection would emit nothing and preserve prior state. That is a policy assessment, not an implemented cap here, and would still not bound transient input or global physical memory.

## Choose operations, not novelty

The installed Elixir 1.19.5 contracts for [sort_by](https://hexdocs.pm/elixir/1.19.5/Enum.html#sort_by/3), [map](https://hexdocs.pm/elixir/1.19.5/Enum.html#map/2), [reduce_while](https://hexdocs.pm/elixir/1.19.5/Enum.html#reduce_while/3), [map_reduce](https://hexdocs.pm/elixir/1.19.5/Enum.html#map_reduce/3), [with_index](https://hexdocs.pm/elixir/1.19.5/Enum.html#with_index/2), and [iodata conversion](https://hexdocs.pm/elixir/1.19.5/IO.html#iodata_to_binary/1) supply the operations already used. Other ordinary collections, including OTP 28.3.2's tree and queue modules, offer different operations, not automatic correctness:

- A [Map](https://hexdocs.pm/elixir/1.19.5/Map.html) keyed by offset can fetch the exact `next` key and remove emitted entries without sorting. `Map.fetch/2` returns `{:ok, payload}` or `:error`; `Map.pop/2` returns the value and updated map. But `Map.put/3` replaces an existing exact (`===`) key, so duplicate rejection needs an explicit policy. Map enumeration is not offset order; exact lookup does not require it.
- OTP's [:gb_trees](https://www.erlang.org/docs/28/apps/stdlib/gb_trees.html) provides ordered lookup and smallest-key operations. Ordered minima or range requirements could justify ordering; exact-next lookup alone does not demand it. Trees are opaque: use their API, not patterns against internals. They compare keys with `==`, do not rebalance after deletion, and can retain height reflecting an earlier larger tree. `insert/3` crashes for an existing key; `delete/2` crashes for a missing key; taking the smallest requires a nonempty tree. None of those policies is an interval validator.
- OTP's [:queue](https://www.erlang.org/docs/28/apps/stdlib/queue.html) preserves FIFO—first in, first out—arrival order. Rear insertion and front removal do not sort offsets: offset 2 at the front would block the later offset 0 in this fixture. Efficient FIFO operations solve a different ordering problem.

Neither map nor tree automatically validates overlap, declared extent, or resource caps. Resequencing is an established technique, not evidence that we need a novel collection. Here the ordinary list already meets the demonstrated early-output requirement; no unmet operation or resource requirement justifies custom collection work.

## Finish with the decision the evidence earned

**Retained state earned early progress; a new collection did not.** Complete tiny batches favor validated batch assembly. Trusted partial traces demonstrate what ordinary pending state can release, while keeping full coverage as a separate result. [Goals 056](../goals/056-resequencing-buffer.md) and [057](../goals/057-compose-framing.md) remain closed conditional specifications, unimplemented—not additional capabilities established by these examples. There is no buffer insertion API, cap, or composed incremental recovery system to run.

The course closes with the same reasoning it began with: immutable values preserve old facts; patterns expose shape; functions state transformations and failure boundaries; byte contracts identify the units that matter; invariants give retained state meaning; tests challenge that meaning with changed inputs. Library choices follow the operations and distinctions the application actually needs. The successful conclusion is not a new framework or fictional throughput gain. It is knowing why ordinary data suffices, what the evidence proves, and where its guarantees stop.

---

[Previous: 17](17-incremental-decoding.md) · [Course](README.md) · Next: —
