# Run from lab/: MIX_BUILD_PATH=../../runs/mix-build mix run examples/047-one-frame.exs
# binaries: :as_binaries keeps even printable bytes visible as integer bytes.
IO.puts("Baseline: one frame and exact untouched remainder")
IO.inspect(Lesson047.take_frame(<<3, "cat", 1, "x">>), binaries: :as_binaries)
# {:ok, <<99, 97, 116>>, <<1, 120>>}; the second frame is NOT decoded.

IO.puts("Changed: complete empty payload")
IO.inspect(Lesson047.take_frame(<<0>>), binaries: :as_binaries)

IO.puts("Changed: incomplete body and missing header")
IO.inspect(Lesson047.take_frame(<<3, "ca">>))
IO.inspect(Lesson047.take_frame(<<>>))

IO.puts("Changed: arbitrary payload byte 255")
IO.inspect(Lesson047.take_frame(<<1, 255>>), binaries: :as_binaries)
# The header 1 counts one payload byte; 255 here is data, not a text error.
# byte_size/1 counts bytes for binaries, not characters or graphemes.
IO.inspect(byte_size(<<255>>), label: "payload bytes")
