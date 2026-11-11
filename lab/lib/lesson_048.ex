defmodule Lesson048 do
  # compare/1 accepts a binary and returns both unmodified results in a map.
  # This is a comparison, not a decoder wrapper: use OTP directly for framing.
  # :erlang is the Erlang module's atom name; the dot calls its exported
  # decode_packet/3 function (three arguments). Type 1 selects a one-byte
  # unsigned body-length header; [] supplies no options.
  # Installed contract: Erlang/OTP 28.3.2, erlang:decode_packet/3.
  # https://www.erlang.org/docs/28/apps/erts/erlang.html#decode_packet/3
  # The installed erlang.erl documents the contract; the Erlang
  # runtime supplies the implementation.
  def compare(input) when is_binary(input) do
    %{
      otp: :erlang.decode_packet(1, input, []),
      teaching: Lesson047.take_frame(input)
    }
  end

  # {:ok, payload, rest} strips the header and consumes only ONE frame.
  # Both binaries preserve exact bytes, not necessarily UTF-8 text.
  # {:more, total} means incomplete input: total INCLUDES the header, not
  # bytes missing. <<3, "ca">> needs 4 total bytes, only 1 additional byte.
  # {:more, :undefined} on <<>> means no header yet, hence unknown total.
  # No call waits for bytes or retains state.
  #
  # [packet_size: 2] is a keyword option limiting BODY bytes, not total bytes.
  # A declared length 3 returns {:error, :invalid} even on header <<3>> alone;
  # this is rejection, not an incomplete body. Default 0 adds no size limit,
  # but type 1 can still represent only 0..255 body bytes.
  # OTP already supplies these distinctions and limits: it is the normal
  # framing baseline. Goal 047 teaches the layout; this comparison supplies
  # no evidence that a replacement parser is needed.
end
