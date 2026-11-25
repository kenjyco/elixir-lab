values = %{"full" => "tea", "empty" => "", "unset" => nil}

IO.inspect(Map.fetch(values, "full"))
IO.inspect(Map.fetch(values, "empty"))
IO.inspect(Map.fetch(values, "unset"))
IO.inspect(Map.fetch(values, "missing"))

# Hold the key constant while changing the map.
IO.inspect(Map.fetch(%{}, "empty"))
IO.inspect(Map.fetch(values, "empty"))

# Use a fallback that could itself be stored.
IO.inspect(Map.get(values, "empty", ""))
IO.inspect(Map.get(%{}, "empty", ""))

IO.inspect(Map.get(values, "unset"))
IO.inspect(Map.get(values, "missing"))
