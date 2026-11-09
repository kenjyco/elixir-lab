# 028 · Distinguish text, graphemes and bytes

**Outcome and question.** Why can a visible character have several bytes or code points?

**Prerequisites.** [018](018-enum-transform.md), [021](021-repeatable-tests.md), [023](023-keywords.md), [026](026-exceptions.md). Strings as values, lists, Enum, integer counts and exceptions.

**Dispatch gate.** Core

**Language and library.** `String.length/1`, `graphemes/1`, `codepoints/1`, `valid?/1`; `byte_size/1`; `<<>>`; `String.to_charlist/1` and `~c` notation.

**Permitted scope.** Compare ASCII, precomposed accented text and a combining sequence. Introduce UTF-8 and integer byte literals, then contrast a binary string with a charlist of Unicode code points.

**Expected artifacts.** `lab/lib/lesson_028.ex`, `lab/examples/028-unicode.exs`, and `lab/test/028-unicode_test.exs`. Keep explanation near the relevant code; use the shared dependency-free project from Goal 021.

**Replay from the repository root.** The artifacts are to be implemented later. The main example must run both the baseline and changed cases below in clearly identified sections, except when a separate companion is specified.

```sh
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/028-unicode.exs)
(cd lab && MIX_BUILD_PATH=../../runs/mix-build mix test test/028-unicode_test.exs)
```

**Baseline observations.** `"cat"` has 3 bytes and 3 graphemes; precomposed `"é"` has 2 bytes and 1 grapheme. `"e\u0301"` has 3 bytes, 2 code points and 1 grapheme.

**Changed input or failure.** `<<255>>` has byte size 1 but String.valid? is false. An empty string has 0 bytes and 0 graphemes. Print charlists explicitly as lists to avoid confusing display with representation.

**Driver verification.** Assert the exact byte, code-point and grapheme counts and invalid-UTF-8 predicate; inspect fixture source to ensure the combining form has not been normalized accidentally. Apply the shared verification contract in [the goal index](README.md).

**Explain to the reader.** Elixir strings are UTF-8 binaries by convention; not every binary is valid text. A grapheme is a user-facing unit, a code point is a Unicode value, and byte counts measure storage. Charlist elements are code points, not UTF-8 bytes.

**Explicit exclusions.** Unicode normalization policy, full segmentation algorithms and treating bytes as characters.

**Stop condition.** The three counting models, charlist distinction and invalid binary counterexample are reproducible.
