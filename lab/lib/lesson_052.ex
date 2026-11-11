defmodule Lesson052 do
  # Fixed lesson API: full(path, positive_chunk_size) consumes to EOF;
  # first_two(path, positive_chunk_size) accepts exactly the first two payloads
  # if available. Both use Lesson051's default type-1 policy (all byte lengths).
  # No configurable parser policy or resumable file cursor is offered.
  #
  # Full/exhausted result: {:eof, summary, exact_residual, finish_result}.
  # finish_result is :ok or {:incomplete, residual, total_frame_size}.
  # Partial result: {:partial, summary, discarded}, deliberately NO finish.
  # discarded = %{messages: count, payload_bytes: count, residual: binary}:
  # extra complete messages decoded in the final consumed chunk are counted
  # but not retained; its incomplete residual is returned only as evidence,
  # NOT as resumable state. Later chunks are not enumerated or accounted for.
  # Even if that chunk contains the whole file, reaching two means :partial.
  # Fewer than two at EOF returns :eof, including incomplete/empty files.
  def full(path, chunk_size) when is_integer(chunk_size) and chunk_size > 0 do
    {state, summary} =
      path
      |> File.stream!(chunk_size, [])
      |> Enum.reduce({Lesson051.new(), summary()}, fn chunk, {state, summary} ->
        {:ok, payloads, next} = Lesson051.feed(state, chunk)
        counted = consumed(summary, chunk)
        {next, Enum.reduce(payloads, counted, &accept/2)}
      end)

    eof(state, summary)
  end

  # Enum.reduce_while(enumerable, initial_acc, callback) calls the callback
  # with each element and accumulator. {:cont, acc} requests the next element;
  # {:halt, acc} stops enumeration and returns acc. Exhaustion returns the last
  # accumulator too, so we tag the halted result separately from running state.
  # A source chunk is NOT a frame: one frame can span chunks, or one chunk
  # can complete many frames. Halting cannot undo decoding that entire chunk.
  def first_two(path, chunk_size) when is_integer(chunk_size) and chunk_size > 0 do
    result =
      path
      |> File.stream!(chunk_size, [])
      |> Enum.reduce_while({Lesson051.new(), summary()}, fn chunk, {state, summary} ->
        {:ok, payloads, next} = Lesson051.feed(state, chunk)
        counted = consumed(summary, chunk)
        discarded = %{messages: 0, payload_bytes: 0, residual: next.pending}

        {accepted, discarded} =
          Enum.reduce(payloads, {counted, discarded}, fn payload, {accepted, discarded} ->
            if accepted.messages < 2 do
              {accept(payload, accepted), discarded}
            else
              {accepted, accept(payload, discarded)}
            end
          end)

        if accepted.messages == 2 do
          {:halt, {:partial, accepted, discarded}}
        else
          {:cont, {next, accepted}}
        end
      end)

    case result do
      {:partial, _, _} = partial -> partial
      {state, summary} -> eof(state, summary)
    end
  end

  defp summary do
    %{messages: 0, payload_bytes: 0, consumed_chunks: 0, input_bytes: 0}
  end

  # Called INSIDE each actual source reduction callback, never inferred from
  # file size or requested chunk size. These are logical chunks/bytes delivered
  # to the decoder, not exact OS read counts or a physical file-position claim.
  # %{map | key: value} returns a map with existing keys updated; all other
  # fields remain. A missing key raises KeyError; the input is immutable.
  defp consumed(summary, chunk) do
    %{
      summary
      | consumed_chunks: summary.consumed_chunks + 1,
        input_bytes: summary.input_bytes + byte_size(chunk)
    }
  end

  defp accept(payload, summary) do
    %{
      summary
      | messages: summary.messages + 1,
        payload_bytes: summary.payload_bytes + byte_size(payload)
    }
  end

  defp eof(state, summary) do
    {:eof, summary, state.pending, Lesson051.finish(state)}
  end

  # Elixir 1.19.5 File.stream!(path, byte_count, []) preserves arbitrary binary
  # bytes, unlike :line mode which normalizes CRLF and can buffer a long line.
  # Construction is lazy; these functions enumerate immediately. Missing-file
  # open raises File.Error during enumeration; read errors propagate as well.
  # File.Stream's resource cleanup closes on exhaustion, early halt, or an
  # exception after opening (not a guarantee for abrupt process termination).
  # Local raw streams use read-ahead: stopping callbacks doesn't bound exact
  # physical reads or promise an OS cursor stopped at the second frame.
  #
  # Memory: fixed chunks bound exposed input, with additional file buffering.
  # Lesson051 retains only a detached incomplete suffix <=255 logical bytes.
  # Each feed may concatenate/copy pending <> chunk and temporarily produce a
  # list of ALL frames completed by that chunk (including those discarded).
  # Those lists/payloads and concatenation backing binaries cost per-chunk
  # memory; they are not historical accumulation or a zero-copy guarantee.
  # Only scalar counts survive downstream plus decoder pending; on return,
  # only the exact residual (<=255 bytes) and counts survive. Early discard
  # is bounded by the last chunk plus old pending, but is intentionally lossy.
  # Small fixtures prove behavior, not throughput or a universal memory bound.
  # Prefer File.read + batch decoding for tiny inputs needed all at once;
  # streaming earns its place for a running summary or a deliberately partial
  # consumer. No custom collection, processes, or streaming framework needed.
  # https://hexdocs.pm/elixir/1.19.5/File.html#stream!/3
  # https://hexdocs.pm/elixir/1.19.5/Enum.html#reduce_while/3
  # https://hexdocs.pm/elixir/1.19.5/Stream.html#resource/3
  # https://github.com/elixir-lang/elixir/blob/v1.19.5/lib/elixir/lib/file/stream.ex
end
