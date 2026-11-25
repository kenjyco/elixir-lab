original = %{"drink" => "tea"}
replacement = Map.put(original, "drink", "coffee")

IO.inspect(Map.fetch(original, "drink"))
IO.inspect(Map.fetch(replacement, "drink"))
IO.inspect(map_size(original))
IO.inspect(map_size(replacement))

# Start again from the original map.
inserted = Map.put(original, "size", 2)

IO.inspect(Map.fetch(original, "size"))
IO.inspect(Map.fetch(inserted, "size"))
IO.inspect(map_size(original))
IO.inspect(map_size(inserted))

empty = %{}
one_entry = Map.put(empty, "size", 2)

IO.inspect(Map.fetch(empty, "size"))
IO.inspect(Map.fetch(one_entry, "size"))
IO.inspect(map_size(empty))
IO.inspect(map_size(one_entry))

# Keep the earlier map across the rebinding.
saved = original
original = Map.put(original, "drink", "coffee")

IO.inspect(Map.fetch(saved, "drink"))
IO.inspect(Map.fetch(original, "drink"))
IO.inspect(map_size(saved))
IO.inspect(map_size(original))
