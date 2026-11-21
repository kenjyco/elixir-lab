# Run: elixir examples/009-map-fetch.exs
# Optional reference links (Elixir 1.19.5):
# https://hexdocs.pm/elixir/1.19.5/Map.html#fetch/2
# https://hexdocs.pm/elixir/1.19.5/Map.html#get/3
#
# Baseline: %{} encloses map entries; => associates each key with its value,
# and commas separate entries. "" is an empty string; nil is an atom value.
values = %{"full" => "tea", "empty" => "", "unset" => nil}

# Map.fetch takes a map and a key. A present key returns {:ok, value}:
# braces form a two-element tuple, with atom :ok tagging the stored payload.
# An absent key returns the bare atom :error, not a tuple or an exception.
# These are ordinary values, not automatic error handling or branching.
# Presence and payload are separate: {:ok, nil} reports a present key with
# nil as its payload.
# Outputs: {:ok, "tea"}, {:ok, ""}, {:ok, nil}, :error.
IO.inspect(Map.fetch(values, "full"))
IO.inspect(Map.fetch(values, "empty"))
IO.inspect(Map.fetch(values, "unset"))
IO.inspect(Map.fetch(values, "missing"))

# Changed input: %{} has no entries. The same key "empty" is absent here,
# but present with an empty-string payload in values. An empty map is not
# an empty string, and an empty payload is not a missing key.
# Outputs: :error, {:ok, ""}.
IO.inspect(Map.fetch(%{}, "empty"))
IO.inspect(Map.fetch(values, "empty"))

# Map.get with a default returns the stored value, or its third argument only if absent.
# Using "" as the default erases the distinction just preserved by fetch:
# both a present empty string and an absent key return "". Outputs: "", "".
IO.inspect(Map.get(values, "empty", ""))
IO.inspect(Map.get(%{}, "empty", ""))

# The two-argument call uses nil as its default, so a stored nil and absence also agree.
# Outputs: nil, nil. Choose get when a shared fallback is acceptable;
# choose fetch when presence must remain distinct from any stored payload.
# Fetch reports presence only; it does not validate the payload or choose
# what to do next. Handling these results is left to a later lesson.
IO.inspect(Map.get(values, "unset"))
IO.inspect(Map.get(values, "missing"))
