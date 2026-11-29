defmodule ElixirLab.FileByteTotal do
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
  # File.Stream uses Stream.resource to close the file after exhaustion,
  # an early halt such as take, or an exception during enumeration.
  # Abrupt process termination is outside that cleanup guarantee.
end
