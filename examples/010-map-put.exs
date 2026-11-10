# Run: elixir examples/010-map-put.exs
# Installed contracts (Elixir 1.19.5):
# https://hexdocs.pm/elixir/1.19.5/Map.html#put/3
# https://hexdocs.pm/elixir/1.19.5/Map.html#fetch/2
#
# Map.put/3 takes a map, a key and a value, and returns a map with that
# value under the key. It replaces an existing entry or inserts a missing
# one. The input map is immutable: retain the returned map to use the change.
# Map.fetch/2 takes a map and key and returns {:ok, value} if present,
# or :error if absent. map_size/1 returns the number of entries in a map.

# Baseline: replacement, retained under a NEW name before any rebinding.
original = %{"drink" => "tea"}
replacement = Map.put(original, "drink", "coffee")

# Outputs: {:ok, "tea"}, {:ok, "coffee"}, 1, 1.
IO.inspect(Map.fetch(original, "drink"))
IO.inspect(Map.fetch(replacement, "drink"))
IO.inspect(map_size(original))
IO.inspect(map_size(replacement))

# Changed input: insert a previously absent key into the original map.
inserted = Map.put(original, "size", 2)

# Outputs: :error, {:ok, 2}, 1, 2. Insertion adds an entry; replacement did not.
IO.inspect(Map.fetch(original, "size"))
IO.inspect(Map.fetch(inserted, "size"))
IO.inspect(map_size(original))
IO.inspect(map_size(inserted))

# Changed input: insertion also works when the source has no entries.
empty = %{}
one_entry = Map.put(empty, "size", 2)

# Outputs: :error, {:ok, 2}, 0, 1. The empty source stays empty.
IO.inspect(Map.fetch(empty, "size"))
IO.inspect(Map.fetch(one_entry, "size"))
IO.inspect(map_size(empty))
IO.inspect(map_size(one_entry))

# Rebinding instead of a new name: save the earlier map, then bind original
# to the returned map. Later uses of original see coffee, but saved sees tea.
# Rebinding a name does not mutate the value retained by another binding.
saved = original
original = Map.put(original, "drink", "coffee")

# Outputs: {:ok, "tea"}, {:ok, "coffee"}, 1, 1.
IO.inspect(Map.fetch(saved, "drink"))
IO.inspect(Map.fetch(original, "drink"))
IO.inspect(map_size(saved))
IO.inspect(map_size(original))

# Choose Map.put for a keyed insertion or replacement while keeping before
# and after values available without a custom store. It returns a map, not
# a success/missing tag: it inserts even if the key was absent. If absence
# must be distinguished first, Map.fetch supplies that evidence; choosing
# behavior from its result belongs to a later lesson.
