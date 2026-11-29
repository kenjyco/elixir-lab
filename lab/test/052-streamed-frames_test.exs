defmodule ElixirLab.FrameFileConsumerTest do
  use ExUnit.Case

  test "fixtures have exact bytes, including binary and incomplete suffix" do
    assert File.read!(fixture("baseline.bin")) == <<1, "A", 0, 1, "B">>
    assert File.read!(fixture("truncated.bin")) == <<1, "A", 0, 1>>
    assert File.read!(fixture("empty.bin")) == <<>>
    assert File.read!(fixture("one.bin")) == <<1, 255>>
    assert File.read!(fixture("one-incomplete.bin")) == <<0, 2, 255>>
    assert File.read!(fixture("binary.bin")) == <<4, 255, 0, 13, 10, 0, 1, 128, 3, 254>>
  end

  test "full baseline has three messages and two payload bytes at every chunk size" do
    Enum.each([{1, 5}, {2, 3}, {4, 2}, {5, 1}], fn {size, chunks} ->
      assert ElixirLab.FrameFileConsumer.full(fixture("baseline.bin"), size) ==
               {:eof, counts(3, 2, chunks, 5), <<>>, :ok}
    end)
  end

  test "truncated EOF is distinct from success with exact residual and total hint" do
    Enum.each([{1, 4}, {2, 2}, {4, 1}, {5, 1}], fn {size, chunks} ->
      assert ElixirLab.FrameFileConsumer.full(fixture("truncated.bin"), size) ==
               {:eof, counts(2, 1, chunks, 4), <<1>>, {:incomplete, <<1>>, 2}}
    end)
  end

  test "full summaries and exact EOF agree with batch, including arbitrary non-UTF8 bytes" do
    # File.read and historical payload lists are only used by this tiny test
    # oracle, never by the lesson's file consumer.
    Enum.each(["baseline.bin", "truncated.bin", "empty.bin", "binary.bin"], fn name ->
      input = File.read!(fixture(name))

      {payloads, residual, finish} =
        case ElixirLab.FrameBatchDecoder.decode(input) do
          {:ok, payloads, rest} -> {payloads, rest, :ok}
          {:incomplete, payloads, rest, total} -> {payloads, rest, {:incomplete, rest, total}}
        end

      bytes = Enum.reduce(payloads, 0, fn payload, total -> total + byte_size(payload) end)

      Enum.each([1, 2, 4, 5, 20], fn size ->
        assert {:eof, summary, ^residual, ^finish} = ElixirLab.FrameFileConsumer.full(fixture(name), size)
        assert summary.messages == length(payloads)
        assert summary.payload_bytes == bytes
        assert summary.input_bytes == byte_size(input)
        assert summary.consumed_chunks == div(byte_size(input) + size - 1, size)
        assert byte_size(input) == summary.messages + bytes + byte_size(residual)
      end)
    end)
  end

  test "exactly two accepted messages, actual callback counts, and chunk-boundary overread" do
    Enum.each(
      [
        {1, 3, 3, 0, 0, <<>>},
        {2, 2, 4, 0, 0, <<1>>},
        {4, 1, 4, 0, 0, <<1>>},
        {5, 1, 5, 1, 1, <<>>}
      ],
      fn {size, chunks, input_bytes, extra_messages, extra_bytes, residual} ->
        assert ElixirLab.FrameFileConsumer.first_two(fixture("baseline.bin"), size) ==
                 {:partial, counts(2, 1, chunks, input_bytes),
                  %{messages: extra_messages, payload_bytes: extra_bytes, residual: residual}}

        # Includes the header for every accepted/discarded empty payload.
        assert input_bytes == 2 + 1 + extra_messages + extra_bytes + byte_size(residual)
      end
    )
  end

  test "partial does not finalize even at physical EOF or with an incomplete suffix" do
    assert ElixirLab.FrameFileConsumer.first_two(fixture("truncated.bin"), 4) ==
             {:partial, counts(2, 1, 1, 4), %{messages: 0, payload_bytes: 0, residual: <<1>>}}

    assert ElixirLab.FrameFileConsumer.first_two(fixture("binary.bin"), 20) ==
             {:partial, counts(2, 4, 1, 10),
              %{messages: 1, payload_bytes: 1, residual: <<3, 254>>}}
  end

  test "empty enumerations invoke no callbacks and fewer than two finalize at EOF" do
    Enum.each([1, 2, 4, 20], fn size ->
      expected = {:eof, counts(0, 0, 0, 0), <<>>, :ok}
      assert ElixirLab.FrameFileConsumer.full(fixture("empty.bin"), size) == expected
      assert ElixirLab.FrameFileConsumer.first_two(fixture("empty.bin"), size) == expected
    end)

    # Fixed tiny fixtures keep the fewer-than-two EOF policy reproducible.
    assert ElixirLab.FrameFileConsumer.first_two(fixture("one-incomplete.bin"), 2) ==
             {:eof, counts(1, 0, 2, 3), <<2, 255>>, {:incomplete, <<2, 255>>, 3}}

    assert ElixirLab.FrameFileConsumer.first_two(fixture("one.bin"), 1) ==
             {:eof, counts(1, 1, 2, 2), <<>>, :ok}
  end

  test "file opening errors remain enumeration failures, not successful empty summaries" do
    path = fixture("missing.bin")
    assert File.read(path) == {:error, :enoent}
    stream = File.stream!(path, 2, [])
    assert Enum.take(stream, 0) == []
    assert_raise File.Error, fn -> ElixirLab.FrameFileConsumer.full(path, 2) end
    assert_raise File.Error, fn -> ElixirLab.FrameFileConsumer.first_two(path, 2) end
  end

  defp counts(messages, payload_bytes, chunks, input_bytes) do
    %{
      messages: messages,
      payload_bytes: payload_bytes,
      consumed_chunks: chunks,
      input_bytes: input_bytes
    }
  end

  defp fixture(name), do: Path.join([__DIR__, "../examples/fixtures/052", name])
end
