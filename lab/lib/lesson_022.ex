defmodule ElixirLab.SharedLabels do
  # Return shared membership. The input order and duplicate counts are immaterial.
  def common_labels(selected, available) when is_list(selected) and is_list(available) do
    selected_set = MapSet.new(selected)
    available_set = MapSet.new(available)
    MapSet.intersection(selected_set, available_set)
  end
end
