defmodule Lesson051 do
  # Pure, immutable state machine for CONTIGUOUS, ORDERED type-1 bytes.
  # OTP supplies framing via Lesson050; this adapter supplies chunk retention.
  # new/0 or new/1 -> %{pending: <<>>, packet_size: limit}, limit in 0..255.
  # 0 means unlimited body size; type 1 still limits each body to 255 bytes.
  # feed(state, binary_chunk) -> {:ok, payloads, new_state}, or
  #   {:error, reason, payloads, rejected_suffix} with NO resumable new state.
  # Payloads are only those completed by this feed, in wire order (duplicates
  # and empty payloads included). Never feed the same chunk twice. On error,
  # preserve the emitted prefix and rejected encoded suffix separately; the
  # latter may include later frames and is NOT a valid incomplete state.
  # finish(state) -> :ok, or {:incomplete, pending, total_frame_size} at EOF.
  # finish neither emits again nor mutates/closes state. Its hint includes the
  # header, not just missing bytes; an incomplete EOF is not silently accepted.
  # Bad policy/argument shapes raise FunctionClauseError, not packet errors.
  # A manually forged nonempty pending value must be incomplete under its own
  # policy; complete or rejected pending raises ArgumentError, even at finish.
  def new(packet_size \\ 0)
      when is_integer(packet_size) and packet_size >= 0 and packet_size <= 255 do
    %{pending: <<>>, packet_size: packet_size}
  end

  def feed(%{pending: pending, packet_size: limit}, chunk)
      when is_binary(pending) and is_binary(chunk) do
    validate!(pending, limit)

    # <> concatenates binaries, not text. No completed bytes/history are put
    # into returned state. Reuse the batch collector rather than another parser.
    case Lesson050.decode(pending <> chunk, limit) do
      {:ok, payloads, <<>>} ->
        {:ok, payloads, new(limit)}

      {:incomplete, payloads, suffix, _total} ->
        {:ok, payloads, %{pending: :binary.copy(suffix), packet_size: limit}}

      {:error, reason, payloads, rejected} ->
        {:error, reason, payloads, rejected}
    end
  end

  def finish(%{pending: pending, packet_size: limit}) when is_binary(pending) do
    case validate!(pending, limit) do
      :empty -> :ok
      {:more, total} -> {:incomplete, pending, total}
    end
  end

  defp validate!(pending, limit) do
    # Validate policy separately, including when pending is empty. This avoids
    # treating invalid caller policy as malformed encoded input (:invalid).
    new(limit)

    case pending do
      <<>> ->
        :empty

      _ ->
        case :erlang.decode_packet(1, pending, packet_size: limit) do
          {:more, total} -> {:more, total}
          _ -> raise ArgumentError, "pending must be an incomplete suffix under its policy"
        end
    end
  end

  # Per successful feed: old pending <> chunk = re-encoded emitted frames <>
  # new pending. Count ONE header per payload, even a zero-length one.
  # A nonempty incomplete type-1 frame has at most 255 logical pending bytes:
  # header + at most 254 of its 255 body bytes. A lower nonzero limit L bounds
  # pending at L. No full history is accumulated, but this is NOT a universal
  # physical-memory bound or a zero-copy claim.
  # Concatenation may allocate/copy pending + chunk on each feed; byte-at-a-time
  # arrival can repeatedly copy the growing prefix (quadratic in frame size,
  # here capped by type 1). Collection/reversal also costs per emitted frame.
  # :binary.copy/1 always makes a new binary: copying ONLY the retained suffix
  # detaches that state from potentially large subbinary backing storage. It
  # costs up to 255 extra bytes copied per feed; it does not bound transient
  # input/concatenation, per-feed payload lists, rejected suffixes or downstream
  # retention. Emitted payloads/errors may reference larger backing binaries;
  # a caller retaining outputs or old states owns that additional retention.
  # Prefer OTP framing; this ordinary map is enough for ordered chunk arrival.
  # No processes, out-of-order repair, custom structure or framework is needed.
  # Installed contracts: OTP 28.3.2 decode_packet/3, binary:copy/1 and Elixir
  # 1.19.5 Kernel.<>/2. copy/1 is copy/2 with default count 1.
  # https://www.erlang.org/docs/28/apps/erts/erlang.html#decode_packet/3
  # https://www.erlang.org/docs/28/apps/stdlib/binary.html#copy/1
  # https://hexdocs.pm/elixir/1.19.5/Kernel.html#%3C%3E/2
end
