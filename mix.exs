defmodule AshOntology.MixProject do
  use Mix.Project

  @version "0.1.0"
  @source_url "https://github.com/lukegalea/ash_ontology"

  def project do
    [
      app: :ash_ontology,
      version: @version,
      elixir: "~> 1.20",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      description:
        "The ontology overlay: a generated, byte-stable description of one build's Ash " <>
          "resources — their backing, relations, actions and edges — plus the model map " <>
          "that reads it as rows.",
      package: package(),
      docs: &docs/0,
      dialyzer: [plt_local_path: "priv/plts", plt_core_path: "priv/plts", plt_add_apps: [:mix]]
    ]
  end

  def application, do: [extra_applications: [:logger]]

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  defp package do
    [
      licenses: ["MIT"],
      files: ~w(lib mix.exs README.md LICENSE usage-rules.md .formatter.exs),
      links: %{"GitHub" => @source_url}
    ]
  end

  defp docs do
    [
      main: "readme",
      source_ref: "v#{@version}",
      source_url: @source_url,
      extras: [
        {"README.md", title: "Home"},
        "usage-rules.md"
      ]
    ]
  end

  defp deps do
    [
      # Test-only: the static checks behind test/serial_files_guard_test.exs.
      {:scoped_env, github: "lukegalea/scoped_env", tag: "v0.1.0", only: :test, runtime: false},
      {:ash, "~> 3.40"},
      {:ash_postgres, "~> 2.16"},
      {:spark, "~> 2.7"},
      {:jason, "~> 1.4"},
      {:ash_strangler, github: "lukegalea/ash_strangler"},
      {:ash_agent, github: "lukegalea/ash_agent"},
      {:ash_oban, "~> 0.10"},
      {:ash_a2ui, github: "lukegalea/ash_a2ui"},
      {:ash_agent_tools, github: "lukegalea/ash_agent_tools", only: [:dev, :test]},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:ash_credo, "~> 0.18", only: [:dev, :test], runtime: false},
      {:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false},
      {:ex_doc, "~> 0.40", only: [:dev, :test], runtime: false}
    ]
  end
end
