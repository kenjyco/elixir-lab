# From the repository root:
# (cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/028-unicode.exs)

IO.puts("Baseline: {bytes, codepoints, graphemes}")
IO.inspect(ElixirLab.TextUnitCounts.counts("cat"), label: "ASCII cat")
precomposed = "é"
IO.inspect(ElixirLab.TextUnitCounts.counts(precomposed), label: "precomposed accent")

IO.puts("Changed: combining sequence and empty text")
# Keep this explicit escape: U+0065 followed by U+0301, not U+00E9.
combining = "e\u0301"
IO.inspect(ElixirLab.TextUnitCounts.counts(combining), label: "combining e + acute")
IO.inspect(String.codepoints(combining), label: "one binary per codepoint")
IO.inspect(String.graphemes(combining), label: "one binary per grapheme")
IO.inspect(ElixirLab.TextUnitCounts.counts(""), label: "empty")

IO.puts("Representation: codepoint integers versus UTF-8 bytes")
IO.inspect(precomposed == <<195, 169>>, label: "precomposed equals its UTF-8 bytes")
IO.inspect(combining == <<101, 204, 129>>, label: "combining equals its UTF-8 bytes")
IO.inspect(precomposed, binaries: :as_binaries, label: "precomposed bytes")
IO.inspect(String.to_charlist("cat"), charlists: :as_lists, label: "cat codepoints")
IO.inspect(String.to_charlist(precomposed), charlists: :as_lists, label: "precomposed codepoints")
IO.inspect(~c"é", charlists: :as_lists, label: "same list via ~c")
IO.inspect(String.to_charlist(combining), charlists: :as_lists, label: "combining codepoints")

IO.puts("Counterexample: a binary that is not valid UTF-8 text")
invalid = <<255>>
IO.inspect(byte_size(invalid), label: "binary byte size")
IO.inspect(String.valid?(invalid), label: "valid UTF-8?")
