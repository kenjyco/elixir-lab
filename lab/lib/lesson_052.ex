defmodule ElixirLab.FrameFileConsumer do
  # Fixed lesson API: full(path, positive_chunk_size) consumes to EOF;
  # first_two(path, positive_chunk_size) accepts exactly the first two payloads
  # if available. Both use ElixirLab.IncrementalFrameDecoder's default type-1 policy (all byte lengths).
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
      |> Enum.reduce({ElixirLab.IncrementalFrameDecoder.new(), summary()}, fn chunk, {state, summary} ->
        {:ok, payloads, next} = ElixirLab.IncrementalFrameDecoder.feed(state, chunk)
        counted = consumed(summary, chunk)
        {next, Enum.reduce(payloads, counted, &accept/2)}
      end)

    eof(state, summary)
  end

  # Both halt and exhaustion return the last accumulator. Tag an early stop so
  # only exhaustion reaches EOF handling. The feed already consumed the whole
  # delivered chunk before the reducer chose which payloads to accept.
  def first_two(path, chunk_size) when is_integer(chunk_size) and chunk_size > 0 do
    result =
      path
      |> File.stream!(chunk_size, [])
      |> Enum.reduce_while({ElixirLab.IncrementalFrameDecoder.new(), summary()}, fn chunk, {state, summary} ->
        {:ok, payloads, next} = ElixirLab.IncrementalFrameDecoder.feed(state, chunk)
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
    {:eof, summary, state.pending, ElixirLab.IncrementalFrameDecoder.finish(state)}
  end

  # File.Stream's resource cleanup closes on exhaustion, early halt, or an
  # exception after opening (not a guarantee for abrupt process termination).
  # Local raw streams use read-ahead: stopping callbacks doesn't bound exact
  # physical reads or promise an OS cursor stopped at the second frame.
end
