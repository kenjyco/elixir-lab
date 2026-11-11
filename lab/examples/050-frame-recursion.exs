# Run from lab/: MIX_BUILD_PATH=../../runs/mix-build mix run examples/050-frame-recursion.exs
# All binaries display as bytes, not inferred text. Each row shows the input,
# body limit and result. See Lesson050 for the parser versus batch policy.
Enum.each(
  [
    {"baseline: several frames, including empty payload", <<1, "A", 0, 1, "B">>, 0},
    {"changed: zero frames", <<>>, 0},
    {"changed: one binary payload", <<2, 255, 128>>, 0},
    {"changed: incomplete tail after A", <<1, "A", 2, "B">>, 0},
    {"changed: body limit rejects after A and empty payload", <<1, "A", 0, 2, "B">>, 1}
  ],
  fn {label, input, limit} ->
    IO.puts(label)
    IO.inspect({input, limit, Lesson050.decode(input, limit)}, binaries: :as_binaries)
  end
)

# Baseline rest sizes: 5 -> 3 -> 2 -> 0, consuming 2 + 1 + 2 bytes.
# The middle payload has zero bytes, yet its header consumes one byte.
# Incomplete: 4 input bytes = 2 consumed + 2 retained (<<2, 66>>).
# Rejected: 5 input bytes = 3 consumed + 2 retained; :invalid is distinct
# from incomplete even though the rejected body's bytes are also missing.
