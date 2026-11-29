# 18 · Validate coverage, then justify representation

Does useful early output require a new collection, or better use of ordinary data? [Chapter 17](17-incremental-decoding.md) earned retained state by carrying an unfinished frame across **ordered, contiguous** chunks. Now fragments may arrive out of order. Before feeding any decoder, we must ask a different question: which byte positions actually arrived?

This final chapter connects [collection choices](07-collection-choices.md), [executable contracts](06-summaries-and-tests.md), and [failure composition](08-failure-contracts.md) to that question. We will first separate ordering from validation, then use a small experiment to decide what early release actually earns.

**Run each command from the `elixir-lab` repository root.** The parentheses let `cd lab` change directories only for that command. The experiments compare returned values, including `{:error, reason}`; an expected rejection is not a shell failure.

## Establish what a fragment means

A fragment is a two-element tuple `{byte_offset, nonempty_binary}`. Offset 2 means “the first byte here belongs at absolute byte position 2.” It is neither the second arrival nor the second character. A fragment at offset 2 with two bytes owns positions 2 and 3; its **exclusive end**, the position immediately afterward, is 4.

Fragment boundaries need not match frame boundaries or UTF-8 code-point boundaries. The UTF-8 bytes `195, 169` for `é` can land in separate fragments, as can a frame header and its body. Assembly must preserve arbitrary bytes, including 255, zeros, and repeated payloads—not decode characters or eliminate duplicates by value.

[ElixirLab.KnownValidFragmentBatch](../lab/lib/lesson_053.ex) deliberately starts with a strong precondition: a known-valid, complete, nonempty finite batch, with nonnegative integer offsets, nonempty binaries, and exactly contiguous coverage from 0 without gaps or overlaps. **It does not check that precondition.** Its `@moduledoc` attaches documentation to the module; triple quotes delimit a multiline string. Documentation describes the caller's obligation, not a runtime guard.

Read the three operations in the function body. Each `fn pattern -> expression end` builds a callback; a tuple pattern binds the field the callback needs, and a name beginning with `_` signals an intentionally unused binding.

```elixir
    ordered = Enum.sort_by(fragments, fn {offset, _payload} -> offset end)

    payloads = Enum.map(ordered, fn {_offset, payload} -> payload end)

    IO.iodata_to_binary(payloads)
```

The first callback extracts `offset` from each fragment and ignores `_payload`. `Enum.sort_by` uses those keys to return the **original tuples** in ascending offset order. The next callback extracts one payload from each sorted tuple. Only then are offsets discarded, with every payload occurrence still in order.

A list of binaries is **iodata**: raw byte/binary data accepted by IO operations. More generally, iodata can contain nested lists of bytes (integers 0 through 255) and binaries, with a binary also permitted as a list tail. `IO.iodata_to_binary(payloads)` joins those bytes without Unicode encoding conversion. An integer in iodata means a raw byte, not a Unicode codepoint to encode as UTF-8; character-data conversion is a different contract. Here the flat list of binaries is sufficient.

> See official docs on: [Sorting by a key](https://hexdocs.pm/elixir/1.19.5/Enum.html#sort_by/3), [Mapping each element](https://hexdocs.pm/elixir/1.19.5/Enum.html#map/2), [Joining iodata into a binary](https://hexdocs.pm/elixir/1.19.5/IO.html#iodata_to_binary/1).

The runner uses `IO.inspect` with trailing keyword options: `label: "..."` prefixes the display, and `binaries: :as_binaries` asks for byte notation even when the bytes could print as a string. Without that display option, `""` and `<<>>` still denote the same empty binary. Recall [Chapter 16's decoder](16-frames-and-remainders.md): the first byte of each frame gives the body length in bytes, including zero.

**Think it through.** For `[{4, <<0>>}, {0, <<3, "c">>}, {2, "at"}]`, write the sorted offsets, joined bytes, and decoded bodies. What changes if you reverse the arrivals? Now join the raw fixture `[{8, <<0>>}, {4, <<169, 1>>}, {0, <<4, 255, 0, 195>>}, {6, <<255, 0>>}]` and mark its frame boundaries. Finally, for `[{2, "A"}, {0, <<1>>}]`, mark the supplied positions before tracing the same operations directly, **outside** the assembler's contract. What will the decoder see, and what information can it no longer check?

**Think it through.** In the tests, why must `[{3, <<1, "A">>}, {2, <<0>>}, {0, <<1, "A">>}, {5, <<0>>}]` retain both copies of each payload binary? Predict what the decoded-body assertion would see if somebody deduplicated payloads just before joining.

Run the [complete-batch assembly example](../lab/examples/053-batch-fragments.exs) and [four tests](../lab/test/053-batch-fragments_test.exs) from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/053-batch-fragments.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/053-batch-fragments_test.exs)
```

**Answer.** The baseline sorts to offsets 0, 2, 4 and joins to `<<3, 99, 97, 116, 0>>`, which decodes to `cat` and an empty body. Reversing arrival order changes neither coverage nor result. The raw fixture joins to `<<4, 255, 0, 195, 169, 1, 255, 0, 0>>`: a four-byte body, a one-byte body `<<255>>`, then two empty bodies. The gaps case below shows what sorting alone cannot establish.

**Answer.** Both occurrences are required at different offsets: the bodies are `["A", "", "A", ""]`. Deduplication would leave only `["A", ""]`, even though those shorter bytes still decode. That proposed change is a reasoning check, not a second run. The supplied tests report **`4 tests, 0 failures`**, checking all six orders of the baseline, alternative fragment boundaries, and preserved repeated bytes.

### A plausible decoded frame can conceal missing input

The existing counterexample is `[{2, "A"}, {0, <<1>>}]`. Position 0 arrived; position 1 did not; position 2 arrived. The example does **not** pass this to the known-valid assembler. It performs the naive sort/map/join operations directly to exhibit the mistake:

| Evidence | Value |
| --- | --- |
| Actual supplied positions | 0 and 2 |
| Naively joined bytes | `<<1, 65>>` |
| Decode of those joined bytes | `{:ok, ["A"], <<>>}` |

Joining has moved the byte originally labeled 2 next to byte 0. The decoder sees only the resulting binary, not the discarded offsets. Its valid one-byte body proves framing of that binary, **not coverage of the original declared positions**. Sorting orders elements; it does not discover missing positions, reject overlaps, or authenticate the intended extent.

## Prove coverage before discarding offsets

[ElixirLab.ValidatedFragmentBatch](../lab/lib/lesson_054.ex) takes a proper finite fragment list and a declared nonnegative integer total byte length. Its result is `{:ok, binary}` or `{:error, reason}`, never partial joined output on failure. A **declared extent** of 5 means required positions 0 through 4. Without that declaration, a contiguous four-byte prefix could be either a complete short batch or a batch missing its suffix.

The public entry first uses `cond do`. Unlike `case`, which matches one value against patterns, `cond` evaluates conditions in order and executes the first **truthy** clause. Only `false` and `nil` are falsey in Elixir. A final `true ->` is the fallback; without a truthy clause, `cond` would raise. Here the checks reject an invalid total first, then fragments for which `is_list(fragments)` returns `false`, then proceed. Thus invalid total takes precedence even when both arguments are wrong.

The list check is not a complete structural validator: `is_list(fragments)` also accepts an improper list. Proper list structure remains a caller precondition; an improper list may raise during enumeration. Do not generalize these tagged results into an all-terms-safe public parser.

There are then two passes:

1. **Shapes, in caller order.** Require a two-element tuple, a nonnegative integer offset, a binary payload, then a nonempty payload. Stop at the first malformed fragment. The validator checks `byte_size(payload) == 0` only after confirming that the payload is a binary. It sorts by offset only after every fragment passes these shape checks.
2. **Coverage, in sorted offset order.** Begin with expected next offset 0 and no previous offset. Require every fragment to start exactly where the preceding accepted fragment ended, then require the final end to equal the declaration.

As in Chapter 17, `Enum.reduce_while` gives the callback the element first and the accumulator second. Return `{:cont, acc}` to continue or `{:halt, acc}` to return `acc` immediately. Normal exhaustion returns the final accumulator. Here `{:next, next, previous}` tracks the next required offset and the last accepted start; `nil` marks that no start has been accepted yet.

> See official docs on: [Reduction with early termination](https://hexdocs.pm/elixir/1.19.5/Enum.html#reduce_while/3).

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

The invariant is: all accepted ranges cover exactly positions 0 up to, but excluding, `next`, each once. A valid step extends that range by the payload's **byte count** and remembers this fragment's start.

Duplicate-start detection comes before overlap: the same start is a more specific rejection than merely starting before `next`. A different start below `next` overlaps; a start above it leaves a gap. The first violation in sorted order wins. This policy rejects even matching duplicate bytes or an overlap that could be trimmed. It does not merge, deduplicate, or repair input, and is not a claim about universal network retransmission semantics.

After traversal, `{:next, ^total, _previous}` matches success. The pin `^total` requires the already-declared value instead of rebinding it. Otherwise a contiguous batch returns `{:error, {:extent_mismatch, total, actual_end}}`.

The public `with` connects shape validation, sorting, and coverage validation. Recall Chapter 08: a failed `<-` match returns the nonmatching value unchanged and skips later steps. The clause `ordered <- Enum.sort_by(...)` uses a variable pattern, so it always matches a normally returned result and binds it; it is not an additional validation check. Only after both `:ok` checks does the body extract payloads and join. The sole assembly branch is therefore unreachable on a tagged validation failure; `with` does not rescue unexpected exceptions.

**Think it through.** Use the same baseline at total 5, then reverse it: what exact bytes should both orders validate? For `[{5, <<0>>}, {2, <<0>>}, {3, <<1, 255>>}, {0, <<1, 255>>}]` at total 6, trace the accepted starts and write the joined bytes. For each of these, name the first rejecting check or explain why it succeeds: the earlier gapped input at total 3; `[{0, "cat"}, {2, "t"}]` at total 3; two `{0, "A"}` fragments at total 1; `[{0, <<3, "cat">>}]` at total 5; the baseline at total 4; and `[]` at total 0. For a single fragment, try offsets `-1` and `0.0` with payload `"A"` and total 1, then offset 0 with `<<>>` at total 0 or `[65]` at total 1. What if the total itself is `-1`? Last, predict coverage and decoding **separately** for `[{0, <<2, "A">>}]` at total 2.

**Think it through.** For the test input `[{2, "A"}, {-1, nil}]` at total 3, does the validator first report a gap, a nonbinary payload, or an invalid offset? Which ordering rule lets you decide without running it?

Run the [example](../lab/examples/054-validate-fragments.exs) and [tests](../lab/test/054-validate-fragments_test.exs) from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/054-validate-fragments.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/054-validate-fragments_test.exs)
```

**Answer.** Both baseline orders validate to `<<3, 99, 97, 116, 0>>` and decode to the same two bodies. The raw fixture accepts starts 0, 2, 3, and 5, producing `<<1, 255, 0, 1, 255, 0>>` without dropping repeated bytes. An invalid total is rejected before fragment inspection. Negative and noninteger offsets fail the offset check; `[65]` fails the binary check, and `<<>>` fails the nonempty check. After shape checks, the coverage cases resolve as follows:

| Input and declaration | Result |
| --- | --- |
| `[{2, "A"}, {0, <<1>>}]`, total 3 | `{:error, {:gap, 1, 2}}` |
| `[{0, "cat"}, {2, "t"}]`, total 3 | `{:error, {:overlap, 3, 2}}` |
| Two `{0, "A"}` fragments, total 1 | `{:error, {:duplicate_offset, 0}}` |
| `[{0, <<3, "cat">>}]`, total 5 | `{:error, {:extent_mismatch, 5, 4}}` |
| Baseline, total 4 | `{:error, {:extent_mismatch, 4, 5}}` |
| `[]`, total 0 | `{:ok, <<>>}` |

An empty **fragment** is invalid; the nonempty fragment `<<0>>` remains valid data representing an empty **frame body**. Those different emptiness rules serve different contracts.

**Answer.** The test expects `{:error, {:invalid_offset, -1}}`: all shapes are checked before coverage, and each offset is checked before its payload. The focused suite reports **`12 tests, 0 failures`**. All six baseline permutations yield identical validated bytes. The test helper enumerates them recursively: the empty list has one ordering, `[]`; otherwise choose each distinct fragment as head and recurse after deleting that one choice. Input length decreases, and `Enum.flat_map` combines the resulting lists of orders. This tiny exhaustive check concerns the three-fragment fixture, not arbitrary large permutations.

Coverage and framing remain independent. `[{0, <<2, "A">>}]` with total 2 validates coverage, but decoding returns `{:incomplete, [], <<2, "A">>, 3}`. Conversely, the earlier concealed gap decodes completely despite invalid coverage. The declaration proves completeness **relative to the caller's extent**, not its authenticity or the correctness of a sender's frame lengths.

## Ask for a concrete benefit from retained state

A complete batch can wait, validate once, then release all bytes. An early-release policy has a different job: **release the entire available contiguous prefix as soon as it extends, without losing or repeating bytes, and retain what is still beyond a gap.** Does that require a new collection?

[ElixirLab.PartialTraceComparison](../lab/lib/lesson_055.ex) answers with an **offline trusted partial-trace experiment**. It assumes a proper finite arrival list, nonnegative integer extent and offsets, nonempty binary payloads, no duplicate or overlapping ranges, and every range inside the extent. Coverage may be partial. It does not validate those preconditions and is not a public insertion API, an untrusted-input buffer, or a resumable service. Malformed inputs go directly to ElixirLab.ValidatedFragmentBatch, as the existing example demonstrates—not through the experiment to see what happens.

The incremental algorithm carries `{pending_fragments, next_byte_offset, cumulative_comparisons}`. At each arrival it prepends the fragment, sorts pending by offset, and scans only the exact contiguous prefix beginning at `next`. In the scan's function head, `[head | tail]` separates the first list element from the remaining list. Matching `[{offset, payload} | tail] = pending` also gives the whole nonempty list the name `pending`. The scan is:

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

A matching offset consumes that fragment, advances by byte count, and prepends its payload to reversed `pieces`. A gap returns the **entire untouched remaining list**, not just the first blocked fragment. The caller reverses emitted pieces and joins them. Released fragments disappear from algorithm pending state.

Under the trusted disjoint-range preconditions, every arrived byte belongs to exactly one of two places: the emitted prefix or pending, never both and never neither. `next` advances only by released bytes. Removing consumed fragments prevents repeat release; retaining the gap tail prevents loss.

`Enum.map_reduce` visits each arrival with the current `{pending, next, comparisons}`. On each visit the callback takes the arrival first and the accumulator second, then returns `{row, new_accumulator}`. The row goes into the trace and the new accumulator goes into the next visit. The call returns `{mapped_list, final_accumulator}`. The binding `_state` leaves the final accumulator unused because the caller takes the history.

The batch comparison uses `Enum.with_index(arrivals)` to pair each arrival with a zero-based **arrival index**, not a byte offset. It models waiting until the last arrival, then releasing only if the separate `ElixirLab.ValidatedFragmentBatch.assemble(arrivals, total)` result succeeds. That result is also returned as `final_validation`, so the caller can compare the early releases with the independently assembled batch. On batch failure, no bytes are released.

> See official docs on: [Mapping while carrying an accumulator](https://hexdocs.pm/elixir/1.19.5/Enum.html#map_reduce/3), [Pairing arrivals with indices](https://hexdocs.pm/elixir/1.19.5/Enum.html#with_index/2).

The linked example and tests also use **expression captures**, unlike the previously taught named capture `&Module.function/arity`. The outer `&` builds an anonymous function, and the placeholders `&1`, `&2`, and so on denote its first, second, and subsequent arguments. Thus `& &1.released` is equivalent to `fn row -> row.released end`. In the runner's inspection options, `limit: :infinity` disables the item-count truncation limit. The expression `&IO.inspect(&1, binaries: :as_binaries, limit: :infinity)` constructs a callback: the inspection happens only when that callback is invoked with a row.

**Think it through.** At total 5, start with `[{2, "at"}, {0, <<3, "c">>}, {4, <<0>>}]`. After each arrival, write what each policy releases. For the incremental policy, also record `next`, pending, and the number of comparisons in `scan`. Does a comparison that blocks release count? Does reaching the empty list count? Check whether the combined releases should match the independent final validation.

**Think it through.** Keep the same fragments and total, but try orders 0 → 2 → 4 and 4 → 0 → 2. In the second order, where is the offset-4 fragment after the offset-0 arrival? Compare those traces with 2 → 4 alone, a singleton `{0, <<0>>}` at total 1, and a singleton `{0, <<3, "cat">>}` at total 5. Predict the releases, retained bytes when a gap blocks, and final coverage. In which cases does waiting change what the consumer gets before the end? Would empty pending justify declaring the batch complete?

**Think it through.** The tests compare bytes by absolute position after each arrival. Suppose a fragment leaves pending storage and is released, but the same fragment also stays in the reported pending list. Which two records now claim the same position? Could two identical payloads at different offsets legitimately appear in the ledger?

Run the [example](../lab/examples/055-structure-decision.exs) and [focused tests](../lab/test/055-structure-decision_test.exs) from the repository root:

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/055-structure-decision.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/055-structure-decision_test.exs)
```

**Answer.** *Baseline trace.* The second arrival fills the leading gap. Count each nonempty head tested, including a blocked head, but not the empty-list stop. Compare your trace with these rows:

| Arrival | Newly released bytes | Next offset | Incremental pending | Prefix comparisons / cumulative | Batch released bytes |
| --- | --- | ---: | --- | --- | ---: |
| `{2, "at"}` | `<<>>` (0) | 0 | `[{2, "at"}]` | 1 / 1 | 0 |
| `{0, <<3, "c">>}` | `<<3, "cat">>` (4) | 4 | `[]` | 2 / 3 | 0 |
| `{4, <<0>>}` | `<<0>>` (1) | 5 | `[]` | 1 / 4 | 5 |

The second arrival starts at byte offset 0 and fills positions 0 and 1, enabling release of both its own bytes and the two previously pending bytes. The list baseline meets the stated early-release requirement. Final validation returns `{:ok, <<3, "cat", 0>>}`. The example decodes the **final combined bytes** using existing decoder functions; it does not implement per-arrival resequencer/decoder composition.

**Answer.** *Position ledger.* The released prefix and the pending list would both claim the same position and byte. The sorted ledger on the output side would contain that pair twice, while the arrivals supply it once. Equal bytes at different positions are legitimate and remain distinct pairs. The test checks that reconstructed positions and values agree with arrivals. Once identical bytes are joined, it cannot tell which physical copy supplied one of them. The focused suite reports **`8 tests, 0 failures`**.

### Change the trace before changing the collection

**Answer.** *Arrival-order variations.* The variations separate progress from completeness. The in-order and internal-gap traces release bytes before the batch policy does; the missing-suffix trace emits an available prefix even though the batch policy ultimately releases nothing. The tiny batch has no earlier arrival to take advantage of:

- **In order, 0 → 2 → 4:** releases have lengths 2, 2, 1, with one prefix comparison per arrival and no pending afterward.
- **Tiny complete batch `[{0, <<0>>}]`:** both policies release on the only arrival. Ordinary ElixirLab.ValidatedFragmentBatch validation/join is simpler; incremental state earns no earlier output.
- **Missing first fragment, 2 → 4:** emits nothing and retains 2, then 3 logical payload bytes. Final validation reports `{:gap, 0, 2}` inside an error tuple.
- **Internal gap, 4 → 0 → 2:** releases lengths 0, 2, 3. Offset 4 survives the gap after the second arrival (offset 0) and leaves only when the third fragment arrives at offset 2. Comparisons are 1, 2, 2, including the stop at the gap.
- **Missing suffix:** one `{0, <<3, "cat">>}` arrival with total 5 releases four bytes and leaves empty pending, yet final validation reports `{:extent_mismatch, 5, 4}`. No retained fragment is blocked, but required position 4 is absent.

Thus empty pending and `gap_blocked: false` do not establish complete extent or EOF. They describe only currently retained fragments. Early output is not permission to skip final coverage checks.

## Keep measurements narrower than conclusions

The comparison counter measures exactly one `offset == next` test per visited nonempty head, including a head that stops the scan at a gap. Empty-list termination adds zero. Batch rows record zero **prefix-scan** comparisons and `:not_scanned` gap status; they do not claim validation is free.

Sorting, snapshot traversals, reversal, joining, allocation, and byte copying are excluded. These counts are not one performance score and establish no universal speed ranking. As a scaling **inference**, not a benchmark, sorting with `p` pending fragments typically costs `O(p log p)` per arrival; scanning grows with the visited prefix, including a possible blocked head. Big-O notation describes how work grows with input size, not elapsed seconds. Repeated arrivals behind a missing prefix repeat sorting. Snapshots also traverse pending to count fragments and bytes; emitted pieces must be reversed and joined.

Logical pending payload bytes exclude collection overhead, larger backing binaries referenced by slices, transient sorting/joining, original input, and output histories. This offline demonstration retains the input for its oracle and both histories with releases and pending snapshots. Those are separate from the algorithm's current pending value, but still real retention. There is no admission limit: across growing extents, a missing prefix can retain arbitrarily many later arrivals. A fixed finite valid extent bounds only that particular trace, not general application memory.

A future pending-byte policy would need to calculate prospective contiguous release, count the **residual** pending bytes, and decide before committing. Rejection would emit nothing and preserve prior state. That is a policy assessment, not an implemented cap here, and would still not bound transient input or global physical memory.

## Choose operations, not novelty

Imagine offset `2` arriving before offset `0`. To release bytes as soon as the gap closes, the consumer needs to find the fragment whose offset equals `next`. How would that lookup work in another collection?

- **Map.** With offsets as keys, `Map.fetch(pending, next)` returns `{:ok, payload}` or `:error` without sorting. Once the key is found, `Map.pop(pending, next)` returns its value and the map with the entry removed. Inserting with `Map.put` replaces an existing exact (`===`) key, so rejecting duplicate offsets takes a separate check. Exact lookup works regardless of enumeration order.
- **Ordered tree.** OTP’s `:gb_trees` supports ordered lookup and taking the smallest key. Those operations can matter for ranges or minima. Treat the tree as opaque and use its functions to access it. It compares keys with `==`. Inserting with `:gb_trees.insert(key, value, tree)` raises an error if the key exists. Deleting with `:gb_trees.delete(key, tree)` raises an error if the key is missing. Taking the smallest requires a nonempty tree. Deletion does not rebalance the tree, so its height can still reflect an earlier, larger set of keys.
- **Queue.** OTP’s `:queue` keeps first-in, first-out arrival order. If offset `2` goes in before offset `0`, it also comes out first. Adding at the rear and removing at the front would leave the needed offset waiting behind the very fragment that depends on it.

> See official docs on: [Map lookup and removal](https://hexdocs.pm/elixir/1.19.5/Map.html), [OTP ordered trees](https://www.erlang.org/docs/28/apps/stdlib/gb_trees.html), [OTP FIFO queues](https://www.erlang.org/docs/28/apps/stdlib/queue.html).

Neither map nor tree automatically validates overlap, declared extent, or resource caps. Resequencing is an established technique, not evidence that we need a novel collection. Here the ordinary list already meets the demonstrated early-output requirement; no unmet operation or resource requirement justifies custom collection work.

## Finish with the decision the evidence earned

For a tiny complete batch, validate the full extent and join the bytes once. When the caller needs the contiguous prefix earlier, the ordinary list holds later fragments until the gap closes. The example decodes the assembled bytes after checking their full extent. No observed case requires a custom resequencing buffer or feeding released fragments into a decoder as they arrive.

The course closes with the same reasoning it began with: immutable values preserve old facts; patterns expose shape; functions state transformations and failure boundaries; byte contracts identify the units that matter; invariants give retained state meaning; tests challenge that meaning with changed inputs. Library choices follow the operations and distinctions the application actually needs. The successful conclusion is not a new framework or fictional throughput gain. It is knowing why ordinary data suffices, what the evidence proves, and where its guarantees stop.

---

[Previous: 17](17-incremental-decoding.md) · [Return to the complete course](README.md)
