defmodule ElixirLab.IncrementalFrameDecoderTest do
  use ExUnit.Case

  alias ElixirLab.IncrementalFrameDecoder

  test "exact baseline, immutable state and no repeated emission on empty feed" do
    initial = IncrementalFrameDecoder.new()
    assert initial == %{pending: <<>>, packet_size: 0}
    assert {:ok, [], first} = checked_feed(initial, <<3, "c">>)
    assert first == %{pending: <<3, "c">>, packet_size: 0}
    assert IncrementalFrameDecoder.finish(first) == {:incomplete, <<3, "c">>, 4}
    assert {:ok, [], ^first} = checked_feed(first, <<>>)
    assert {:ok, ["cat", ""], last} = checked_feed(first, <<"at", 0>>)
    assert last == initial
    assert IncrementalFrameDecoder.finish(last) == :ok
    assert {:ok, [], ^last} = checked_feed(last, <<>>)
    assert first.pending == <<3, "c">>
  end

  test "every single split including empty endpoints and interspersed empty chunks" do
    Enum.each(
      [<<>>, <<0>>, <<3, "cat", 0>>, <<1, "A", 0, 1, "B", 1, "A">>, <<2, 255, 128, 0, 0>>],
      fn input ->
        assert {:ok, expected, <<>>} = ElixirLab.FrameBatchDecoder.decode(input)

        Enum.each(0..byte_size(input), fn split ->
          <<left::binary-size(split), right::binary>> = input
          assert {^expected, state} = run_chunks([<<>>, left, <<>>, right, <<>>])
          assert state.pending == <<>>
          assert IncrementalFrameDecoder.finish(state) == :ok
        end)
      end
    )
  end

  test "byte-by-byte and multiple frames per chunk emit each occurrence once" do
    input = <<0, 1, "A", 1, "A", 0, 2, 255, 128>>
    {:ok, expected, <<>>} = ElixirLab.FrameBatchDecoder.decode(input)
    # Erlang binary.bin_to_list/1 returns integer bytes, without text decoding.
    bytes = Enum.map(:binary.bin_to_list(input), fn byte -> <<byte>> end)
    assert {^expected, state} = run_chunks(bytes)
    assert IncrementalFrameDecoder.finish(state) == :ok
    assert {^expected, ^state} = run_chunks([input])
    assert {[], ^state} = run_chunks([])
  end

  test "complete frame plus incomplete next retains only the latter at EOF" do
    assert {:ok, ["A", ""], state} = checked_feed(IncrementalFrameDecoder.new(), <<1, "A", 0, 3, "ca">>)
    assert state.pending == <<3, "ca">>
    assert IncrementalFrameDecoder.finish(state) == {:incomplete, <<3, "ca">>, 4}
    assert IncrementalFrameDecoder.finish(state) == {:incomplete, <<3, "ca">>, 4}
    assert {:ok, ["cat"], done} = checked_feed(state, <<"t">>)
    assert IncrementalFrameDecoder.finish(done) == :ok
    assert IncrementalFrameDecoder.finish(IncrementalFrameDecoder.new()) == :ok
  end

  test "maximum incomplete type-1 frame has 255 logical bytes and detached backing" do
    payload = :binary.copy(<<255>>, 255)
    prefix = <<255, payload::binary>>
    partial = <<255, binary_part(payload, 0, 254)::binary>>
    assert {:ok, emitted, state} = checked_feed(IncrementalFrameDecoder.new(255), prefix <> partial)
    assert emitted == [payload]
    assert state.pending == partial
    assert byte_size(state.pending) == 255
    # This OTP diagnostic counts the backing binary, not just the visible slice.
    assert :binary.referenced_byte_size(state.pending) == 255
    assert {:ok, [^payload], done} = checked_feed(state, <<255>>)
    assert IncrementalFrameDecoder.finish(done) == :ok
  end

  test "body-limit rejection is separate from incomplete state and preserves prefix" do
    Enum.each([<<2>>, <<2, "B">>, <<2, "BC", 0>>], fn rejected ->
      assert {:error, :invalid, ["A", ""], ^rejected} =
               checked_feed(IncrementalFrameDecoder.new(1), <<1, "A", 0>> <> rejected)
    end)

    assert {:ok, [], state} = checked_feed(IncrementalFrameDecoder.new(1), <<1>>)
    assert {:error, :invalid, ["A"], <<2>>} = checked_feed(state, <<"A", 2>>)
    assert {:ok, ["A", ""], done} = checked_feed(IncrementalFrameDecoder.new(1), <<1, "A", 0>>)
    assert done.packet_size == 1
    assert IncrementalFrameDecoder.finish(done) == :ok
  end

  test "invalid caller policies are not encoded-input rejection" do
    Enum.each([-1, 256, 1.0, :unlimited, []], fn limit ->
      assert_raise FunctionClauseError, fn -> IncrementalFrameDecoder.new(limit) end
      forged = %{pending: <<>>, packet_size: limit}
      assert_raise FunctionClauseError, fn -> IncrementalFrameDecoder.feed(forged, <<>>) end
      assert_raise FunctionClauseError, fn -> IncrementalFrameDecoder.finish(forged) end
    end)

    assert_raise FunctionClauseError, fn -> IncrementalFrameDecoder.feed(IncrementalFrameDecoder.new(), [0]) end
  end

  test "forged complete or policy-rejected pending is never called incomplete" do
    Enum.each([{<<0>>, 0}, {<<1, "A", 2>>, 0}, {<<2>>, 1}], fn {pending, limit} ->
      forged = %{pending: pending, packet_size: limit}
      assert_raise ArgumentError, fn -> IncrementalFrameDecoder.feed(forged, <<>>) end
      assert_raise ArgumentError, fn -> IncrementalFrameDecoder.finish(forged) end
    end)
  end

  defp run_chunks(chunks) do
    Enum.reduce(chunks, {[], IncrementalFrameDecoder.new()}, fn chunk, {seen, state} ->
      {:ok, emitted, next} = checked_feed(state, chunk)
      {seen ++ emitted, next}
    end)
  end

  # Independent byte-level conservation, not just comparison with the batch
  # adapter. Re-encoding every emitted header catches loss of empty frames.
  defp checked_feed(state, chunk) do
    result = IncrementalFrameDecoder.feed(state, chunk)

    {payloads, suffix} =
      case result do
        {:ok, payloads, next} ->
          assert next == %{pending: next.pending, packet_size: state.packet_size}
          assert next.packet_size == state.packet_size
          assert byte_size(next.pending) <= 255

          if next.pending != <<>> do
            assert {:more, total} =
                     :erlang.decode_packet(1, next.pending, packet_size: next.packet_size)

            assert byte_size(next.pending) < total
          end

          {payloads, next.pending}

        {:error, reason, payloads, rejected} ->
          assert :erlang.decode_packet(1, rejected, packet_size: state.packet_size) ==
                   {:error, reason}

          {payloads, rejected}
      end

    encoded =
      Enum.reduce(payloads, <<>>, fn payload, acc ->
        acc <> <<byte_size(payload), payload::binary>>
      end)

    assert state.pending <> chunk == encoded <> suffix
    consumed = Enum.reduce(payloads, 0, fn payload, sum -> sum + 1 + byte_size(payload) end)
    assert byte_size(state.pending) + byte_size(chunk) == consumed + byte_size(suffix)
    result
  end
end
