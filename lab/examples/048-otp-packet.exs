IO.puts("Baseline: complete, incomplete body, and empty payload")
IO.inspect(ElixirLab.PacketComparison.compare(<<3, "cat">>), binaries: :as_binaries, label: "complete")

IO.inspect(ElixirLab.PacketComparison.compare(<<3, "ca">>),
  binaries: :as_binaries,
  label: "needs 4 total bytes, not 4 more"
)

IO.inspect(ElixirLab.PacketComparison.compare(<<0>>), binaries: :as_binaries, label: "complete empty payload")

IO.puts("Changed: absent header, exact rest, arbitrary bytes, and body limit")
IO.inspect(ElixirLab.PacketComparison.compare(<<>>), binaries: :as_binaries, label: "unknown total without header")

IO.inspect(ElixirLab.PacketComparison.compare(<<3, "cat", 1, "x">>),
  binaries: :as_binaries,
  label: "second frame stays in rest"
)

IO.inspect(ElixirLab.PacketComparison.compare(<<1, 255, 128, 0>>),
  binaries: :as_binaries,
  label: "bytes, not text"
)

# Call OTP directly: the keyword list sets a maximum body size of 2 bytes.
IO.inspect(:erlang.decode_packet(1, <<3, "cat">>, packet_size: 2),
  binaries: :as_binaries,
  label: "rejected body"
)

IO.inspect(:erlang.decode_packet(1, <<3>>, packet_size: 2),
  binaries: :as_binaries,
  label: "header already rejects"
)

IO.inspect(:erlang.decode_packet(1, <<2, "ca">>, packet_size: 2),
  binaries: :as_binaries,
  label: "2-byte body allowed"
)

IO.inspect(:erlang.decode_packet(1, <<3, "cat">>, packet_size: 0),
  binaries: :as_binaries,
  label: "no added limit"
)
