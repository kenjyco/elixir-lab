# Run: elixir examples/008-maps.exs
# Optional reference links (Elixir 1.19.5):
# https://hexdocs.pm/elixir/1.19.5/Map.html
# https://hexdocs.pm/elixir/1.19.5/Map.html#get/3
# https://hexdocs.pm/elixir/1.19.5/Kernel.html#map_size/1
#
# %{} constructs an empty map; inside the braces, key => value associates a
# key with a value, and commas separate entries. Here "drink" and "size" are
# string keys; "tea" and 2 are their values. A map names fields rather than
# assigning them tuple positions. Keys are unique and compared exactly:
# "drink" and :drink are different keys. Maps promise no traversal order;
# printed entry order is not a contract. Compare values, not printed order.
order = %{"drink" => "tea", "size" => 2}

# map_size(order) counts the two entries. Map.get(order, "drink") reads
# "tea". With two arguments, Map.get returns nil for an absent key.
# The optional third argument supplies a different default.
# Outputs: 2, "tea", "tea", :missing.
IO.inspect(map_size(order))
IO.inspect(Map.get(order, "drink"))
IO.inspect(Map.get(order, "drink", :missing))
IO.inspect(Map.get(order, "topping", :missing))

# A map on the left of = is a pattern: it requires the named entries, not
# the whole map. This subset ignores "drink" and binds size to 2. Unlike a
# lookup with a default, matching requires the key to exist. If "size" were
# absent, this direct match would raise MatchError and stop the script;
# a missing key does not bind size to nil. Output: 2.
%{"size" => size} = order
IO.inspect(size)

# Tuple comparison: the same fields can occupy fixed positions, but position
# 1 means size only by convention. Map access names the field instead.
# Choose tuples for small fixed shapes, maps when named fields clarify reads.
# Outputs: 2, then 2, without depending on any map ordering.
positional_order = {"tea", 2}
IO.inspect(elem(positional_order, 1))
IO.inspect(Map.get(order, "size"))

# Changed key type: an atom is not the same key as similarly spelled text.
# There is no implicit conversion. Output: :missing.
IO.inspect(Map.get(order, :drink, :missing))

# Changed representation: explicit atom keys use the same => syntax.
# For atom keys only, drink: is shorthand for :drink => (not a string key).
# These two literals represent equal maps. Outputs: "tea", true, :missing.
atom_order = %{:drink => "tea", :size => 2}
shorthand_order = %{drink: "tea", size: 2}
IO.inspect(Map.get(atom_order, :drink))
IO.inspect(atom_order == shorthand_order)
IO.inspect(Map.get(shorthand_order, "drink", :missing))

# Changed value: nil is a stored value, not an absent entry. This fresh literal
# still has two keys. "topping" is absent; "drink" is present with nil.
# Looking up either key without a default cannot distinguish them. Outputs: 2, nil, nil.
nil_order = %{"drink" => nil, "size" => 2}
IO.inspect(map_size(nil_order))
IO.inspect(Map.get(nil_order, "drink"))
IO.inspect(Map.get(nil_order, "topping"))

# A non-nil default is used only for absence: it does not replace stored nil.
# Outputs: nil, :missing. A default is convenient when absence can safely
# share a fallback value. It is not an unambiguous presence signal if that
# default could itself be stored. When that distinction matters, a later
# lesson needs a lookup that reports presence separately from the value.
IO.inspect(Map.get(nil_order, "drink", :missing))
IO.inspect(Map.get(nil_order, "topping", :missing))
