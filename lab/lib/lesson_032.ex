defmodule Lesson032 do
  # File.stream!(path, line_or_bytes, modes) returns a lazy File.Stream.
  # This is the installed Elixir 1.19.5 argument order, not the older order.
  # A positive byte count emits binaries of at most that size, preserving
  # bytes with modes []; the final chunk may be short, and empty emits none.
  # File.Stream implements Enumerable: that is why ordinary Enum functions
  # can consume it. Construction does not open the file; enumeration does,
  # and an open failure raises File.Error while consuming. Later read errors
  # also interrupt enumeration; they need not have the same exception class.
  # https://hexdocs.pm/elixir/1.19.5/File.html#stream!/3

  # Input: a readable path and positive integer chunk size. Output: total
  # bytes as an integer. Enum.reduce(enumerable, initial, callback) traverses
  # to completion, passing each chunk and current total to the callback.
  # Only the scalar total survives each step; we never collect all chunks.
  def byte_total(path, chunk_size) when is_integer(chunk_size) and chunk_size > 0 do
    path
    |> File.stream!(chunk_size, [])
    |> Enum.reduce(0, fn chunk, total -> total + byte_size(chunk) end)
  end

  # Each enumeration opens the file anew (not a cached result or shared cursor).
  # In the installed File.Stream Enumerable implementation, Stream.resource
  # uses :file.close/1 as cleanup: it closes after normal completion, early
  # halt (such as take), or an exception after opening. This is NOT a promise
  # about abrupt process termination.
  # https://hexdocs.pm/elixir/1.19.5/Stream.html#resource/3
  # https://github.com/elixir-lang/elixir/blob/v1.19.5/lib/elixir/lib/file/stream.ex
  #
  # Prefer File.read for tiny inputs needed all at once. Streaming earns its
  # place when only a prefix or a running summary is needed. Raw streams may
  # read ahead: take bounds EXPOSED elements, not exact OS reads. Nor does it
  # bound a downstream accumulator that retains input. Fixed byte chunks bound
  # each emitted binary; :line mode can buffer an arbitrarily long line and
  # normalizes CRLF to LF, so choose byte mode for exact binary preservation.
end
