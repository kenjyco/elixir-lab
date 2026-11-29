defmodule ElixirLab.IncrementalFrameDecoder do
  # Feed contiguous type-1 input in order. State holds the unfinished bytes
  # in pending and a packet_size policy from 0 to 255. The default 0 accepts
  # every body length the one-byte header can represent.
  def new(packet_size \\ 0)
      when is_integer(packet_size) and packet_size >= 0 and packet_size <= 255 do
    %{pending: <<>>, packet_size: packet_size}
  end

  # Supply each input position once, even when separate chunks have equal bytes.
  # On success, {:ok, payloads, next} carries resumable state. On rejection,
  # {:error, reason, payloads, rejected_suffix} keeps the remaining encoded
  # bytes separate. In both cases, payloads lists only frames completed by
  # this feed, in wire order, including empty and repeated payloads.
  def feed(%{pending: pending, packet_size: limit}, chunk)
      when is_binary(pending) and is_binary(chunk) do
    validate!(pending, limit)

    # Copy the unfinished suffix so pending alone cannot keep the input’s backing binary alive.
    # Its logical size is at most 255 bytes, or at most limit for a positive policy.
    case ElixirLab.FrameBatchDecoder.decode(pending <> chunk, limit) do
      {:ok, payloads, <<>>} ->
        {:ok, payloads, new(limit)}

      {:incomplete, payloads, suffix, _total} ->
        {:ok, payloads, %{pending: :binary.copy(suffix), packet_size: limit}}

      {:error, reason, payloads, rejected} ->
        {:error, reason, payloads, rejected}
    end
  end

  # Query the state at EOF without changing it. Return :ok or
  # {:incomplete, pending, total}, where total includes the header.
  def finish(%{pending: pending, packet_size: limit}) when is_binary(pending) do
    case validate!(pending, limit) do
      :empty -> :ok
      {:more, total} -> {:incomplete, pending, total}
    end
  end

  # Unsupported arguments or policy raise FunctionClauseError. A forged binary
  # pending value that decodes as complete or rejected raises ArgumentError.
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
end
