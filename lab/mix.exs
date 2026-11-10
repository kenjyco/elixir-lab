defmodule ElixirLab.MixProject do
  # use adds module-specific setup: here it registers this project with Mix.
  # project/0 returns configuration as an atom-key tuple list (a keyword list).
  # [app: :elixir_lab] is shorthand for [{:app, :elixir_lab}].
  # deps: [] means no external dependencies; ExUnit ships with Elixir.
  use Mix.Project

  def project do
    [app: :elixir_lab, version: "0.1.0", deps: []]
  end
end
