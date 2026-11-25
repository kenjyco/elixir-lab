order = %{"drink" => "tea", "size" => 2}

IO.inspect(map_size(order))
IO.inspect(Map.get(order, "drink"))
IO.inspect(Map.get(order, "drink", :missing))
IO.inspect(Map.get(order, "topping", :missing))

# Require only the entry named in the pattern.
%{"size" => size} = order
IO.inspect(size)

positional_order = {"tea", 2}
IO.inspect(elem(positional_order, 1))
IO.inspect(Map.get(order, "size"))

IO.inspect(Map.get(order, :drink, :missing))

# Compare the two spellings of atom keys.
atom_order = %{:drink => "tea", :size => 2}
shorthand_order = %{drink: "tea", size: 2}
IO.inspect(Map.get(atom_order, :drink))
IO.inspect(atom_order == shorthand_order)
IO.inspect(Map.get(shorthand_order, "drink", :missing))

nil_order = %{"drink" => nil, "size" => 2}
IO.inspect(map_size(nil_order))
IO.inspect(Map.get(nil_order, "drink"))
IO.inspect(Map.get(nil_order, "topping"))

IO.inspect(Map.get(nil_order, "drink", :missing))
IO.inspect(Map.get(nil_order, "topping", :missing))
