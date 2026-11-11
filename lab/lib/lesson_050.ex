defmodule Lesson050 do
  # decode/1 and decode/2 accept a binary of type-1 frames and an optional
  # packet body limit in 0..255 (default 0). Results are:
  #   {:ok, payloads, <<>>}
  #   {:incomplete, payloads, exact_remaining_bytes, total_size_hint}
  #   {:error, reason, payloads, exact_remaining_bytes}
  # Payloads are in wire order, including duplicates and empty binaries.
  # Incomplete/error results retain the entire undecoded suffix, header and
  # any later bytes included. No partial results or bytes are hidden or lost.
  # Invalid caller input/limits have no matching clause (FunctionClauseError),
  # not a decoder error. The deliberately narrow limit domain suits type 1.
  #
  # Installed contracts: OTP 28.3.2 erlang:decode_packet/3 and Elixir 1.19.5
  # Enum.reverse/1, which returns a reversed list without mutating its input.
  # https://www.erlang.org/docs/28/apps/erts/erlang.html#decode_packet/3
  # https://hexdocs.pm/elixir/1.19.5/Enum.html#reverse/1
  # OTP type 1 strips a one-byte body-length header and returns one payload
  # plus rest, {:more, total}, or {:error, reason}. A more hint is the total
  # unfinished frame size, NOT bytes missing. packet_size limits BODY bytes;
  # 0 means unlimited, not "empty bodies only" (type 1 still caps at 255).
  # The double backslash supplies default 0, defining decode/1 and decode/2.
  def decode(input, packet_size \\ 0)
      when is_binary(input) and is_integer(packet_size) and packet_size >= 0 and
             packet_size <= 255 do
    collect(input, packet_size, [])
  end

  # Our batch policy treats no remaining bytes as success, including initial
  # empty input. OTP alone would report {:more, :undefined} for empty input.
  defp collect(<<>>, _packet_size, reversed) do
    {:ok, Enum.reverse(reversed), <<>>}
  end

  defp collect(remaining, packet_size, reversed) do
    case :erlang.decode_packet(1, remaining, packet_size: packet_size) do
      {:ok, payload, rest} ->
        # Strict progress: byte_size(rest) = byte_size(remaining) - 1 -
        # byte_size(payload). Even an empty payload consumes its header.
        # Prepend is reversed wire order; the tail call has no pending work.
        collect(rest, packet_size, [payload | reversed])

      {:more, total} ->
        {:incomplete, Enum.reverse(reversed), remaining, total}

      {:error, reason} ->
        {:error, reason, Enum.reverse(reversed), remaining}
    end
  end

  # Each terminal path reverses once; successful steps do not append/reverse.
  # Remaining bytes strictly decrease until empty, incomplete, or rejected.
  # OTP remains the parser; this recursion supplies batch stopping/order and
  # retention policy. A size rejection stops immediately, never retries.
  # Prefer the standard decoder for framing, not a replacement parser. Custom
  # control flow here is justified by collecting a variable number of frames;
  # it is not an incremental arrival API or a generalized decoder framework.
end
