# From the repository root:
# (cd lab && MIX_BUILD_PATH=../../runs/mix-build mix run examples/028-unicode.exs)
# Installed contracts: Elixir 1.19.5, String, Kernel.SpecialForms <<>>/1,
# Kernel.sigil_c/2 and Inspect.Opts.
# https://hexdocs.pm/elixir/1.19.5/String.html
# https://hexdocs.pm/elixir/1.19.5/Kernel.SpecialForms.html#%3C%3C%3E%3E/1
# https://hexdocs.pm/elixir/1.19.5/Inspect.Opts.html
#
# Elixir strings are UTF-8 binaries by convention; not every binary is text.
# Unicode gives code points integer values. UTF-8 encodes each in 1–4 bytes:
# variable-width encoding means one code point need not be one byte.
# A grapheme is a user-facing unit that can contain multiple code points.
# The supported domain of counts/1 is valid UTF-8; it returns {bytes,
# codepoints, graphemes}. String.graphemes/1 returns grapheme binaries.

IO.puts("Baseline: {bytes, codepoints, graphemes}")
IO.inspect(Lesson028.counts("cat"), label: "ASCII cat") # {3, 3, 3}
precomposed = "é"
IO.inspect(Lesson028.counts(precomposed), label: "precomposed accent") # {2, 1, 1}

IO.puts("Changed: combining sequence and empty text")
# Keep this explicit escape: U+0065 followed by U+0301, not U+00E9.
# \u0301 inserts the Unicode code point named by these hexadecimal digits.
combining = "e\u0301"
IO.inspect(Lesson028.counts(combining), label: "combining e + acute") # {3, 2, 1}
IO.inspect(String.codepoints(combining), label: "one binary per codepoint")
IO.inspect(String.graphemes(combining), label: "one binary per grapheme")
IO.inspect(Lesson028.counts(""), label: "empty") # {0, 0, 0}

IO.puts("Representation: codepoint integers versus UTF-8 bytes")
# <<integer, ...>> constructs a binary using default 8-bit integer segments.
# All byte literals here are within 0..255. This does NOT encode the given
# integers as Unicode code points; these are already the encoded bytes.
IO.inspect(precomposed == <<195, 169>>, label: "precomposed equals its UTF-8 bytes")
IO.inspect(combining == <<101, 204, 129>>, label: "combining equals its UTF-8 bytes")
IO.inspect(precomposed, binaries: :as_binaries, label: "precomposed bytes")
# String.to_charlist returns a list of Unicode codepoint INTEGERS.
# ~c"..." constructs that same kind of list, not a binary or UTF-8 byte list.
# charlists: :as_lists is a keyword display option: show list elements rather
# than inferred ~c notation. It changes printing only, not the stored value.
IO.inspect(String.to_charlist("cat"), charlists: :as_lists, label: "cat codepoints")
IO.inspect(String.to_charlist(precomposed), charlists: :as_lists, label: "precomposed codepoints")
IO.inspect(~c"é", charlists: :as_lists, label: "same list via ~c")
IO.inspect(String.to_charlist(combining), charlists: :as_lists, label: "combining codepoints")
# [99, 97, 116]; [233]; [233]; [101, 769]. Charlists are useful when an API
# (notably some Erlang APIs) requires them; normal Elixir text uses binaries.

IO.puts("Counterexample: a binary that is not valid UTF-8 text")
invalid = <<255>>
IO.inspect(byte_size(invalid), label: "binary byte size") # 1
IO.inspect(String.valid?(invalid), label: "valid UTF-8?") # false
# String.valid? checks a binary and returns a boolean; it is not an automatic
# precheck inside every String function. We do not count this binary as text.
# This lesson compares representations, without choosing a normalization policy
# or implementing Unicode segmentation algorithms.
