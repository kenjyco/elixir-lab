defmodule Lesson049 do
  # take_two/1 accepts a binary containing one-byte length-prefixed frames.
  # It attempts exactly two frames, not every frame present:
  #   {:ok, [first, second], first_rest, final_rest}
  #   {:incomplete, completed_payloads, remaining_bytes, total_size_hint}
  # first_rest is exposed so this fixed-count lesson can trace the handoff.
  # Incomplete input retains the ENTIRE unfinished frame, including its header;
  # completed_payloads is [] or [first]. No bytes are saved in hidden state.
  # The hint describes the unfinished frame's total size, not bytes missing
  # and not the size of the original two-frame batch. :undefined means that
  # even its header is absent. Nonbinary arguments are outside this contract.
  #
  # Installed contract: OTP 28.3.2, erlang:decode_packet/3 (see Goal 048).
  # https://www.erlang.org/docs/28/apps/erts/erlang.html#decode_packet/3
  # Type 1 strips a one-byte body-length header; [] adds no size limit.
  # Every possible header byte is a valid length, so this configuration has
  # success or incomplete outcomes, not the optional size-policy rejection.
  def take_two(input) when is_binary(input) do
    case :erlang.decode_packet(1, input, []) do
      {:ok, first, first_rest} ->
        # A successful call consumes ONE frame. Only its rest goes onward;
        # passing input again here would decode the first payload twice.
        case :erlang.decode_packet(1, first_rest, []) do
          {:ok, second, final_rest} ->
            {:ok, [first, second], first_rest, final_rest}

          {:more, total} ->
            {:incomplete, [first], first_rest, total}
        end

      {:more, total} ->
        {:incomplete, [], input, total}
    end
  end

  # Consumption is byte_size(before) - byte_size(rest), including the header.
  # An empty payload still consumes one byte: payload emptiness is not lack
  # of progress. The final rest is opaque bytes, even if it starts another
  # complete frame. OTP is the normal framing baseline; this explicit pair
  # teaches remainder ownership without a replacement parser, loop, generic
  # batch interface, or incremental arrival state.
end
